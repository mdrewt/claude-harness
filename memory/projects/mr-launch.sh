#!/usr/bin/env bash
# mr-launch.sh v2 <slice> [model] [effort] [repo] [resume-session] — detached rooted-run wrapper with bounded auto-resume.
# v2 (2026-07-24): --effort pass-through (default high) · ATTEMPT markers · auth fast-fail ·
# same-signature dead-stop · haiku triage for ambiguous failures · escalate-on-final-attempt
# opus->fable@high (MR_NO_ESCALATE=1 disables; skipped if fable 7d spend > guard) ·
# done/crash event bridge -> pending-events + tick spawn (MR_NO_EVENT_BRIDGE=1 disables) ·
# one-model-limit fallback: a session refused on its model's OWN limit continues once on the
# model_fallback model (fable->opus), same effort/tier, unless a stop flag is up or the shared
# windows read HARD-STOP (model_fallback below).
# Contract preserved from v1: brief /tmp/mr_pass_<slice>.md · stream-json log/err · stop-flags ·
# terminal_pr_open · transient auto-resume · .done = "EXIT=<rc> ATTEMPTS=<n>".
# [resume-session] = the CLI session id of this slice's session that a credit stop interrupted: the
# first attempt continues that session (its context holds the work in progress) when its transcript
# is on disk, and falls back to a new session from the brief when it is not or the CLI cannot resume
# it; the fallback is one line in the pass log (RESUME-FALLBACK / RESUME-FAILED).
# 2026-12-11 (efficiency audit): every `claude` call carries the headless loadout (CLAUDE_HEADLESS:
# two code-intel MCP servers, non-game plugins and synced skills off); a fresh launch at the default
# effort runs at the mr-effort-ab arm (EFFORT_ARM=medium|high|off on every ATTEMPT line).
# Caller MUST launch detached: setsid bash mr-launch.sh <slice> [model] [effort] & disown
set -u
exec 9>&- 2>/dev/null || true   # drop inherited tick-flock fd (prevents lock wedge)
unset MR_FORCE MR_TICK_DRYRUN MR_OPERATOR_RUN MR_EVENT_SRC 2>/dev/null || true   # operator-forced-ness and its token must NOT propagate to rooted runs or event ticks (pause semantics; fire_event re-sets MR_EVENT_SRC explicitly)
# A tick runs with auto-memory off (mr-native-tick.sh TICK_ENV) and spawns this wrapper via mr-spawn,
# so the variable arrives here; builders keep auto-memory ON (they read topic files). fire_event's
# tick sets it again itself. Pinned by mr-selfcheck (gates-automemory-*).
unset CLAUDE_CODE_DISABLE_AUTO_MEMORY 2>/dev/null || true
# lp-gates: MR_SLICE binds a session to its acceptance ledger for the Stop hook. It is
# PREFIX-SCOPED on each `claude` invocation below and deliberately NOT exported at script scope:
# fire_event() spawns mr-native-tick.sh with this wrapper's environment, so a script-scope export
# would hand a SUPERVISOR decision tick a slice's MR_SLICE — the same leak class the line above
# exists to prevent. mr-native-tick.sh additionally scrubs it (`env -u MR_SLICE`) as belt-and-braces.
S="${1:?usage: mr-launch.sh <slice> [model] [effort] [repo]}"
MODEL="${2:-opus}"
EFFORT="${3:-high}"
MAX_ATTEMPTS=3
HARNESS=/home/mdrewt/projects/ai-apps/claude-harness
PROJDIR="$HARNESS/projects/monster-realm"  # cwd for rooted runs: project-level .claude (31 domain skills, desync-guard, reducer-security-auditor) is only discovered from inside PROJ; harness .claude still inherited via ancestor walk (probe-verified 2026-07-26)
MEM=$HARNESS/memory/projects
export MEM   # builders and their lens subagents call $MEM/mr-cg-index (agent defs name it so)
# lp-00 repo routing. $4 is authoritative (mr-spawn passes it, derived from declared touches via
# mr-repo-of); absent, fall back to the lock, then to `project` — so a hand-run mr-launch.sh keeps
# its pre-lp-00 behaviour exactly. RUNDIR is the cwd (and therefore which .claude is discovered);
# PRREPO is what terminal_pr_open polls. Getting PRREPO wrong is the expensive one: polling the
# wrong repo makes terminal_pr_open permanently false, which burns all 3 attempts on a finished run.
REPO="${4:-}"
if [ -z "$REPO" ] && [ -r "$MEM/.harness-runner.$S.lock" ]; then
  REPO=$(/usr/bin/python3 -c "import json,sys;print(json.load(open(sys.argv[1])).get('repo','') or '')" "$MEM/.harness-runner.$S.lock" 2>/dev/null || echo "")
fi
case "${REPO:-project}" in
  harness) RUNDIR="$HARNESS"; OTHERDIR="$PROJDIR"; PRREPO="mdrewt/claude-harness" ;;
  *)       REPO=project; RUNDIR="$PROJDIR"; OTHERDIR="$HARNESS"; PRREPO="mdrewt/monster-realm" ;;
esac
B="/tmp/mr_pass_$S.md"; L="/tmp/mr_pass_$S.log"; E="/tmp/mr_pass_$S.err"; D="/tmp/mr_pass_$S.done"
# TOOLCHAIN PATH (2026-11-26). A run inherits the cron tick's PATH, which puts /usr/bin ahead of the
# asdf shims: node resolved to v18 and just to 1.21 (the project pins Node 24.x and just 1.58 in
# .tool-versions), cargo was absent, and 38 of 40 runs rebuilt PATH by hand from a memory note.
# The asdf shims resolve each pinned tool from the worktree's own .tool-versions, ~/.cargo/bin holds
# the rustup toolchain and ~/.local/bin the spacetime CLI. Only the Node and just shims go first,
# through a small directory of links: putting the whole shims directory first would also swap the
# run's python3/pip (asdf 3.14 for the system 3.12 and its packages). Scoped to the `claude`
# invocations only (PATH="$RUN_PATH" on each), so this wrapper's own commands keep their PATH.
TC_BIN=/tmp/harness-toolchain-bin   # not /tmp/mr_*: the selfcheck sandboxes that prefix and clears what it finds there
mkdir -p "$TC_BIN" 2>/dev/null
for _t in node npm npx corepack just; do
  [ -x "$HOME/.asdf/shims/$_t" ] && ln -sfn "$HOME/.asdf/shims/$_t" "$TC_BIN/$_t" 2>/dev/null
done
RUN_PATH="$TC_BIN:$HOME/bin:$HOME/.cargo/bin:$HOME/.local/bin:$PATH"   # ~/bin holds asdf, which the shims exec
toolchain_line(){   # one line after the ATTEMPT=1 marker: what the run's shell will resolve
  local v
  v=$(cd "$RUNDIR" 2>/dev/null && PATH="$RUN_PATH" timeout 20 bash -c '
    n=$(node --version 2>/dev/null); j=$(just --version 2>/dev/null | cut -d" " -f2)
    c=$(cargo --version 2>/dev/null | cut -d" " -f2)
    s=$(spacetime --version 2>/dev/null | sed -n "s/.*tool version \([0-9][0-9.]*\);.*/\1/p")
    printf "node=%s just=%s cargo=%s spacetime=%s" "${n:-none}" "${j:-none}" "${c:-none}" "${s:-none}"' 2>/dev/null)
  echo "TOOLCHAIN ${v:-unresolved} CBM_MCP=${CBM_MCP:-shared} TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
}
# HEADLESS LOADOUT (efficiency audit 2026-12-11; DECISIONS "Headless runs load only the tools they use"). A rooted run loaded the interactive loadout:
# the claude.ai connectors, every MCP server in scope (three gitmcp doc servers and the user-scope
# spacetimedb-docs-v2-6-0: 0 calls across 5 builds, and both serve the wrong SpacetimeDB version),
# the synced non-game plugins and the synced claude.ai skill listings. Every `claude` invocation
# below carries "${CLAUDE_HEADLESS[@]}": MCP = only codegraph + codebase-memory-mcp
# ($MEM/mr-headless-mcp.json); off = every synced plugin (engineering, productivity,
# cowork-plugin-management, pdf-viewer: no monster-realm use), the built-in plugin-authoring (Claude
# Code mods) and each synced `anthropic-skills:*` skill (office documents, browsers, art). Kept on:
# skills (builders call Skill 3-5 times a build), auto-memory (they read topic files), and the other
# built-in plugins: agents-md loads AGENTS.md, the rules SSOT of both repos; telemetry, privacy,
# verbs and easel are CLI internals with no listing to save. A piece whose input is missing is left
# out, so a missing file degrades to the old loadout instead of failing the launch.
export ENABLE_CLAUDEAI_MCP_SERVERS=false   # the claude.ai connectors; fire_event's tick inherits it and sets it itself
CLAUDE_HEADLESS=()
# PER-WORKTREE cbm (2026-12-11; mr-cg-index "CBM"). The run's cbm MCP server gets its slice
# worktree's own daemon domain (CBM_CACHE_DIR + CBM_RUNTIME_DIR from `mr-cg-index --cbm-env`), so the
# builder and every subagent it spawns query the slice's code by MCP. The headless tool profile has no
# index_repository; `mr-cg-index <wt>` writes the index, and nothing here can write the shared store. The worktree need not exist yet: the dirs
# are keyed by its path and live outside it. Any failure keeps the shared config (master snapshot).
MCP_CFG="$MEM/mr-headless-mcp.json"
CBM_MCP="shared(no per-worktree env)"   # on the TOOLCHAIN line: which index the builder's cbm MCP serves
if [ -r "$MCP_CFG" ] && CBM_ENV=$("$MEM/mr-cg-index" --cbm-env "$RUNDIR/.claude/worktrees/$S" 2>/dev/null) \
   && CBM_ENV="$CBM_ENV" /usr/bin/python3 -c '
import json, os, sys
cfg = json.load(open(sys.argv[1]))
env = dict(l.split("=", 1) for l in os.environ["CBM_ENV"].splitlines() if "=" in l)
srv = cfg["mcpServers"]["codebase-memory-mcp"]
srv["env"] = dict(srv.get("env") or {}, **env)
tmp = sys.argv[2] + ".tmp"
json.dump(cfg, open(tmp, "w"), indent=2)
os.replace(tmp, sys.argv[2])' "$MCP_CFG" "/tmp/mr_mcp_$S.json" 2>/dev/null; then
  MCP_CFG="/tmp/mr_mcp_$S.json"; CBM_MCP=worktree
fi
[ -r "$MCP_CFG" ] && CLAUDE_HEADLESS+=(--strict-mcp-config --mcp-config "$MCP_CFG")
HEADLESS_SETTINGS=$(/usr/bin/python3 -c '
import glob, json, os
home = os.path.expanduser("~")
plugins = {"%s@synced" % n: False for n in ("engineering", "productivity", "cowork-plugin-management", "pdf-viewer")}
for m in glob.glob(home + "/.claude/plugins/synced/*/manifest.json"):
    try:
        plugins.update({"%s@synced" % p["name"]: False for p in json.load(open(m)).get("plugins", []) if p.get("name")})
    except Exception:
        pass
plugins["cc-plugin-plugin-authoring@builtin"] = False
off = {"anthropic-skills:" + os.path.basename(os.path.dirname(p)): "off"
       for p in glob.glob(home + "/.claude/skills/synced/*/*/SKILL.md")}
print(json.dumps({"enabledPlugins": plugins, "skillOverrides": off}, sort_keys=True, separators=(",", ":")))' 2>/dev/null)
[ -n "$HEADLESS_SETTINGS" ] && CLAUDE_HEADLESS+=(--settings "$HEADLESS_SETTINGS")

fire_event(){ # $1=src(done|crash) $2=headline
  [ "${MR_NO_EVENT_BRIDGE:-0}" = "1" ] && return 0
  EV="$MEM/pending-events/$S.$1.md"
  EVT="$EV.building.$$"
  { echo "EVENT src=$1 slice=$S at=$(date -u +%Y-%m-%dT%H:%M:%SZ) — $2"
    echo "--- .done ---"; cat "$D" 2>/dev/null
    echo "--- log tail (40) ---"; tail -n 40 "$L" 2>/dev/null | cut -c1-400
    echo "--- err tail (20) ---"; tail -n 20 "$E" 2>/dev/null | cut -c1-400
    if [ "$1" = "crash" ]; then
      WT=$(git -C "$RUNDIR" worktree list 2>/dev/null | grep -i "$S" | awk '{print $1}' | head -1)
      [ -n "$WT" ] && { echo "--- worktree status ($WT) ---"; git -C "$WT" status --short 2>/dev/null | head -20; }
    fi
  } > "$EVT" 2>/dev/null
  # advisory local-model summary (free; we are already detached). Never gates anything.
  # Assembled into the temp file and mv'd atomically so a concurrent tick can never consume a half-built event.
  if [ "${MR_NO_OLLAMA:-0}" != "1" ] && [ -x "$MEM/mr-ollama" ]; then
    SUMM=$("$MEM/mr-ollama" summarize-run "$S" 2>/dev/null | head -c 3000)
    case "$SUMM" in
      OLLAMA-UNAVAILABLE*|"") : ;;
      *) { echo "--- LOCAL-MODEL SUMMARY (ornith, ADVISORY ONLY — verify against ground truth) ---"; echo "$SUMM"; } >> "$EVT" 2>/dev/null ;;
    esac
  fi
  mv "$EVT" "$EV" 2>/dev/null || true
  MR_EVENT_SRC=$1 setsid /bin/bash "$MEM/mr-native-tick.sh" "$EV" >/dev/null 2>&1 &
}
fail() { echo "EXIT=$1 ATTEMPTS=${A:-0}" >"$D"; fire_event crash "wrapper-fail rc=$1"; exit "$1"; }
cd "$HARNESS" || fail 127
[ -r "$B" ] || fail 66

terminal_pr_open() {
  # Terminal = PR OPEN or MERGED (2026-07-24). FAIL-SAFE (2026-07-25 gh outage): gh itself failing
  # (missing shim/auth/network) means we CANNOT know -> treat as TERMINAL: stop resumes, let the
  # supervisor triage from .done + crash event. Blind resumes cost attempts; early stop is cheap.
  local out rc
  out=$(gh pr list -R "$PRREPO" --state all -L 40 --json headRefName,state \
    -q '.[] | select(.state=="OPEN" or .state=="MERGED") | .headRefName' 2>/dev/null); rc=$?
  if [ "$rc" -ne 0 ]; then echo "TERMINAL-CHECK-INDETERMINATE gh rc=$rc" >>"$L" 2>/dev/null; return 0; fi
  # ANCHORED match (2026-07-25): unanchored grep cross-matched slice ids (pt-c1 hit pt-c1b's branch;
  # slice 'B' matched any branch containing 'b') — false terminal states mask premature stops.
  printf '%s\n' "$out" | grep -qiE "(^|/|-|_)${S}([-_]|$)"
}
transient_failure() {
  { tail -c 4096 "$E" 2>/dev/null; tail -n 3 "$L" 2>/dev/null; } | grep -qiE \
    'overloaded|api error: 5[0-9][0-9]|"type":"overloaded_error"|internal server error|econnreset|etimedout|socket hang up|fetch failed|network error|connection (refused|reset)'
}
auth_failure() {
  { tail -c 2048 "$E" 2>/dev/null; tail -n 3 "$L" 2>/dev/null; } | grep -qiE 'not logged in|please run /login|invalid api key|unauthorized'
}
fable_budget_ok() {
  # Single-source budget math: delegate to mr-situation (45s cache; --no-gh keeps it <1s).
  # Empty/parse-failure -> OVER (skip escalation; budget-conservative; wrapper logs the skip).
  "$MEM/mr-situation" --no-gh 2>/dev/null | /usr/bin/python3 -c '
import json,sys
try:
    ok=json.load(sys.stdin).get("budget",{}).get("fable_ok")
    print("OK" if ok is True else "OVER")
except Exception:
    print("OVER")' 2>/dev/null || echo OVER
}
budget_state() {
  # mr-situation's `budget.state` (the shared windows): NORMAL | SOFT-PAUSE | HARD-STOP | UNKNOWN.
  "$MEM/mr-situation" --no-gh 2>/dev/null | /usr/bin/python3 -c '
import json,sys
try:
    print(json.load(sys.stdin).get("budget",{}).get("state") or "UNKNOWN")
except Exception:
    print("UNKNOWN")' 2>/dev/null || echo UNKNOWN
}
# (haiku triage hop removed 2026-07-26 — 0 invocations ever; the local-model triage below covers the identical ambiguous-failure class for $0 and works during API outages. Rollback: git history.)

# Who fixes a red master, said last in every --resume prompt (mr-interrupted's master_rule says the
# same in a resumed slice's brief). A resumed session reads its whole context again, and a brief
# rendered from an older template tells every run to fix master; the prompt is the newest instruction
# and says it overrides. A ci-fix-* slice is the one run whose work is master.
case "$S" in
  ci-fix-*) MASTER_RULE="A red master is this slice's own work: it is the ci-fix run that owns master, so keep fixing it." ;;
  *) MASTER_RULE="A red master has one owner, the supervisor's ci-fix-* run: never fix or revert master in this session — this overrides the brief and anything else this session read earlier — and keep building $S." ;;
esac
# PHASE-SPLIT EXPERIMENT (operator item 2, 2026-11-26; mr-phase-ab's header). A slice assigned
# `phased` runs as up to three sessions — plan (+ red tests) | build | finish — each started fresh
# from the brief plus that phase's PHASED RUN block (mr-phase-protocol.md); a session ends its phase
# by writing the handoff whose line 1 names the next phase. The arm is asked on EVERY launch (a slice
# keeps its arm across relaunches and credit-stop resumes), and the phase to run is the one the
# record and the handoff say is current. `control` and `off` behave exactly as before.
PHASE=""; PHASES_RUN=0; A_TOTAL=0; PHASE_PENDING=""
LAUNCH_MODEL="$MODEL"; LAUNCH_EFFORT="$EFFORT"   # a phase starts on these: an escalation is the phase's own
TIER=$(/usr/bin/python3 -c "import json,sys;print(json.load(open(sys.argv[1])).get('tier') or 'routine')" "/tmp/mr_pass_$S.vars.json" 2>/dev/null || echo routine)
# EFFORT A/B (efficiency audit 2026-12-11; DECISIONS "Builder effort is an A/B experiment"). A FRESH launch at the default
# effort (`high`) asks for its arm and runs at it; `off` keeps the passed effort. Not asked when the
# effort was forced: any other effort, or `"effort_forced": true` in the vars. A resume is off: a
# credit-stop session ($5), a parked worktree (vars resume_block/resume_session) or, decided by the
# tool, a slice the ledger shows already ran. Every later session of this launch (auto-resume,
# fallback, phase advance) keeps the effort set here; the final-attempt Fable escalation stays high.
# EFFORT_ARM ends every ATTEMPT line.
EFFORT_ARM=off
if [ "$EFFORT" = high ]; then
  read -r _forced _resume _vtype < <(/usr/bin/python3 -c '
import json, re, sys
try:
    v = json.load(open(sys.argv[1]))
    v = v if isinstance(v, dict) else {}
except Exception:
    v = {}
forced = 1 if v.get("effort_forced") is True else 0
resume = 1 if (sys.argv[2] or v.get("resume_block") or v.get("resume_session")) else 0
t = re.sub(r"[^a-z-]", "", str(v.get("type") or ""))
print(forced, resume, t)' "/tmp/mr_pass_$S.vars.json" "${5:-}" 2>/dev/null)
  if [ "${_forced:-0}" = 0 ]; then
    _arm=$(timeout 30 "$MEM/mr-effort-ab" assign --slice "$S" --tier "$TIER" --type "${_vtype:-}" --resume "${_resume:-1}" --repo "$REPO" 2>/dev/null | head -1)
    case "$_arm" in medium|high) EFFORT_ARM="$_arm"; EFFORT="$_arm"; LAUNCH_EFFORT="$_arm" ;; esac
  fi
fi
ARM=$(timeout 30 "$MEM/mr-phase-ab" assign --slice "$S" --repo "$REPO" --tier "$TIER" 2>/dev/null | head -1)
case "$ARM" in phased|control) : ;; *) ARM=off ;; esac
if [ "$ARM" = phased ]; then
  PHASE=$(timeout 30 "$MEM/mr-phase-ab" current --slice "$S" 2>/dev/null | head -1)
  case "$PHASE" in plan|build|finish) : ;; *) PHASE=plan ;; esac
fi
# The prompt of every NEW session: the brief, plus the phase block for a phased slice.
new_prompt(){
  cat "$B"
  if [ "$ARM" = phased ] && [ -n "$PHASE" ]; then printf '\n\n'; "$MEM/mr-phase-ab" prompt --slice "$S" --phase "$PHASE" 2>/dev/null; fi
}
# Said in every --resume prompt of a phased slice: the resumed session is still in its phase.
resume_note(){
  [ "$ARM" = phased ] && [ -n "$PHASE" ] && printf ' PHASED RUN: this session is phase %s; end it at that phase'"'"'s boundary exactly as its PHASED RUN block says.' "$PHASE"
  return 0
}
start_phase(){ [ "$ARM" = phased ] && timeout 30 "$MEM/mr-phase-ab" start --slice "$S" --phase "$PHASE" >/dev/null 2>&1; return 0; }
record_session(){   # the analysis reads each session's transcript, which outlives /tmp
  [ "$ARM" = off ] && return 0
  local sid; sid=$(grep -ao '"session_id":"[0-9a-fA-F-]*"' "$L" 2>/dev/null | tail -1 | cut -d'"' -f4)
  [ -n "$sid" ] && timeout 30 "$MEM/mr-phase-ab" session --slice "$S" --phase "${PHASE:-all}" --sid "$sid" >/dev/null 2>&1
  return 0
}
phase_next(){ [ "$ARM" = phased ] && timeout 30 "$MEM/mr-phase-ab" next --slice "$S" 2>/dev/null | head -1; return 0; }
A=1
# ONE-MODEL-LIMIT FALLBACK (operator rule 2026-11-14 — the only downgrade; mapping =
# `model_fallback` in mr-budget-config.json, read by mr-interrupted). Called after every session
# exits. When that session ended on a rejection of its own model's limit alone ("You've hit your
# Fable limit ... Switch to another model") it continues ONCE on the fallback model at the same
# effort and tier: the same session when the CLI can resume it, else a new one from the brief. It
# runs before the terminal-PR check because a refused session was cut off mid-step, whatever it
# had already opened. Not when a stop flag is up (operator stop, or a stop on every model), nor
# when the shared windows read HARD-STOP: then the run ends and mr-interrupted records the stop
# (it resumes the slice on the fallback while that stop's reset is ahead). The rejection itself
# says the shared windows still had room, so an unreadable budget does not block the fallback.
# A later attempt stays on the fallback; the final-attempt escalation still checks fable_ok.
FELL_BACK=0
model_fallback() {
  [ "$FELL_BACK" = 0 ] || return 0
  local out scope fb from sid pos
  out=$("$MEM/mr-interrupted" rejection "$S" 2>/dev/null)
  scope=$(printf '%s' "$out" | sed -n 's/^REJECTED scope=\([a-z]*\) fallback=\([a-z]*\)$/\1/p')
  fb=$(printf '%s' "$out" | sed -n 's/^REJECTED scope=\([a-z]*\) fallback=\([a-z]*\)$/\2/p')
  [ -n "$scope" ] && [ -n "$fb" ] && [ "$scope" != all ] || return 0
  case "$MODEL" in *"$scope"*) : ;; *) return 0 ;; esac
  if [ -f "/tmp/mr_stop_$S" ] || [ -f /tmp/mr_stop_all ]; then
    echo "FALLBACK-SKIPPED $scope limit: a stop flag is up TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"; return 0
  fi
  if [ "$(budget_state)" = "HARD-STOP" ]; then
    echo "FALLBACK-SKIPPED $scope limit: shared windows at HARD-STOP TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"; return 0
  fi
  record_session
  FELL_BACK=1; from="$MODEL"; MODEL="$fb"
  sid=$(grep -ao '"session_id":"[^"]*"' "$L" | tail -1 | cut -d'"' -f4)
  echo "ATTEMPT=$A MODEL=$MODEL EFFORT=$EFFORT FALLBACK-FROM=$from session=${sid:-none} TS=$(date -u +%Y-%m-%dT%H:%M:%SZ) EFFORT_ARM=$EFFORT_ARM" >>"$L"
  pos=$(stat -c %s "$L" 2>/dev/null || echo 0)
  if [ -n "$sid" ]; then
    P="The ${scope} usage limit refused this session (the CLI said to switch models). Under the operator's fallback rule it now continues on ${MODEL} at the same tier and effort; nothing about your task changed. Re-verify the worktree and branch state (git status, git log) — the step that was cut off may be half-done — then continue the brief from where you left off. Terminal state is unchanged: PR OPEN with local ci green; NEVER run gh pr merge (supervisor-only).$(resume_note)"
    ( cd "$RUNDIR" && PATH="$RUN_PATH" MR_PHASE="$PHASE" MR_PHASE_T0="$(date +%s)" MR_SLICE="$S" claude --model "$MODEL" --effort "$EFFORT" --dangerously-skip-permissions "${CLAUDE_HEADLESS[@]}" --resume "$sid" \
      -p "$P $MASTER_RULE" \
      --add-dir "$OTHERDIR" --output-format stream-json --verbose ) </dev/null >>"$L" 2>>"$E"
    RC=$?
    if [ "$RC" -ne 0 ] && ! tail -c +$((pos + 1)) "$L" | grep -a '"type":"assistant"' | grep -qv '"model":"<synthetic>"'; then
      echo "FALLBACK-RESUME-FAILED rc=$RC session=$sid — a new session from the brief on $MODEL TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
      sid=""
    fi
  fi
  if [ -z "$sid" ]; then
    ( cd "$RUNDIR" && PATH="$RUN_PATH" MR_PHASE="$PHASE" MR_PHASE_T0="$(date +%s)" MR_SLICE="$S" claude --model "$MODEL" --effort "$EFFORT" --dangerously-skip-permissions "${CLAUDE_HEADLESS[@]}" -p "$(new_prompt)" \
      --add-dir "$OTHERDIR" --output-format stream-json --verbose ) </dev/null >>"$L" 2>>"$E"
    RC=$?
  fi
}
# Credit-stop resume. The CLI resumes a session from its transcript, filed under the run directory's
# project slug. PRIOR is what the session had spent before this launch: mr-cost-sum subtracts it from
# the transcript's session total, so this launch's cost row carries only its own spend.
RSID="${5:-}"; RSID_WHY=""
case "$RSID" in *[!0-9a-fA-F-]*) RSID=""; RSID_WHY="the session id given is not a CLI session id" ;; esac
# A phased slice whose stopped session had already written the handoff for the next phase: that
# phase starts as a NEW session (the reset is the point), not inside the stopped one.
if [ -n "$RSID" ] && [ "$ARM" = phased ]; then
  _started=$(timeout 30 "$MEM/mr-phase-ab" started --slice "$S" 2>/dev/null | head -1)
  if [ -n "$_started" ] && [ "$_started" != "$PHASE" ]; then
    RSID_WHY="the stopped session ($_started) had already handed over to $PHASE"; RSID=""
  fi
fi
if [ -n "$RSID" ] && [ ! -s "$HOME/.claude/projects/$(printf '%s' "$RUNDIR" | sed 's/[^A-Za-z0-9]/-/g')/$RSID.jsonl" ]; then
  RSID_WHY="no transcript on disk for session $RSID"; RSID=""
fi
if [ -n "$RSID" ]; then
  PRIOR=$("$MEM/mr-cost-sum" --session "$RSID" 2>/dev/null); case "$PRIOR" in ''|-) PRIOR=0 ;; esac
  echo "ATTEMPT=$A MODEL=$MODEL EFFORT=$EFFORT REPO=$REPO RUNDIR=$RUNDIR PRREPO=$PRREPO RESUME=$RSID PRIOR=$PRIOR${PHASE:+ PHASE=$PHASE} ARM=$ARM TS=$(date -u +%Y-%m-%dT%H:%M:%SZ) EFFORT_ARM=$EFFORT_ARM" >>"$L"
  toolchain_line; TC_DONE=1
  P="Your session was stopped by a usage limit, not by a failure, and the limit has reset. Stop flags are cleared. Re-verify the worktree and branch state (git status, git log) — uncommitted changes are from the step that was cut off — then continue the brief from where you left off. Terminal state is unchanged: PR OPEN with local ci green; NEVER run gh pr merge (supervisor-only).$(resume_note)"
  ( cd "$RUNDIR" && PATH="$RUN_PATH" MR_PHASE="$PHASE" MR_PHASE_T0="$(date +%s)" MR_SLICE="$S" claude --model "$MODEL" --effort "$EFFORT" --dangerously-skip-permissions "${CLAUDE_HEADLESS[@]}" --resume "$RSID" \
    -p "$P $MASTER_RULE" \
    --add-dir "$OTHERDIR" --output-format stream-json --verbose ) </dev/null >>"$L" 2>"$E"
  RC=$?
  # A session the CLI could not resume ends at once with no assistant event in the log.
  if [ "$RC" -ne 0 ] && ! grep -aq '"type":"assistant"' "$L"; then
    echo "RESUME-FAILED rc=$RC session=$RSID — starting a new session from the brief TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
    RSID=""
  fi
fi
if [ -z "$RSID" ]; then
echo "ATTEMPT=$A MODEL=$MODEL EFFORT=$EFFORT REPO=$REPO RUNDIR=$RUNDIR PRREPO=$PRREPO${PHASE:+ PHASE=$PHASE} ARM=$ARM TS=$(date -u +%Y-%m-%dT%H:%M:%SZ) EFFORT_ARM=$EFFORT_ARM" >>"$L"
[ "${TC_DONE:-0}" = 1 ] || { toolchain_line; TC_DONE=1; }
[ -n "$RSID_WHY" ] && echo "RESUME-FALLBACK $RSID_WHY — this is a new session from the brief TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
start_phase
( cd "$RUNDIR" && PATH="$RUN_PATH" MR_PHASE="$PHASE" MR_PHASE_T0="$(date +%s)" MR_SLICE="$S" claude --model "$MODEL" --effort "$EFFORT" --dangerously-skip-permissions "${CLAUDE_HEADLESS[@]}" -p "$(new_prompt)" \
  --add-dir "$OTHERDIR" --output-format stream-json --verbose ) </dev/null >>"$L" 2>"$E"
RC=$?
fi
model_fallback
record_session
while :; do   # one pass per phase; a control or off slice makes exactly one pass
PREV_SIG=""
while [ "$A" -lt "$MAX_ATTEMPTS" ] \
      && [ ! -f "/tmp/mr_stop_$S" ] && [ ! -f /tmp/mr_stop_all ] \
      && ! terminal_pr_open; do
  # A phased session that wrote its phase's handoff stopped where it should: not a premature stop.
  if [ "$RC" -eq 0 ] && [ -n "$(phase_next)" ]; then break; fi
  if [ "$RC" -ne 0 ] && auth_failure; then break; fi   # auth: dead now; supervisor/toast handles
  CUR_SIG=$(tail -c 1024 "$E" 2>/dev/null | md5sum | cut -d' ' -f1)
  if [ "$RC" -eq 0 ]; then
    P="You stopped before a valid stopping point (no open PR for this slice, no stop-flag; if you parked you must have pushed the branch + documented the blocker — verify you did). Do not summarize and stop. Push the branch if unpushed, then continue the brief from where you left off. If you reach the point where the PR is OPEN with local ci green: STOP — that IS your terminal state; NEVER run gh pr merge (supervisor-only).$(resume_note)"
  elif [ "$RC" -ne 0 ] && [ -n "$PREV_SIG" ] && [ "$CUR_SIG" = "$PREV_SIG" ]; then
    break  # identical failure signature twice: deterministic bug — real failure, stop
  elif transient_failure; then
    sleep $((60 * A))
    P="Your previous session was interrupted by a transient API/network error mid-work. Re-verify the worktree and branch state (git status, git log) before assuming anything completed, then continue the brief from where you actually left off. Push any unpushed commits first.$(resume_note)"
  elif [ "$("$MEM/mr-ollama" triage "$S" 2>/dev/null | head -1 | grep -io "^transient" || echo real)" = "transient" ]; then
    sleep $((60 * A))
    P="Your previous session was interrupted by what appears to be a transient infrastructure error. Re-verify worktree/branch state before assuming anything completed, then continue the brief from where you actually left off.$(resume_note)"
  else
    break  # real failure — leave for the supervisor to triage
  fi
  PREV_SIG="$CUR_SIG"
  A=$((A+1))
  # escalate-on-final-attempt: opus -> fable@high (quality-first; budget-guarded)
  if [ "$A" -eq "$MAX_ATTEMPTS" ] && [ "$RC" -ne 0 ] && [ "$MODEL" = "opus" ] && [ "${MR_NO_ESCALATE:-0}" != "1" ]; then
    # escalate only on REAL failure — an rc=0 premature stop is finishing, not failing (retro 2026-07-24: two $12 fable confirm-exits)
    if [ "$(fable_budget_ok)" = "OK" ]; then
      MODEL=fable; EFFORT=high
      echo "ESCALATED final attempt to fable@high TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
      /usr/bin/python3 -c "import json;print(json.load(open('$MEM/mr-budget-config.json')).get('escalation_headroom_usd',60))" > "/tmp/mr_cap_topup_$S" 2>/dev/null || true   # cost-watch cap top-up (review F12: rescue attempt gets headroom, not crumbs)
    else
      echo "ESCALATION-SKIPPED fable 7d spend over guard TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
    fi
  fi
  SID=$(grep -o '"session_id":"[^"]*"' "$L" | tail -1 | cut -d'"' -f4)
  [ -n "$SID" ] || break
  { [ -f "/tmp/mr_stop_$S" ] || [ -f /tmp/mr_stop_all ]; } && break   # mechanical gate before EVERY spawn (cost-watch review cond i)
  echo "ATTEMPT=$A MODEL=$MODEL EFFORT=$EFFORT TS=$(date -u +%Y-%m-%dT%H:%M:%SZ) EFFORT_ARM=$EFFORT_ARM" >>"$L"
  ( cd "$RUNDIR" && PATH="$RUN_PATH" MR_PHASE="$PHASE" MR_PHASE_T0="$(date +%s)" MR_SLICE="$S" claude --model "$MODEL" --effort "$EFFORT" --dangerously-skip-permissions "${CLAUDE_HEADLESS[@]}" --resume "$SID" \
    -p "$P $MASTER_RULE" \
    --add-dir "$OTHERDIR" --output-format stream-json --verbose ) </dev/null >>"$L" 2>>"$E"
  RC=$?
  model_fallback
  record_session
done
# PHASE ADVANCE. The session ended rc=0 with a handoff naming a later phase: start that phase as a
# NEW session (the context reset is the point). Retry attempts are counted per phase, so a phase
# that needed resumes never starves the next one; at most two advances (plan -> build -> finish).
# The same mechanical gates as every other spawn: no stop flag, no open PR, the shared windows not
# at HARD-STOP.
if [ "$ARM" = phased ] && [ "$RC" -eq 0 ] && [ "$PHASES_RUN" -lt 2 ] \
   && [ ! -f "/tmp/mr_stop_$S" ] && [ ! -f /tmp/mr_stop_all ] && ! terminal_pr_open; then
  NEXT=$(phase_next)
  if [ -n "$NEXT" ]; then
    if [ "$(budget_state)" = "HARD-STOP" ]; then
      echo "PHASE-ADVANCE-SKIPPED $NEXT: shared windows at HARD-STOP TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
      PHASE_PENDING="$NEXT"
    else
      A_TOTAL=$((A_TOTAL + A)); A=1; PHASE="$NEXT"; PHASES_RUN=$((PHASES_RUN + 1))
      EFFORT="$LAUNCH_EFFORT"; [ "$FELL_BACK" = 1 ] || MODEL="$LAUNCH_MODEL"
      echo "ATTEMPT=$A PHASE=$PHASE MODEL=$MODEL EFFORT=$EFFORT TS=$(date -u +%Y-%m-%dT%H:%M:%SZ) EFFORT_ARM=$EFFORT_ARM" >>"$L"
      start_phase
      ( cd "$RUNDIR" && PATH="$RUN_PATH" MR_PHASE="$PHASE" MR_PHASE_T0="$(date +%s)" MR_SLICE="$S" claude --model "$MODEL" --effort "$EFFORT" --dangerously-skip-permissions "${CLAUDE_HEADLESS[@]}" -p "$(new_prompt)" \
        --add-dir "$OTHERDIR" --output-format stream-json --verbose ) </dev/null >>"$L" 2>>"$E"
      RC=$?
      model_fallback
      record_session
      continue
    fi
  fi
fi
break
done
A_TOTAL=$((A_TOTAL + A))

# ===== cost-cap wrap pass (plan v2: watcher retired; unpoliced-but-bounded; stop flag PERSISTS through wrap — cleanup happens only at next spawn, review cond iii) =====
RC=${RC:-1}
if grep -q "cost-cap" "/tmp/mr_stop_$S.reason" 2>/dev/null && [ "$RC" -ne 0 ] && ! terminal_pr_open; then
  touch "/tmp/mr_wrap_$S"   # F-E: watcher retires instead of killing the wrap
  WSID=$(grep -o '"session_id":"[^"]*"' "$L" | tail -1 | cut -d'"' -f4)
  ACT=$(head -c 120 "/tmp/mr_stop_$S.reason" 2>/dev/null | tr '\n' ' ')
  if [ -n "$WSID" ]; then
    echo "COST-CAP-WRAP start TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
    WRAPP="Cost-cap shutdown ($ACT). Do NOT start new work, new scope, or ANY new subagents (the stop flag is active and stays active). If .git/index.lock is stale in the worktree, remove it. Commit all WIP on the slice branch as wip($S): cost-cap park, push the branch, then write the handoff (mr-record handoff): state of work, exactly what remains, and the SIZING LESSON — why this slice exceeded its cap. Any local-model summary you include must be labeled UNVERIFIED advisory. Then stop. NEVER run gh pr merge."
    ( cd "$RUNDIR" && PATH="$RUN_PATH" MR_PHASE="$PHASE" MR_PHASE_T0="$(date +%s)" MR_SLICE="$S" timeout 900 claude --model "$MODEL" --effort low --dangerously-skip-permissions "${CLAUDE_HEADLESS[@]}" --resume "$WSID" -p "$WRAPP" \
      --add-dir "$OTHERDIR" --output-format stream-json --verbose ) </dev/null >>"$L" 2>>"$E" || true
    echo "COST-CAP-WRAP end rc=$? TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$L"
  fi
  if [ -f "$MEM/.costpark-$S" ]; then
    "$MEM/mr-ask-drew" "costpark2-$S" --repo mdrewt/claude-harness --question "Slice $S hit its cost cap a SECOND time ($ACT). Resize (cap_override in pass-vars), split, or abandon?" --root "Repeated cost-cap park = sizing failure (doctrine §5)" --recommend "Split the slice; review both handoffs for the seam" >/dev/null 2>&1 || true
  else
    "$MEM/mr-ask-drew" "costpark-$S" --repo mdrewt/claude-harness --question "FYI: slice $S was cost-cap parked ($ACT; wrap-pass WIP committed). It will NOT relaunch without cap_override in pass-vars." --root "Fire-time cost-cap notification (review F14)" --recommend "None needed now; the supervisor proposes next steps at reconcile" >/dev/null 2>&1 || true
  fi
  echo "$ACT parked=$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$MEM/.costpark-$S"
  rm -f "/tmp/mr_wrap_$S"
fi
# `.done` keeps its contract (ATTEMPTS = the retry attempts of the session that ended); a phased run
# adds its phase count, the attempts over all phases and, when it stopped between phases, the phase
# a relaunch (mr-spawn, same vars) starts.
if [ "$ARM" = phased ]; then
  echo "EXIT=$RC ATTEMPTS=$A PHASES=$((PHASES_RUN + 1)) ATTEMPTS_TOTAL=$A_TOTAL${PHASE_PENDING:+ PHASE-PENDING=$PHASE_PENDING}" >"$D"
else
  echo "EXIT=$RC ATTEMPTS=$A" >"$D"
fi
PHASE_NOTE="${PHASE:+ phase=$PHASE}${PHASE_PENDING:+ — stopped before phase $PHASE_PENDING (HARD-STOP): relaunch with mr-spawn to start it}"
if [ "$RC" -eq 0 ] || terminal_pr_open; then fire_event done "run finished rc=$RC attempts=$A model=$MODEL$PHASE_NOTE"
else fire_event crash "run ended rc=$RC attempts=$A model=$MODEL$PHASE_NOTE (real failure or stop-flag)"; fi
exit 0
