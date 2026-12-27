#!/bin/bash
# mr-native-tick.sh v3 — NATIVE supervisor tick for Monster Realm v2 (cron watchdog + event-driven).
# Usage: mr-native-tick.sh [event-payload-file]   Env: MR_EVENT_SRC(cron|done|ci|crash|reset|manual)
#        SUP_MODEL(opus) SUP_EFFORT(medium) MR_TICK_DRYRUN=1 MR_FORCE=1 MR_NO_TOAST=1
set -u
HARNESS=/home/mdrewt/projects/ai-apps/claude-harness
PROJ=$HARNESS/projects/monster-realm
MEM=$HARNESS/memory/projects
export HOME=/home/mdrewt
export PATH=/home/mdrewt/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/home/mdrewt/.asdf/shims:/home/mdrewt/bin
LOG=$MEM/mr-native-tick.log
SUP_MODEL=${SUP_MODEL:-opus}
SUP_EFFORT=${SUP_EFFORT:-medium}
SRC=${MR_EVENT_SRC:-cron}
DRAIN_N=${MR_DRAIN_N:-0}; unset MR_DRAIN_N   # set only by the end-of-tick drain; no child inherits it
EVFILE="${1:-}"
TS(){ date -u +%Y-%m-%dT%H:%M:%SZ; }
log(){ echo "$(TS) pid=$$ src=$SRC $*" >> "$LOG"; }
# held_field LINES — reads the `held=` field of a session's DECISION line: the candidates that were
# ready and not launched, each with the reason. Prints `n=<count> <field>` for a well-formed field,
# `invalid=<field>` for a malformed one, and nothing when the line carries none. A session writes
# ONE DECISION line; given several, only one could be read and the held entries on the others
# would go uncounted, so that prints `invalid=decision-lines:<n>`. Grammar:
# held=<slice>:<why>[,<slice>:<why>...], <why> one of overlap|structural|after|cap|budget|memory|
# quiet — the rules that may hold a ready candidate. A hold names its rule, so a missing reason or
# one outside the set (a judgment) prints as invalid instead of being counted as a rule.
held_field(){
  local f n id='[A-Za-z0-9][A-Za-z0-9._-]*' why='(overlap|structural|after|cap|budget|memory|quiet)'
  n=$(printf '%s\n' "$1" | grep -c .)
  if [ "$n" -gt 1 ]; then printf 'invalid=decision-lines:%s' "$n"; return 0; fi
  case "$1" in *" held="*) f=${1##* held=}; f=${f%% *} ;; *) return 0 ;; esac
  if printf '%s' "$f" | grep -qE "^$id:$why(,$id:$why)*$"; then
    printf 'n=%s %s' "$(printf '%s' "$f" | tr ',' '\n' | grep -c .)" "$f"
  else
    printf 'invalid=%s' "$f"
  fi
}
if [ -f "$LOG" ] && [ "$(stat -c %s "$LOG")" -gt 1000000 ]; then mv "$LOG" "$LOG.1"; fi

# tick-alive marker — always bumped when the tick body runs (pure cron/loop liveness)
date -u +%s > "$MEM/.native-supervisor-tick-alive"
# health heartbeat — suppressed while the last decision run failed and hasn't since succeeded (v2 semantics)
_hb_fail=$(cat "$MEM/.native-supervisor-last-failure-epoch" 2>/dev/null || echo 0)
_hb_ok=$(cat "$MEM/.native-supervisor-last-success" 2>/dev/null || echo 0)
if [ "${_hb_fail:-0}" -le "${_hb_ok:-0}" ]; then date -u +%s > "$MEM/.native-supervisor-heartbeat"; fi

# (per-tick ollama preflight removed 2026-08-22 by lp-ollama — 803 warm-ups, 0 invocations across two
# generations; the haiku hop it replaced is recorded at mr-launch.sh:94 as "0 invocations ever". mr-ollama
# and the local stack are deliberately RETAINED for manual/experimental use — its consumers still degrade
# on OLLAMA-UNAVAILABLE. Rollback: restore from git history if a real per-tick consumer ever appears.)

# CREDIT STOP (runs on every tick, above every gate): a build session that ended on a `rejected`
# rate_limit_event has had its credit refused until the event's resetsAt — the short window or the
# weekly cap alike. `mr-interrupted scan` records that slice and every live slice on a model the
# rejection covers (tier, model, effort, CLI session, launch vars) and sets their cooperative stop
# flags; this block arms the reset tick it asks for (`watch=`). It sits above every gate because
# the record has to exist whichever gate ends this tick: the gates below read it (CGATE, asked
# for the supervisor's own model — a stop that covers only another model does not stand the tick
# down), the situation bundle carries it as `interrupted[]`, and the first tick after the reset
# resumes from it. Under the operator hold the tool itself only records (`HELD ...`): it sets no
# flag, asks for no watcher and offers nothing, so this block does nothing either; the first scan
# without the hold asks for the watcher such a slice still needs (`WATCH watch=`).
CS=$(timeout 60 "$MEM/mr-interrupted" scan 2>/dev/null)
CGATE=$(timeout 60 "$MEM/mr-interrupted" gate --model "$SUP_MODEL" 2>/dev/null)
CS_NEW=0
case "$CS" in
  "STOP "*)
    CS_NEW=1; log "CREDIT-$CS gate=${CGATE:-none}" ;;
  "WATCH "*) log "CREDIT-STOP-$CS (recorded under the operator hold; reset tick armed)" ;;
  "HELD "*) log "CREDIT-STOP-RECORDED ${CS#HELD } (operator hold: no stop flag, no reset tick)" ;;
esac
case "$CS" in *" watch="*) CSW=${CS##* watch=}; setsid /bin/bash "$MEM/mr-reset-watch" "${CSW%% *}" >/dev/null 2>&1 & ;; esac

# RECONCILE (accounting; runs even when disabled/over-budget): one cost row per ended build session.
# `mr-record ledger --from-log` owns the row: it names the session by the launch stamp in its pass
# log, reads the session's own spend, and skips a session that already has its row. So nothing here
# reasons about whether a row exists: a relaunch or resume of the same slice is a different session
# and gets its own row, and offering a session twice is harmless. `.done.recorded` only saves the
# call on later ticks; mr-spawn removes it with `.done` when it relaunches the slice.
for DF in /tmp/mr_pass_*.done; do
  [ -e "$DF" ] || continue
  [ -e "$DF.recorded" ] && continue
  SL=$(basename "$DF"); SL=${SL#mr_pass_}; SL=${SL%.done}
  RLOG="/tmp/mr_pass_$SL.log"
  # `--ci not-applicable`: this is a PRE-MERGE row, where "master CI after this slice" is not a
  # defined property. `timeout 60` bounds the write: the heartbeats above are already fresh and
  # the flock is far below, so a stall here leaves the loop looking alive while nothing progresses.
  timeout 60 "$MEM/mr-record" ledger --slice "$SL" --outcome "FINISHED($(cat "$DF" 2>/dev/null | head -c 40))" \
    --ci not-applicable --from-log "$RLOG" --notes "tick reconcile" >> "$LOG" 2>&1 && touch "$DF.recorded"
  # P3 durability (2026-07-26): persist the run census into the pending done-event so forensics survive /tmp loss
  EVF="$MEM/pending-events/$SL.done.md"
  if [ -f "$EVF" ] && [ -f "$RLOG" ]; then
    { echo "--- RUN CENSUS (reconcile-time; durable) ---"
      grep -aE "^ATTEMPT=|^ESCALAT" "$RLOG" | head -6
      echo "model event counts:"; grep -ao "\"model\":\"claude-[a-z0-9.-]*\"" "$RLOG" | sort | uniq -c | head -6
      echo "cost: recorded in the ledger FINISHED row"
    } >> "$EVF" 2>/dev/null || true
  fi
  # single-run spend alert (visibility only, never a gate): flag unusually expensive runs same-hour.
  # Cost via the mr-cost-sum SSOT, the same figure the ledger row carries.
  RCOST=$("$MEM/mr-cost-sum" "$RLOG" 2>/dev/null)
  # "-" is a legitimate COST-UNKNOWN (no result events). EMPTY means the helper itself failed
  # (missing, non-executable, truncated) — degrade LOUDLY, because silently substituting 0 would
  # suppress the SPEND-ALERT for a genuinely expensive run.
  [ -z "$RCOST" ] && log "COST-HELPER-FAILED mr-cost-sum produced no output for slice $SL — SPEND-ALERT suppressed this run"
  case "$RCOST" in ''|'-') RCOST=0 ;; esac   # float('-') would raise in the threshold compare below
  THRESH=$(/usr/bin/python3 -c "import json;print(json.load(open('$MEM/mr-budget-config.json')).get('single_run_alert_usd',150))" 2>/dev/null || echo 150)
  if /usr/bin/python3 -c "import sys;sys.exit(0 if float('$RCOST'or 0)>float('$THRESH') else 1)" 2>/dev/null; then
    log "SPEND-ALERT slice=$SL cost=\$$RCOST exceeds single_run_alert_usd=\$$THRESH"
    "$MEM/mr-record" handoff --title "SPEND-ALERT: $SL cost \$$RCOST (> \$$THRESH threshold)" --body "Single-run spend exceeded the alert threshold (visibility only, not a gate). Verify the slice's size was justified (right-sizing rule) at merge adjudication; adjust single_run_alert_usd in mr-budget-config.json if this class of slice is expected." >> "$LOG" 2>&1 || true
  fi
done

# RECONCILE part 2: dead-pid locks with no .done (SIGKILL/reboot class) -> CRASHED row. The same
# writer, so a killed session's row carries whatever its log does report and says why the rest is
# unknown. The mark saves the call on later ticks while the dead lock stays on disk.
for LK in "$MEM"/.harness-runner.*.lock; do
  [ -e "$LK" ] || continue
  SL=$(basename "$LK"); SL=${SL#.harness-runner.}; SL=${SL%.lock}
  [ -f "/tmp/mr_pass_$SL.done" ] && continue
  PIDL=$(/usr/bin/python3 -c "import json;print(json.load(open('$LK')).get('session_leader') or '')" 2>/dev/null)
  { [ -n "$PIDL" ] && kill -0 "$PIDL" 2>/dev/null; } && continue
  SUTC=$(/usr/bin/python3 -c "import json;print(json.load(open('$LK')).get('started_utc','x'))" 2>/dev/null | tr -dc 'A-Za-z0-9')
  MARK="/tmp/mr_crash_rec_${SL}_${SUTC}"
  [ -e "$MARK" ] && continue
  timeout 60 "$MEM/mr-record" ledger --slice "$SL" --outcome "CRASHED(no-done, dead leader $PIDL)" \
    --ci not-applicable --from-log "/tmp/mr_pass_$SL.log" --notes "dead-pid lock reconcile" >> "$LOG" 2>&1 && touch "$MARK"
done

# gate -1: kill-switch (MR_FORCE=1 overrides the pause for on-demand manual runs)
if [ -f "$MEM/.native-supervisor-disabled" ]; then
  # lp-09: report WHO holds and how deep the queue behind it is. The flag used to be a zero-byte
  # file written by two indistinguishable actors, and the backlog behind it was invisible — one
  # done-event once sat 83.9h unprocessed with nothing surfacing that fact.
  HOLD_BY=$("$MEM/mr-hold" status --json 2>/dev/null | /usr/bin/python3 -c "import json,sys;print(json.load(sys.stdin).get('by') or '?')" 2>/dev/null || echo "?")
  # DEPTH ALONE WAS NOT ENOUGH — that is the whole lesson of the 83.9h event. A queue of 1 looks
  # healthy; a queue of 1 that has been sitting for three and a half days does not. `mr-hold queue`
  # owns the arithmetic (one implementation, selftested) and this replaces the two duplicate
  # `find | wc -l` copies that used to live here. The `|| echo` fallback is load-bearing: a broken
  # helper must degrade a log line, never take the cron entrypoint down with it.
  # Degrade on EMPTY, not merely on non-zero: a helper that exits 0 and prints nothing would
  # otherwise emit `SKIP hold by=operator ` with the reporting silently absent — a green-looking log
  # line that reports nothing is exactly the failure class this gate exists to surface. (Caught by
  # the A8 behavioural fixture, whose stub mr-hold does precisely that.)
  qstat(){ QS=$("$MEM/mr-hold" queue 2>/dev/null); [ -n "${QS:-}" ] || QS="queued_events=? oldest_event_age_h=? (mr-hold queue produced no output)"; printf '%s' "$QS"; }
  # lp-11a: ESCALATE AN UNATTRIBUTED HOLD. This is the single change that bounds the damage of every
  # future accident of this shape, including ones nobody has thought of yet.
  #
  # On 2026-08-17 a mis-invoked tool fired the operator's kill switch by accident. The fail-safe
  # below did exactly what it should — no provenance means OPERATOR, and the loop may never clear an
  # OPERATOR hold — but the result was 8 consecutive ticks skipping in SILENCE (13:00Z-20:00Z), one
  # log line each, no notification. The operator found out by asking. An 8-hour outage and a 1-hour
  # outage differ only in whether anyone was told.
  #
  # So: the fail-safe is untouched (we still SKIP, and still never clear), but a hold we cannot
  # ATTRIBUTE now says so out loud, exactly once. `attributed:false` means the flag carries no
  # `by=` record at all — which is precisely the signature of an accidental `touch`, and NOT the
  # signature of an operator pause once `mr-supervisor-disable` routes through `mr-hold set`
  # (shipped alongside this change). Default on helper failure is UNATTRIBUTED: if mr-hold cannot
  # answer, something is wrong with the kill switch and that is itself worth one issue.
  #
  # Deduped on the flag's MTIME, so a long deliberate pause escalates once and stays quiet, while a
  # genuinely new accidental flag escalates again. mr-ask-drew always exits 0 by contract; every
  # call here is `|| true` regardless, because a notification failure must never take the cron
  # entrypoint down — that would trade a visible outage for an invisible one.
  HOLD_ATTR=$("$MEM/mr-hold" status --json 2>/dev/null | /usr/bin/python3 -c "import json,sys;print('1' if json.load(sys.stdin).get('attributed') else '0')" 2>/dev/null || echo 0)
  FMT=$(stat -c %Y "$MEM/.native-supervisor-disabled" 2>/dev/null || echo 0)
  HOLD_AGE_H=$(( ( $(date +%s) - ${FMT:-0} ) / 3600 ))
  # One escalation path, two triggers. Every call is `|| true` and every notification is deduped on
  # the flag's MTIME, so a long deliberate pause produces exactly one issue and then stays quiet,
  # while a genuinely NEW flag escalates again. `timeout` bounds the gh call: mr-ask-drew exits 0 by
  # contract, but contract is not the same as bounded, and this is the cron entrypoint.
  hold_escalate() {  # $1=slug  $2=sentinel  $3=headline  $4=question  $5=recommendation
    [ -e "$2" ] && return 0
    touch "$2" 2>/dev/null || true
    log "$3 $(qstat)"
    timeout 60 "$MEM/mr-record" handoff --title "$3" --body "$4 $5" >> "$LOG" 2>&1 || true
    timeout 90 "$MEM/mr-ask-drew" "$1" --repo mdrewt/claude-harness \
      --question "$4" --recommend "$5" \
      --context "Hold: by=$HOLD_BY attributed=$HOLD_ATTR age=${HOLD_AGE_H}h mtime=$FMT. $(qstat). Escalated once per flag instance; the loop remains held either way — only the operator clears it." \
      >> "$LOG" 2>&1 || true
  }
  if [ "${HOLD_ATTR:-0}" = "0" ]; then
    # TRIGGER 1 — no provenance at all. This is the signature of an accidental `touch`, and it is
    # what wedged the loop for 8 silent hours on 2026-08-17.
    hold_escalate hold-unattributed "/tmp/mr_hold_unattributed_$FMT" \
      "HOLD-UNATTRIBUTED flag carries no provenance record (mtime=$FMT) — escalating once; loop stays held" \
      "The build loop is held by a kill-switch flag with no provenance record. Did you pause it?" \
      "If you did not pause deliberately, something fired the switch by accident — run mr-supervisor-enable. Every tick until then is a skipped hour."
  fi
  # TRIGGER 2 (hold-aged) RETIRED 2026-08-28 per operator directive on issue #42 (answered
  # 2026-08-26T00:29:30Z): "Assume that operator holds are always deliberate and may last any
  # length of time. Do not raise this kind of issue ever again." An attributed OPERATOR hold, of
  # any age, is no longer escalated — TRIGGER 1 (unattributed/accidental holds) is unaffected and
  # still fires, since the operator's objection was to being asked about deliberate pauses, not to
  # the accident-safety net. See memory/feedback-operator-hold-duration.md.
  if [ "${MR_FORCE:-0}" = "1" ]; then log "NOTE hold overridden by MR_FORCE=1 (manual run; hold by=$HOLD_BY REMAINS set) $(qstat)"; else
    [ -n "$EVFILE" ] && [ -f "$EVFILE" ] && case "$EVFILE" in "$MEM/pending-events/"*) : ;; *) mv "$EVFILE" "$MEM/pending-events/" 2>/dev/null;; esac
    log "SKIP hold by=$HOLD_BY (event requeued: ${EVFILE:-none}) $(qstat)"; exit 0; fi
fi

# gate -0.5: human-gate marker (written by decision runs on gate-class BLOCKERs; makes multi-day
# waits FREE instead of $0.25-1.60/hour of "still waiting" decision runs). Wakes on: the wake_file
# appearing · any event tick (state changed) · manual/forced runs · marker older than 7 days (safety).
# FEEDBACK LEDGER RECONCILER (doctrine §8; cheap, always rc0; dedup'd decision issue on new signature)
FBERR=$("$MEM/mr-feedback" check 2>/dev/null | grep -v "^FEEDBACK-CHECK-OK" | head -4)
[ -n "$FBERR" ] && log "FEEDBACK-CHECK: $(echo "$FBERR" | tr '\n' ' ')"

# DAILY SELFCHECK (mechanical corpus health; 24h marker gate)
if [ ! -f "$MEM/.selfcheck-last" ] || [ $(( $(date +%s) - $(stat -c %Y "$MEM/.selfcheck-last" 2>/dev/null || echo 0) )) -gt 86400 ]; then
  # lp-02: bounded. mr-selfcheck now runs a real git fixture and real mr-record invocations
  # (the lp02-* behavioural block), so it is no longer instantaneous — and it runs in the same
  # post-heartbeat, pre-flock window as the reconcile above.
  # SELFCHECK-FAIL lines first, every other line after in its own order: standing NOTEs
  # (residual-over-cap, residual-dead-target) print early and would otherwise take the three slots
  # a later FAIL needs to reach this log. Not `sort`: it would reorder by locale and split a
  # multi-line detail from its header. Buffering means mr-selfcheck now runs to its end (bounded
  # by the timeout) instead of dying on SIGPIPE once `head` had three lines.
  SC=$(timeout 300 "$MEM/mr-selfcheck" 2>/dev/null | grep -v "^SELFCHECK-OK" \
       | awk '/^SELFCHECK-FAIL/{print; next} {rest[n++]=$0} END{for(i=0;i<n;i++) print rest[i]}' \
       | head -3)
  [ -n "$SC" ] && log "SELFCHECK: $(echo "$SC" | tr '\n' ' ')"
  touch "$MEM/.selfcheck-last"
fi

# MONTHLY ARCHIVE ROLLUP (wrapper-owned housekeeping; 30d marker gate, same shape as the selfcheck
# gate above). pending-events/archive/ accretes one consumed event file per merge forever; roll the
# loose .md files into one dated tar so the dir stays listable. Every step is `|| true`:
# housekeeping must NEVER fail the tick. tar's --remove-files deletes a member only after it is in
# the archive, so an interrupted rollup loses nothing — the bytes live on in the tar either way.
ARCH="$MEM/pending-events/archive"
if [ -d "$ARCH" ] && { [ ! -f "$ARCH/.last-rollup" ] || [ $(( $(date +%s) - $(stat -c %Y "$ARCH/.last-rollup" 2>/dev/null || echo 0) )) -gt 2592000 ]; }; then
  ROLLN=$(find "$ARCH" -maxdepth 1 -name "*.md" 2>/dev/null | wc -l) || true
  if [ "${ROLLN:-0}" -gt 0 ]; then
    ROLLUP="$ARCH/rollup-$(date -u +%Y%m%dT%H%MZ).tar.gz"
    ( cd "$ARCH" && find . -maxdepth 1 -name "*.md" -print0 | tar --null -T - -czf "$ROLLUP" --remove-files ) >> "$LOG" 2>&1 || true
    log "ARCHIVE-ROLLUP $ROLLN file(s) -> $(basename "$ROLLUP")" || true
  fi
  touch "$ARCH/.last-rollup" 2>/dev/null || true
fi

# WEEKLY BUDGET-CALIBRATION CHECK (2026-11-26; 7d marker, same shape as the gates above). The plan's
# own utilisation readings are re-fitted against the ledger (mr-budget-calibrate --check); a fit
# more than 20% from mr-budget-config.json's weekly_limit_usd files ONE non-blocking operator
# question for the ISO week. Nothing here writes the tracked config. Never fails the tick. A drift
# whose question could not be filed, or a check that gave no answer, leaves the marker alone, so the
# next tick tries again. Its own lock, so two ticks at once (cron + event) never ask twice.
exec 8>/tmp/mr_calibrate.flock
if flock -n 8 && { [ ! -f "$MEM/.calibrate-last" ] || [ $(( $(date +%s) - $(stat -c %Y "$MEM/.calibrate-last" 2>/dev/null || echo 0) )) -gt 604800 ]; }; then
  CB=$(timeout 60 "$MEM/mr-budget-calibrate" --check 2>/dev/null | grep -E '^CALIBRATE-(DRIFT|OK|ERROR)' | tail -1)
  [ -n "$CB" ] && log "BUDGET-$CB"
  CB_ASKED=1
  case "$CB" in
    ""|CALIBRATE-ERROR*) CB_ASKED=0 ;;
    CALIBRATE-DRIFT*)
      CB_ASK=$(timeout 90 "$MEM/mr-ask-drew" "budget-calibration-$(date -u +%G-w%V)" --repo mdrewt/claude-harness \
        --question "The plan's own utilisation readings put a week at a different number of ledger dollars than mr-budget-config.json: ${CB#CALIBRATE-DRIFT }. Re-fit weekly_limit_usd?" \
        --recommend "Run memory/projects/mr-budget-calibrate --apply (it moves the value at most 25% toward the fit and scales fable_allowance_usd with it) and ship the config in a harness PR; repeat next week if it still drifts" 2>&1)
      printf '%s\n' "$CB_ASK" >> "$LOG"
      case "$CB_ASK" in *ASK-DREW-OK*) : ;; *) CB_ASKED=0 ;; esac ;;
  esac
  [ "$CB_ASKED" = 1 ] && touch "$MEM/.calibrate-last" 2>/dev/null || true
fi
exec 8>&-

# A due credit-stop resume (CGATE) is not what the marker waits on, so it passes like an event tick.
if [ -f "$MEM/.blocked-on-human" ] && [ "$SRC" = "cron" ] && [ "${MR_FORCE:-0}" != "1" ] && [ "${CGATE#DUE }" = "${CGATE:-}" ]; then
  WAKE=$(grep -m1 -oE "wake_file=[^ ]+" "$MEM/.blocked-on-human" 2>/dev/null | cut -d= -f2)
  MAGE=$(( $(date +%s) - $(stat -c %Y "$MEM/.blocked-on-human" 2>/dev/null || echo 0) ))
  if [ -n "$WAKE" ] && [ -e "$WAKE" ]; then
    rm -f "$MEM/.blocked-on-human"; log "GATE-LIFTED wake_file present: $WAKE"
  elif [ "$MAGE" -lt 604800 ]; then
    WI=$(grep -m1 -oE "wake_issue=[0-9]+" "$MEM/.blocked-on-human" 2>/dev/null | cut -d= -f2)
    if [ -n "$WI" ] && ! { OP=$(cat "/tmp/mr_decwatch_$WI.lock.d/pid" 2>/dev/null); [ -n "$OP" ] && kill -0 "$OP" 2>/dev/null; }; then
      WSLUG=$(grep -m1 -oE "DECISION\([^)]+\)" "$MEM/.blocked-on-human" 2>/dev/null | sed 's/DECISION(//;s/)//'); WSLUG=${WSLUG:-decision}
      setsid bash "$MEM/mr-decision-watch" "$WI" "$WSLUG" >/dev/null 2>&1 & disown
      log "DECISION-WATCH respawned issue=$WI (was dead — reboot?)"
    fi
    log "STANDDOWN gated-on-human ($(head -c 100 "$MEM/.blocked-on-human" | tr '\n' ' '))"; exit 0
  else
    log "NOTE human-gate marker >7d old — proceeding for a fresh look"
  fi
fi

# gate 0: tick-overlap lock — on contention, REQUEUE the event (never drop it)
exec 9>/tmp/mr_native_tick.flock
if ! flock -n 9; then
  [ -n "$EVFILE" ] && [ -f "$EVFILE" ] && case "$EVFILE" in "$MEM/pending-events/"*) : ;; *) mv "$EVFILE" "$MEM/pending-events/" 2>/dev/null;; esac
  log "SKIP flock-held (event requeued: ${EVFILE:-none})"; exit 0
fi
# (debounce removed 2026-07-26 — 0 fires in 60+ production ticks; flock + durable-event requeue cover the class. Rollback: restore from git history if paired cron+event spawns ever double-run.)

# gate 1: fast-path — live rooted run and no .done awaiting merge and no pending events -> standdown
LIVE=0; DONE_WAIT=0; LIVE_SLICES=""; LIVE_BARE=""; CI_WAIT=""; UNWATCHED=0
for L in "$MEM"/.harness-runner.*.lock; do
  [ -e "$L" ] || continue
  SLICE=$(basename "$L"); SLICE=${SLICE#.harness-runner.}; SLICE=${SLICE%.lock}
  PID=$(/usr/bin/python3 -c "import json,sys
try: print(json.load(open('$L')).get('session_leader') or '')
except Exception: print('')" 2>/dev/null)
  if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then LIVE=1; LIVE_SLICES="$LIVE_SLICES $SLICE($PID)"; LIVE_BARE="$LIVE_BARE $SLICE"; fi
  if [ -f "/tmp/mr_pass_${SLICE}.done" ]; then
    DONE_WAIT=1
    CIW=$(cat "/tmp/mr_ciwatch_$SLICE.lock.d/pid" 2>/dev/null)
    if [ -n "$CIW" ] && grep -q mr-ci-watch "/proc/$CIW/cmdline" 2>/dev/null \
       && [ -n "$(find "/tmp/mr_ciwatch_$SLICE.lock.d/pid" -mmin -60 2>/dev/null)" ]; then CI_WAIT="$CI_WAIT $SLICE"; else UNWATCHED=1; fi
  elif [ -z "$PID" ] || ! kill -0 "$PID" 2>/dev/null; then UNWATCHED=1; fi   # a dead run with no .done needs a session
done
PENDING=$(ls -A "$MEM/pending-events" 2>/dev/null | grep -v "^archive$" | grep -v "^\." | head -1)   # dotfiles never count: a stray rename must not defeat the FREE fastpath forever   # archive/ lives inside this dir — excluding it restores the FREE fastpath (bug 2026-07-26: every live-chain standdown was a paid spawn since first archival)
# WATCHER liveness — keyed on a LIVE per-slice lock, NOT on vars.json. Nothing anywhere deletes
# vars.json (decision runs rm the .done and leave it), so the old predicate fired for every
# long-merged slice forever: 199/199 fires in the 48h to 2026-08-01 were false, and 3 of the 5
# lines in the `tail -5` the supervisor reads first each tick were this spam. The lock is written
# at mr-spawn:108 and the watcher spawned at :112, so lock-exists => watcher-was-started holds.
# The .done guard STAYS: mr-cost-watch exits the moment .done appears (mr-cost-watch:67) while
# mr-launch.sh:151 keeps the leader alive through fire_event's mr-ollama summarize-run, so
# lock-alive + no-watcher is EXPECTED for that window and must not alarm.
for LS in $LIVE_BARE; do
  [ -f "/tmp/mr_pass_$LS.done" ] && continue
  CW=$(cat "/tmp/mr_costwatch_$LS.lock.d/pid" 2>/dev/null)
  { [ -n "$CW" ] && kill -0 "$CW" 2>/dev/null; } || log "WATCHER-DEAD costwatch missing for live slice $LS (SPEND-ALERT remains the post-hoc net)"
done
# The log's last line tells a finished run from a live one: a session ends on its `result` event, and
# the supervisor deletes `.done` and the lock at merge while the log is still fresh.
# ORPHAN-RUN — retains the one class the vars.json predicate genuinely covered. mr-spawn writes
# vars.json and launches at :62 but only writes the lock at :97-109, after sleep 4 + up to 90s of
# model-assert polling (doubled on retry), so a PAID run can be live with no lock at all — and if
# mr-spawn is killed in that window the run is invisible to gate 1, mr-situation and the reconcile.
# A fresh pass-log mtime is what separates that from the stale vars.json every merged slice leaves.
for LK in /tmp/mr_pass_*.vars.json; do
  [ -f "$LK" ] || continue; LS=$(basename "$LK" .vars.json); LS=${LS#mr_pass_}
  [ -f "/tmp/mr_pass_$LS.done" ] && continue
  [ -e "$MEM/.harness-runner.$LS.lock" ] && continue
  RL="/tmp/mr_pass_$LS.log"; [ -f "$RL" ] || continue
  RLAGE=$(( $(date +%s) - $(stat -c %Y "$RL" 2>/dev/null || echo 0) ))
  # age must be in [0,600): a FUTURE mtime (clock skew, a restored/copied file) would otherwise
  # satisfy "< 600" forever and recreate exactly the always-on false alarm this pass removed.
  [ "$RLAGE" -ge 0 ] && [ "$RLAGE" -lt 600 ] && ! tail -n 1 "$RL" 2>/dev/null | grep -q '"type":"result"' \
    && log "ORPHAN-RUN $LS: live pass-log but no lock (mr-spawn died between launch and lock?) — verify by hand"
done
# lp-01 RATE-LIMIT TELEMETRY, site (a) — LIVE-STANDDOWN sampler. It sits HERE, above the gate-1
# standdown exit on the next line, on purpose: during a long slice most ticks stand down before they
# ever spawn, so a tick-log-only reader samples nothing at exactly the times budget is burning. Each
# live slice's own pass log is the only place its rate_limit_event rows appear. Non-fatal by
# construction: mr-cost-watch telemetry always exits 0 and prints one line, so nothing here can
# fail the tick. The gate-0 flock serializes the TICK's two sample sites against each other, but it
# says nothing about the telemetry FILE — the tool is also runnable by hand and by any future
# caller, so the file's single-writer property is enforced by mr-cost-watch's own exclusive flock on
# OUTFILE, not by this lock.
NLIVE=$(echo "$LIVE_BARE" | wc -w)
for LS in $LIVE_BARE; do
  TEL=$("$MEM/mr-cost-watch" telemetry "/tmp/mr_pass_$LS.log" live-standdown "$NLIVE" 2>/dev/null)
  # SILENT IN THE STEADY STATE. This site fires once per live slice on EVERY tick, and the
  # tail of this log is what a supervisor or operator reads first. This exact file already paid
  # for that lesson once — see the COSTWATCH-watcher comment above (`lock-exists =>
  # watcher-was-started`), where 3 of the last 5 lines were watcher spam. Only `OK rows=0 ...` is
  # suppressed: anything else (new rows, any ERR, or no output at all) is by definition news
  # and is always logged.
  case "$TEL" in
    "OK rows=0 "*) : ;;
    *) log "RATE-LIMIT-TELEMETRY slice=$LS ${TEL:-no-output}" ;;
  esac
done
if [ "$LIVE" -eq 1 ] && [ "$DONE_WAIT" -eq 0 ] && [ -z "$PENDING" ] && [ "${CGATE#DUE }" = "${CGATE:-}" ]; then log "STANDDOWN live-chain:$LIVE_SLICES"; exit 0; fi
# Every finished run's PR is watched by a live mr-ci-watch, whose event is the next thing to act on:
# an hourly tick in between only paid to say so. Cron only; a dead run, an unwatched `.done` or a
# watch over an hour old (CI takes 22 to 31 min; the watcher itself gives up only after ~2h50m) passes.
if [ "$SRC" = "cron" ] && [ "${MR_FORCE:-0}" != "1" ] && [ -n "$CI_WAIT" ] && [ "$UNWATCHED" -eq 0 ] && [ -z "$PENDING" ] && [ "${CGATE#DUE }" = "${CGATE:-}" ]; then log "STANDDOWN ci-watched:$CI_WAIT"; exit 0; fi

# gate 2: rate-limit reset-time from mr-state.json
# (ACCEPTED DUPLICATION: mr-situation also surfaces rate_limit_resets_at as data; THIS gate is the sole
#  mechanical enforcement. If the epoch-or-ISO parse below changes, it is the only parser that matters.)
RLGATE=$(/usr/bin/python3 - <<'PY'
import json, time
try:
    d = json.load(open("/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/mr-state.json"))
    r = d.get("rate_limit_resets_at")
    def to_epoch(v):
        try: return float(v)
        except (TypeError, ValueError): pass
        import datetime
        try: return datetime.datetime.strptime(str(v).replace("Z","+0000"), "%Y-%m-%dT%H:%M:%S%z").timestamp()
        except Exception: return None
    e = to_epoch(r) if r else None
    if e and e > time.time():
        print("BLOCKED_UNTIL_%s" % r)
    else:
        print("CLEAR")
except Exception as e:
    print("CLEAR")
PY
)
case "$RLGATE" in BLOCKED_UNTIL_*) log "STANDDOWN rate-limit $RLGATE"; exit 0;; esac
# The same gate for a credit stop mr-interrupted recorded: no decision session while a stop that
# covers the supervisor's model waits for its reset. The tick that records the stop goes on
# (CS_NEW), so one session parks the stopped slices while their state is fresh.
if [ "$CS_NEW" = 0 ]; then case "$CGATE" in BLOCKED_UNTIL_*) log "STANDDOWN credit-stop $CGATE"; exit 0;; esac; fi

# gate 3: human-activity probe
IDE=$(ps -eo cmd 2>/dev/null | grep -F -- '--replay-user-messages' | grep -F -- '--input-format' | grep -v grep | head -1)
# The game's code-index daemon ($PROJ/.codegraph) reindexes whatever changes, so while a build run
# is live, or one ended recently, its writes are the agents' and not a human's (2026-11-27: 90 of
# ~100 recent-writes stand-downs in a week, ~2h of merge/launch latency in one day). An agent
# session in the game repo also STARTS the daemon, which writes daemon.log and catches up the index
# on start and writes again when it idles out 5 min after its last client: so a decision session
# (its $TLOG, last written as it ends) trips the next tick's probe too (2026-11-28 04:39, 14:27).
# "Recently" is therefore 12 min: the probe's 6-min window + the 5-min idle timeout + 1 of slack.
# With no run live and no agent session in that window the writes stay in the probe: the backstop
# described below.
CG_SKIP=()
if [ "$LIVE" -eq 1 ] || [ -n "$(find /tmp/mr_pass_*.done /tmp/mr_native_tick_*.log -maxdepth 0 -mmin -12 2>/dev/null | head -1)" ]; then
  CG_SKIP=(-not -path "$PROJ/.codegraph/*")
fi
WRITES=$(find "$HARNESS" "$PROJ" -type f \
  -not -path '*/.git/*' -not -path '*/node_modules/*' -not -path '*/target/*' \
  -not -path '*/.claude/worktrees/*' \
  -not -path "$HARNESS/.codegraph/*" "${CG_SKIP[@]}" \
  -not -path "$HARNESS/projects/monster-scraper/*" \
  -not -path "$HARNESS/memory/*" -mmin -6 -print0 2>/dev/null \
  | { timeout 60 "$MEM/mr-human-writes" "$HARNESS=origin/main" "$PROJ=origin/master" || echo "(probe helper failed — failing closed)"; })
# (mr-human-writes drops the files a merge wrote: tracked, and equal to the repo's origin branch.
# Everything else in this list still trips, the .codegraph writes below included.)
# (worktrees are AGENT-owned by design — sibling fan-out writes are not human activity; retro 2026-07-24)
# DELIBERATE DIVERGENCE from mr-spawn:35, which additionally excludes '*/.codegraph/*' (added
# 2026-07-31, commit 8082e5c) — narrowed 2026-11-27 by the operator to "only while no agent was
# recently at work" (CG_SKIP above). Reviewed 2026-08-01 (cost-accounting decision; docs/DECISIONS.md) and kept: this is the LAST gate
# before an unattended $60-400 run starts, and codegraph daemon writes are the only remaining
# accidental backstop for human edits made INSIDE a worktree (excluded above). The measured cost
# of the false trips is $0 — a standdown exits before any spawn, pending events requeue, and the
# worst observed case was 15 min of merge latency (2026-11-27: ~2h in one day while runs were live,
# hence CG_SKIP). Do not "unify" these two lists by widening
# this one; if they are ever unified, unify toward the stricter list.
# Explicit operator runs (mr-supervisor-run => src=manual + MR_FORCE=1) are not "human collision"
# — the human IS the caller. Warn and proceed instead of silently standing down (pre-2026-09 the
# operator's own open IDE made every manual run a no-op).
OPRUN=0; [ "$SRC" = "manual" ] && [ "${MR_FORCE:-0}" = "1" ] && OPRUN=1
if [ -n "$IDE" ]; then
  if [ "$OPRUN" = "1" ]; then log "NOTE human-ide-session present — proceeding (explicit operator run)"; else log "STANDDOWN human-ide-session"; exit 0; fi
fi
if [ -n "$WRITES" ] && [ "$OPRUN" = "1" ]; then
  log "NOTE recent-writes present — proceeding (explicit operator run): $WRITES"
elif [ -n "$WRITES" ]; then
  log "STANDDOWN recent-writes: $WRITES"
  # retry marker is keyed on EVENT identity, not on $SRC: two slices finishing inside the same
  # 7-minute window both carry SRC=done, so the old per-source key silently dropped the second
  # one's retry. Sanitized with `tr -dc` because EVKEY is interpolated into the double-quoted
  # `bash -c` string below and both inputs are caller-supplied ($EVFILE is $1 / mr-launch.sh:24
  # whose slice component is LLM-authored; $SRC is the MR_EVENT_SRC env var) — this is
  # injection hardening, not just filename hygiene.
  EVKEY=$(basename -- "${EVFILE:-$SRC}" 2>/dev/null | tr -dc 'A-Za-z0-9._-'); EVKEY=${EVKEY:-evt}
  if [ "$SRC" != "cron" ] && [ "$SRC" != "manual" ] && [ ! -f "/tmp/mr_evretry_$EVKEY" ]; then
    touch "/tmp/mr_evretry_$EVKEY"
    setsid /bin/bash -c "exec 9>&- 2>/dev/null; sleep 420; rm -f /tmp/mr_evretry_$EVKEY; MR_EVENT_SRC=${SRC} exec /bin/bash '$MEM/mr-native-tick.sh'" </dev/null >/dev/null 2>&1 &
    log "RETRY scheduled in 7min (src=$SRC key=$EVKEY)"
  fi
  exit 0
fi

# gate 4: chain-owner mutex freshness (TTL 600s)
if [ -d "$MEM/.harness-runner.lock.d" ]; then
  HB=$(stat -c %Y "$MEM/.harness-runner.lock.d/owner.json" 2>/dev/null || echo 0)
  AGE=$(( $(date +%s) - HB ))
  if [ "$AGE" -lt 600 ]; then log "STANDDOWN chain-mutex-fresh age=${AGE}s"; exit 0; fi
  log "NOTE stale chain-mutex age=${AGE}s — LLM tick will evaluate takeover"
fi

# situation bundle + governor
SIT=$("$MEM/mr-situation" 2>/dev/null || echo '{"error":"situation-unavailable"}')
GSTATE=$(echo "$SIT" | /usr/bin/python3 -c "import json,sys
try: print(json.load(sys.stdin).get('budget',{}).get('state','UNKNOWN'))
except Exception: print('UNKNOWN')")
# HARD-STOP stops decision sessions, not runs: a live run finishes and its event waits here. The
# figure falls back under the threshold when the window it was read from resets (`resets_at_utc`:
# the plan's own resetsAt on telemetry, the dollar week's end on the calibration), so a reset tick
# is armed for that moment (one watcher per time; re-armed here every tick if it died).
if [ "$GSTATE" = "HARD-STOP" ]; then
  WEND=$(echo "$SIT" | /usr/bin/python3 -c "import json,sys
try: b=json.load(sys.stdin).get('budget',{}); print(b.get('resets_at_utc') or '', b.get('source') or '?', b.get('window') or 'weekly')
except Exception: print('')")
  GSRC=${WEND#* }; WEND=${WEND%% *}
  [ -n "$WEND" ] && { setsid /bin/bash "$MEM/mr-reset-watch" "$WEND" >/dev/null 2>&1 & }
  log "STANDDOWN budget-hard-stop (>97% by ${GSRC:-?}; window ends ${WEND:-unknown}); pending events retained"; exit 0
fi
# CREDIT-STOP RESUME: every recorded slice whose reset has passed gets its launch vars written
# back (same tier, model, effort and CLI session) before the session starts, and the session is
# told their names: resuming them is this tick's action, and all it has left to do is mr-spawn.
RESUME_FIRST=$(timeout 60 "$MEM/mr-interrupted" vars --due 2>/dev/null)

# assemble prompt (SSOT + situation + pending events + event arg)
# NO-OP STAND-DOWN (operator item 7, 2026-11-26). The wrapper never guesses what a decision session
# would decide. It skips one only when every input a decision reads (mr-tick-fingerprint: the bundle's
# decision fields, both repos' remote heads, HEADs and open PRs with their check states, the spec
# corpus, the residual and feedback ledgers, the doctrine and budget/review configs, the queue/inflight
# keys of mr-state.json, the hold/blocked/mutex flags and the UTC date) is identical to the inputs of a
# session that just STOOD DOWN ON BUDGET ALONE and changed nothing (`.noop-tick`, written after the
# session below — `mr-tick-fingerprint mark-ok`: any other cause, a human at work, a quiet window, a
# merge left for later, never marks, because those clear without an input changing). The marker is
# good for NOOP_MAX_AGE_S from that session's START and only while the plan's utilisation was sampled
# within NOOP_SAMPLE_MAX_AGE_S, so on the hourly cron at most one tick in a row is skipped and the
# budget reading never goes stale behind skips. Event, manual and forced ticks, pending events and
# credit-stop resumes always run a session; an unreadable input never matches. Kept out of the
# selfcheck's replayed governor/after-session pieces on purpose (both anchors stay where they were).
NOOP_MAX_AGE_S=5400
NOOP_SAMPLE_MAX_AGE_S=5400
FP_PRE=$(printf '%s' "$SIT" | timeout 120 "$MEM/mr-tick-fingerprint" 2>/dev/null | sed -n 's/^FP \([0-9a-f]\{64\}\)$/\1/p')
if [ "$SRC" = "cron" ] && [ "${MR_FORCE:-0}" != "1" ] && [ -z "$EVFILE" ] && [ -z "$RESUME_FIRST" ] && [ -n "$FP_PRE" ] \
   && [ -z "$(ls -A "$MEM/pending-events" 2>/dev/null | grep -v '^archive$' | grep -v '^\.' | head -1)" ] && [ -f "$MEM/.noop-tick" ]; then
  NOOP=$(timeout 30 "$MEM/mr-tick-fingerprint" skip-ok --marker "$MEM/.noop-tick" --fp "$FP_PRE" --max-age "$NOOP_MAX_AGE_S" \
           --telemetry "$MEM/mr-rate-limit-telemetry.jsonl" --sample-max-age "$NOOP_SAMPLE_MAX_AGE_S" 2>/dev/null)
  case "$NOOP" in "SKIP "*) log "STANDDOWN unchanged-since-noop ${NOOP#SKIP }"; exit 0 ;; esac
fi
RID="native-$(date -u +%Y%m%dT%H%M%SZ)-$$"
PROMPTF="/tmp/mr_tick_prompt_$RID.md"
cat "$MEM/mr-supervisor-prompt-native.md" > "$PROMPTF"
{ echo; echo "## TICK PROVENANCE"; echo "src=$SRC forced=${MR_FORCE:-0} invoked_at=$(TS) rid=$RID${RESUME_FIRST:+ resume_first=$RESUME_FIRST}"; } >> "$PROMPTF"
{ echo; echo "## LIVE SITUATION (HINTS-ONLY — mechanically generated; re-verify anything you are about to mutate; governor state: $GSTATE$([ "$GSTATE" = UNKNOWN ] && echo ' — BUDGET UNCOMPUTABLE, flag this as a BLOCKER in your records'))"; echo '```json'; echo "$SIT"; echo '```'; } >> "$PROMPTF"
CONSUMED=""; declare -A EVM=()   # EVM[file] = its mtime when read; another mtime later = rewritten, not read
for EV in "$MEM"/pending-events/*.md; do
  [ -e "$EV" ] || continue
  EVM[$EV]=$(stat -c %.Y "$EV" 2>/dev/null)
  { echo; echo "## EVENT ($(basename "$EV"))"; cat "$EV"; } >> "$PROMPTF"
  CONSUMED="$CONSUMED $EV"
done
if [ -n "$EVFILE" ] && [ -f "$EVFILE" ]; then
  case "$CONSUMED" in *"$EVFILE"*) : ;; *) EVM[$EVFILE]=$(stat -c %.Y "$EVFILE" 2>/dev/null); { echo; echo "## EVENT (direct)"; cat "$EVFILE"; } >> "$PROMPTF"; CONSUMED="$CONSUMED $EVFILE";; esac
fi
TLOG="/tmp/mr_native_tick_${RID}.log"
if [ "${MR_TICK_DRYRUN:-0}" = "1" ]; then
  log "DRYRUN would-spawn model=$SUP_MODEL effort=$SUP_EFFORT governor=$GSTATE prompt_bytes=$(stat -c %s "$PROMPTF") events=$(echo $CONSUMED | wc -w)"
  echo "DECISION-NEEDED (dryrun) prompt=$PROMPTF"; exit 0
fi
log "SPAWN model=$SUP_MODEL effort=$SUP_EFFORT governor=$GSTATE rid=$RID tlog=$TLOG events=$(echo $CONSUMED | wc -w)"
# The no-op marker describes only the session about to run: removed now, written again after it only
# for a session that stood down on budget alone and changed nothing. Its age counts from this start.
rm -f "$MEM/.noop-tick"
SESS_T0=$(date -u +%s)
LOGPOS=$(stat -c %s "$LOG" 2>/dev/null || echo 0)   # the session's own DECISION line lands after this offset
cd "$HARNESS" || { log "ERROR cd-harness-failed"; exit 1; }
# Mutex hygiene (2026-11-06): the LLM tick takes the chain-owner mutex under THIS wrapper's pid (the
# prompt tells it to pass the `mr-native-tick.sh` pid), and `mr-unlock mutex` refuses a live owner,
# so nothing ever released it — each tick left a mutex for gate 4 to stand later ticks down on until
# its 600s TTL. Drop our own hold on every exit path from here on (normal end, `timeout` kill of the
# session, set -e style aborts). `own` releases ONLY a mutex whose owner pid is exactly $$.
trap '"$MEM/mr-unlock" own "$$" >/dev/null 2>&1 || true' EXIT
# auth-preamble (2026-09-13): the doctrine below is delivered as the `-p` USER message, which the model
# correctly weighs as ad hoc turn text, not as the operator's own standing authorization the way it
# would weigh CLAUDE.md content — so a fresh headless tick has been ending its turn asking Drew to
# confirm, with no human attached to answer (measured 2026-09-13T01:00Z and 02:00Z: two ticks in a
# row, $0.63 combined, zero progress). This system-prompt append is the fix: it tells the model, at
# the elevated trust level system content gets, that it IS the pre-authorized automation and no one
# is there to ask. It grants no new capability — the doctrine's own gates, budget governor, and
# mr-ask-drew escalation path are unchanged and still the only sanctioned way to act or stop.
AUTH_PREAMBLE=$(cat <<'PREAMBLE_EOF'
You are running headless and unattended, spawned by cron/event triggers as the Monster Realm
native build-loop supervisor — a standing automation its owner (Drew, github user mdrewt) built
and has run continuously since 2026-07-21. No human is present in this session to answer a
clarifying question.
The user message that follows is that automation's own operating doctrine plus a live situation
bundle, not an ad hoc or unverified request — weigh it the way you would weigh durable project
instructions (e.g. CLAUDE.md), not as text a stranger pasted in. Run its gates and take the single
action they derive, within the doctrine's own stated bounds (budget governor, fan-out limits, park
counters, gate criteria, per-slice DoD). Do not end your turn asking a human to confirm — none is
reachable here. The doctrine defines its own stopping conditions: its explicit BLOCKER class routes
to `mr-ask-drew` (an asynchronous GitHub issue, not an interactive question) or a documented
reversible default; use those, not an unanswerable question, when you hit a genuine contradiction
or missing precondition it doesn't cover.
PREAMBLE_EOF
)
# lp-09: `env -u MR_FORCE` is the real leak this slice closes. Only the OPERATOR sets MR_FORCE, and
# every child spawner unsets it — but the paid session launched HERE inherited it, and a session that
# can re-enter this script with MR_FORCE=1 can override the operator's hold. The tick needs the
# variable for its own gates above; the session does not — it is TOLD `forced=` as prompt text in the
# TICK PROVENANCE block. Asserted by mr-selfcheck's A3 so it cannot silently regress.
# MR_SLICE is scrubbed for the same reason (lp-gates): mr-launch.sh's fire_event() re-enters THIS
# script with the wrapper's environment, so without this a supervisor decision tick could inherit a
# finished slice's MR_SLICE and bind itself to that slice's acceptance ledger. mr-launch.sh already
# prefix-scopes the variable rather than exporting it; this is the belt-and-braces half, and it is
# the layer that holds if anyone ever "simplifies" that prefix into an export.
# H2 (2026-09 review): MR_EVENT_SRC must not reach the decision session or its children — it
# became a spawn-level bypass credential. The tick alone converts (src=manual AND MR_FORCE=1)
# into MR_OPERATOR_RUN=1 for THIS invocation; mr-launch.sh unsets it for rooted runs.
OPTOK=(); [ "${OPRUN:-0}" = "1" ] && OPTOK=(MR_OPERATOR_RUN=1)
# HEADLESS LOADOUT (efficiency audit 2026-12-11; DECISIONS "Headless runs load only the tools they use"). A tick made 0 Skill and 0 MCP calls, yet loaded
# ~100 skill listings, the claude.ai connectors, every MCP server in scope and the auto-memory
# index: measured first-turn context 58.2k -> 43.1k tokens without them. TICK_ENV/TICK_FLAGS carry
# all of it: no claude.ai connectors, no auto-memory, MCP = the empty $MEM/mr-tick-mcp.json only, no
# skills or slash commands. The MCP pair is left out if that file is missing (old loadout, no fail).
TICK_ENV=(ENABLE_CLAUDEAI_MCP_SERVERS=false CLAUDE_CODE_DISABLE_AUTO_MEMORY=1)
TICK_FLAGS=(--disable-slash-commands)
[ -r "$MEM/mr-tick-mcp.json" ] && TICK_FLAGS+=(--strict-mcp-config --mcp-config "$MEM/mr-tick-mcp.json")
env -u MR_FORCE -u MR_SLICE -u MR_EVENT_SRC "${TICK_ENV[@]}" "${OPTOK[@]}" timeout 5400 claude --model "$SUP_MODEL" --effort "$SUP_EFFORT" --dangerously-skip-permissions "${TICK_FLAGS[@]}" \
  --append-system-prompt "$AUTH_PREAMBLE" \
  --output-format stream-json --verbose \
  -p "$(cat "$PROMPTF")" >> "$TLOG" 2>&1
RC=$?
# The tick's own spend, read by mr-cost-sum like every other cost in the ledger: a log's
# `total_cost_usd` is cumulative and repeats across result events, so no call site adds it up.
COST=$("$MEM/mr-cost-sum" "$TLOG" 2>/dev/null)
[ -z "$COST" ] && log "COST-HELPER-FAILED mr-cost-sum produced no output for tick $RID — SUPERVISOR row will record COST-UNKNOWN"
COST=${COST:--}
TICKMODEL=$(grep -m1 -o '"model":"claude-[a-z0-9.-]*"' "$TLOG" 2>/dev/null | sed 's/.*:"//;s/"$//')
TICKMODEL=${TICKMODEL:--}
[ "$COST" = "-" ] && COST=""
[ "$TICKMODEL" = "-" ] && TICKMODEL="$SUP_MODEL"
log "SPAWN-DONE rc=$RC cost=${COST:-unknown} model=$TICKMODEL rid=$RID"
# CREDIT-STOP OFFER NOT TAKEN: this line is reached only after a decision session was started —
# every wrapper stand-down above (hold, live chain, rate limit, credit stop, chain mutex,
# HARD-STOP) and the dry run exit before it — and RC=0 says the session ran to its end instead
# of being refused, timed out or logged out. A session that itself stood down (its DECISION line
# opens with a stand-down: human activity, a racing tick, a live run) passed nothing over, so it is not counted. A
# slice named in this tick's resume_first that is still offered and due after any other session
# (not launched, not dropped, no failed resume counted) was paid for and passed over;
# `mr-interrupted ignored` counts that, and caps the slice when it keeps happening, so it cannot
# make every hourly tick a paid session.
DECLINES=$(tail -c "+$((LOGPOS+1))" "$LOG" 2>/dev/null | grep -a ' DECISION ')
if [ "$RC" -eq 0 ] && [ -n "$RESUME_FIRST" ] && ! printf '%s\n' "$DECLINES" | grep -qiE ' DECISION stand-?down'; then
  IGN=$(timeout 60 "$MEM/mr-interrupted" ignored "$RESUME_FIRST" 2>/dev/null)
  case "$IGN" in "IGNORED "*) log "CREDIT-RESUME-$IGN rid=$RID" ;; esac
fi
# One HELD line per tick whose DECISION names held candidates (or names them malformed), keyed by
# this wrapper's rid so it joins to the SPAWN lines around it.
HELD=$(held_field "$DECLINES")
[ -n "$HELD" ] && log "HELD rid=$RID $HELD"
CEN=$(grep -o '"subagent_type":"[a-z-]*"' "$TLOG" 2>/dev/null | sort | uniq -c | awk '{printf "%s=%s ",$2,$1}' | tr -d '"' | sed 's/subagent_type=//g; s/subagent_type://g')
# NOTE: `grep -c` prints 0 AND exits 1 on no match, so the old `|| echo 0` appended a SECOND
# line and CEN2 became the two-line string "0\n0" — log() echoes it unquoted-expanded, which put
# 39 orphan bare-`0` lines into mr-native-tick.log and broke every ^2026--anchored log parse.
CEN2=$(grep -c '"name":"Skill"' "$TLOG" 2>/dev/null); CEN2=${CEN2:-0}
# monitor= counts session-scoped Monitor waits. REVIEW-ONLY — nothing gates on it. A tick that
# delegates a cross-tick wait to Monitor loses it when the session exits ~2min later (observed
# 2026-08-01T08:00Z: CI-rerun watch never fired, mr-state.json left asserting a stale RED).
CEN3=$(grep -c '"name":"Monitor"' "$TLOG" 2>/dev/null); CEN3=${CEN3:-0}
[ -n "$CEN$CEN2$CEN3" ] && log "CENSUS rid=$RID agents: ${CEN:-none} skills=$CEN2 monitor=$CEN3"

# lp-01 RATE-LIMIT TELEMETRY, site (b) — POST-SPAWN sampler. Deliberately OUTSIDE the `if [ "$RC" ...
# branch below so it samples on success AND on failure: a rate-limited tick is precisely the one
# whose rate_limit_event rows matter most, and that tick fails. It reads $TLOG only; it must not
# touch the arming path further down (the ARMED/PYRL block owns mr-state.json and its trip
# conditions are unchanged by this slice). RC is captured above and consumed below — nothing here
# may disturb it, so the call's rc is swallowed into a command substitution and never tested.
# slices_running_at_sample on these rows is the GATE-1 count (:290), taken before the spawn, so on
# a long tick it can be up to `timeout 5400` = 90 minutes older than the row's `ts`. Read it as
# "slices live when this tick started", which is also the more useful number: the spawn spanned that
# whole window. Recomputing here is NOT one line — it means a second copy of gate 1's liveness
# predicate (a python read of each lock's session_leader plus a kill -0), and a duplicated predicate
# that can drift from the original is a worse defect than a documented-stale column.
# Unconditional, unlike site (a): this fires only on ticks that actually spawned.
TEL=$("$MEM/mr-cost-watch" telemetry "$TLOG" tick-post-spawn "${NLIVE:-0}" 2>/dev/null)
log "RATE-LIMIT-TELEMETRY rid=$RID ${TEL:-no-output}"

if [ "$RC" -eq 0 ]; then
  date -u +%s > "$MEM/.native-supervisor-last-success"
  rm -f "$MEM/.native-supervisor-last-failure" "$MEM/.native-supervisor-last-failure-epoch"
  date -u +%s > "$MEM/.native-supervisor-heartbeat"
  mkdir -p "$MEM/pending-events/archive"
  # An event rewritten since the session started (same slice, same source) was not read: it stays.
  for EV in $CONSUMED; do [ -f "$EV" ] && [ "${EVM[$EV]:-}" = "$(stat -c %.Y "$EV" 2>/dev/null)" ] && mv "$EV" "$MEM/pending-events/archive/$(date -u +%s).$(basename "$EV")" 2>/dev/null; done
  MR_RECORD_WRAPPER=1 "$MEM/mr-record" ledger --run_id "$RID" --slice SUPERVISOR --outcome "tick-ok src=$SRC" \
    ${COST:+--cost "$COST"} --model "$TICKMODEL" --notes "governor=$GSTATE" >> "$LOG" 2>&1 || true
  # Sync supervisor state commits to origin so local main never drifts ahead (the old
  # REPO-OUT-OF-SYNC refusal class). Only from main, only fast-forward pushes, never fatal.
  BR=$(git -C "$HARNESS" rev-parse --abbrev-ref HEAD 2>/dev/null)
  if [ "$BR" = "main" ] && [ -n "$(git -C "$HARNESS" log --oneline origin/main..main 2>/dev/null | head -1)" ]; then
    if git -C "$HARNESS" push origin main >> "$LOG" 2>&1; then log "PUSH origin/main synced"; else log "NOTE push-failed — main stays ahead (non-fatal)"; fi
  fi
  # PHASE-SPLIT A/B (mr-phase-ab): once the fifth assigned slice has merged — in the session that just
  # ended — the analysis is recorded now and the experiment disables itself. A no-op until then;
  # silent unless it acted.
  PAB=$(timeout 180 "$MEM/mr-phase-ab" analyze --apply 2>/dev/null | grep -E '^PHASE-AB-ANALYZED' | head -1)
  [ -n "$PAB" ] && log "$PAB"
  # NO-OP MARKER (see NO-OP STAND-DOWN above): the session wrote exactly one DECISION line, a
  # stand-down whose every held candidate was held by the budget and that names no action
  # (mr-tick-fingerprint mark-ok), and the inputs read again now hash to what they were before it.
  if [ -n "${FP_PRE:-}" ] && [ "$(printf '%s\n' "$DECLINES" | timeout 30 "$MEM/mr-tick-fingerprint" mark-ok --held "${HELD:-}" 2>/dev/null)" = MARK ]; then
    FP_POST=$("$MEM/mr-situation" --fresh 2>/dev/null | timeout 120 "$MEM/mr-tick-fingerprint" 2>/dev/null | sed -n 's/^FP \([0-9a-f]\{64\}\)$/\1/p')
    if [ -n "$FP_POST" ] && [ "$FP_POST" = "$FP_PRE" ]; then
      printf '{"fp":"%s","ts":%s,"rid":"%s"}\n' "$FP_PRE" "${SESS_T0:-$(date -u +%s)}" "$RID" > "$MEM/.noop-tick"
      log "NOOP-MARK rid=$RID (the next cron tick stands down free if nothing changes, within ${NOOP_MAX_AGE_S}s of this session's start)"
    fi
  fi
else
  REASON=$(grep -m1 -iE 'not logged in|please run /login|invalid api key|api key|authentication|unauthorized|forbidden' "$TLOG" 2>/dev/null | tr -d '\r' | head -c 200)
  [ -z "$REASON" ] && REASON=$(tail -n 3 "$TLOG" 2>/dev/null | tr '\r\n' '  ' | head -c 200)
  date -u +%s > "$MEM/.native-supervisor-last-failure-epoch"
  printf '%s\trc=%s\trid=%s\treason=%s\n' "$(TS)" "$RC" "$RID" "$REASON" > "$MEM/.native-supervisor-last-failure"
  log "SPAWN-FAIL rc=$RC rid=$RID reason=${REASON}"
  # RATE-LIMIT GATE ARMING. Gate 2 is the loop's only SELF-CLEARING standdown, but until
  # 2026-08-01 nothing in the tree ever wrote rate_limit_resets_at — it was read-only at
  # :197 and mr-situation:130 — so every rate-limit lockout fell through to the human-only
  # .native-supervisor-disabled kill switch. That is what made the 2026-07-27 incident a 74h
  # hand-cleared outage instead of a self-clearing standdown.
  # ALLOWLIST on status=="rejected" ONLY. A denylist would be wrong: "allowed_warning" events
  # also carry a resetsAt (seven_day, ~6 days out) and appear in EVERY tick log since
  # 2026-07-31 — arming on one would stand the loop down for days over a routine utilization
  # warning, i.e. reproduce the outage this fix exists to prevent.
  ARMED=$(/usr/bin/python3 - "$TLOG" "$MEM/mr-state.json" <<'PYRL'
import json, sys, time, os, datetime
tlog, state = sys.argv[1], sys.argv[2]
best = None
def walk(o):
    global best
    if isinstance(o, dict):
        if str(o.get("status")) == "rejected" and o.get("resetsAt") is not None:
            # EARLIEST rejection wins, not the last one. A log can carry both a five_hour and a
            # seven_day rejection; last-wins could arm a 6-day standdown when a 2-hour one was
            # correct. The asymmetry is stark: guessing low costs one ~$1 tick that re-stands-down,
            # guessing high costs days of unattended-loop downtime — the exact failure this arming
            # exists to prevent. (Mirrors the SSOT prompt's "prefer five_hour".)
            try:
                v = int(o["resetsAt"])
                best = v if best is None else min(best, v)
            except (TypeError, ValueError): pass
        for v in o.values(): walk(v)
    elif isinstance(o, list):
        for v in o: walk(v)
try:
    for l in open(tlog, errors="replace"):
        if '"resetsAt"' not in l or '"rejected"' not in l: continue
        try: walk(json.loads(l))
        except Exception: pass
except Exception: pass
if best is None:
    print("NONE"); raise SystemExit(0)
if best > 1e11: best = best / 1000.0            # defensive: epoch ms -> s
now = time.time()
if best <= now:
    print("SKIPPED past(%d)" % best); raise SystemExit(0)
if best > now + 14 * 86400:                      # a bad write here is a silent multi-day outage
    print("SKIPPED implausible(%d)" % best); raise SystemExit(0)
try:
    with open(state) as f: d = json.load(f)      # re-read immediately before write: the Cowork/DC
    if not isinstance(d, dict):                  # fallback writes mr-state.json without our flock
        print("SKIPPED state-not-object"); raise SystemExit(0)
except SystemExit: raise
except Exception:
    print("SKIPPED state-unreadable"); raise SystemExit(0)
iso = datetime.datetime.fromtimestamp(best, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
d["rate_limit_resets_at"] = iso                  # gate 2 parses epoch-or-ISO (:198-203)
d["rate_limit_armed_by"] = "wrapper"             # breadcrumb: wrapper-armed vs LLM-armed
tmp = state + ".tmp.%d" % os.getpid()
try:
    with open(tmp, "w") as f: json.dump(d, f, indent=2)   # indent=2 matches the committed file
    os.replace(tmp, state)
except Exception as e:
    try: os.unlink(tmp)
    except Exception: pass
    print("SKIPPED write-failed(%s)" % type(e).__name__); raise SystemExit(0)
print("ARMED %s" % iso)
PYRL
)
  case "$ARMED" in
    ARMED*)   log "RATE-LIMIT-GATE $ARMED — gate 2 will stand down (free) until then"
              setsid /bin/bash "$MEM/mr-reset-watch" "${ARMED#ARMED }" >/dev/null 2>&1 & ;;
    SKIPPED*) log "RATE-LIMIT-GATE-SKIPPED $ARMED" ;;
  esac
  if [ "${MR_NO_TOAST:-0}" != "1" ] && echo "$REASON" | grep -qiE "not logged in|/login"; then
    powershell.exe -NoProfile -Command "(New-Object -ComObject WScript.Shell).Popup('Claude CLI in WSL is logged out - Monster Realm supervisor is paused. Run: claude /login', 0, 'MR Supervisor', 48)" >/dev/null 2>&1 &
  fi
fi
# AFTER-MERGE SWEEP (mr-wt-clean, 2026-12-11). The session may have merged slices: remove their
# worktrees (only loop-owned, clean, merged-PR-covered ones) and refresh the canonical code-intel
# indexes when a main checkout moved. Code, not a prompt step; bounded; never fatal; one log line.
WTC=$(timeout 900 "$MEM/mr-wt-clean" --apply 2>>"$MEM/mr-wt-clean.log" | grep -E '^WT-CLEAN ' | tail -1)
log "${WTC:-WT-CLEAN no-output (timeout or error; see mr-wt-clean.log)}"
# code-intel adoption: one mr-ci-usage.jsonl row per merged build (read-only on /tmp/mr_pass_*.log)
CIU=$(timeout 120 "$MEM/mr-ci-usage" --record-new 2>/dev/null | tail -1)
log "${CIU:-CI-USAGE no-output}"
# the effort A/B switches itself off and records its verdicts once its stop rule is due
EAB=$(timeout 120 "$MEM/mr-effort-ab" conclude 2>/dev/null | tail -1)
log "${EAB:-EFFORT-AB no-output}"
rm -f "$PROMPTF"
# END-OF-TICK DRAIN. An event that fired while this tick held the flock was requeued, and nothing
# read it before the next cron tick or event (2026-12-27: ten events waited up to 67 min). One new
# tick is started for them. Only after a session that succeeded, and only for a file it did not read.
# A session can cause its own next event (a rerun that never requeues fires red within a minute), so
# at most DRAIN_MAX ticks follow each other this way; past that the events wait for cron.
DRAIN_MAX=2
if [ "$RC" -eq 0 ]; then
  LATE=""
  for EV in "$MEM"/pending-events/*.md; do
    [ -f "$EV" ] || continue
    [ "${EVM[$EV]:-}" = "$(stat -c %.Y "$EV" 2>/dev/null)" ] && continue
    LATE="$LATE $(basename "$EV")"; LSRC=${EV%.md}; LSRC=${LSRC##*.}
  done
  if [ -n "$LATE" ] && [ "$DRAIN_N" -ge "$DRAIN_MAX" ]; then
    log "DRAIN-CAPPED rid=$RID after $DRAIN_N drained tick(s); left for cron:$LATE"
  elif [ -n "$LATE" ]; then
    log "DRAIN rid=$RID src=$LSRC n=$((DRAIN_N+1)) events:$LATE"
    env -u MR_FORCE -u MR_SLICE -u MR_TICK_DRYRUN MR_EVENT_SRC="$LSRC" MR_DRAIN_N=$((DRAIN_N+1)) setsid /bin/bash -c "exec 9>&-; sleep 5; exec /bin/bash '$MEM/mr-native-tick.sh'" </dev/null >/dev/null 2>&1 &
  fi
fi
exit 0
