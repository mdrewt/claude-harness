// Black-box tests for hooks/graph-hint: feed PostToolUse events on stdin, read the hint.
// Runs the hook under /usr/bin/node when present: cron's node is v18.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { after, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const HOOK = join(dirname(fileURLToPath(import.meta.url)), '..', '..', 'hooks', 'graph-hint');
const NODE = existsSync('/usr/bin/node') ? '/usr/bin/node' : process.execPath;
const box = mkdtempSync(join(tmpdir(), 'graph-hint-test-'));
after(() => rmSync(box, { recursive: true, force: true }));
const dirs = (...ps) => {
  for (const p of ps) mkdirSync(p, { recursive: true });
};
const repo = join(box, 'repo');
const seeded = join(repo, '.claude', 'worktrees', 's1');
const unseeded = join(repo, '.claude', 'worktrees', 's2');
const plain = join(box, 'plain');
dirs(
  join(repo, '.codegraph'),
  join(repo, 'src'),
  join(seeded, '.codegraph'),
  join(seeded, 'src'),
  join(unseeded, 'src'),
  plain,
);
for (const r of [repo, seeded]) writeFileSync(join(r, '.codegraph', 'codegraph.db'), '');
writeFileSync(join(unseeded, '.git'), 'gitdir: x');
for (const f of ['lib.rs', 'a.rs']) writeFileSync(join(repo, 'src', f), '');

let n = 0;
const run = (tool_name, tool_input, { cwd = repo, session = `s${n++}`, agent, raw } = {}) => {
  const r = spawnSync(NODE, [HOOK], {
    input:
      raw ??
      JSON.stringify({
        session_id: session,
        agent_id: agent,
        tool_name,
        tool_input,
        cwd,
      }),
    env: { ...process.env, TMPDIR: box, HOME: box },
    encoding: 'utf8',
  });
  assert.equal(r.status, 0);
  if (!r.stdout) return '';
  const out = JSON.parse(r.stdout).hookSpecificOutput;
  assert.equal(out.hookEventName, 'PostToolUse');
  return out.additionalContext;
};
const bash = (command, opts) => run('Bash', { command }, opts);

test('a definition grep gets a codegraph_node hint for that symbol', () => {
  const h = bash('grep -n "fn purge_export_bundles" -A30 src/lib.rs');
  assert.match(
    h,
    /codegraph_node \{symbol: "purge_export_bundles", includeCode: true, projectPath: "[^"]*repo"\}/,
  );
  assert.match(bash('grep -rn "pub const fn foo_x" src'), /"foo_x"/);
  assert.match(bash('rg -n "fn no_path_given"'), /"no_path_given"/);
});

test('a call grep gets a callers hint that keeps the bare-name grep', () => {
  const h = bash(`cd ${repo} && grep -rn "apply_pvp_rating(" src`, {
    cwd: plain,
  });
  assert.match(h, /codegraph_callers \{symbol: "apply_pvp_rating"/);
  assert.match(h, /grep the bare name/);
});

test('the searched path picks the index; an unseeded worktree gets none', () => {
  assert.match(bash(`grep -rn "fn wt_fn" ${seeded}/src`), new RegExp(`projectPath: "${seeded}"`));
  assert.equal(bash(`grep -rn "fn wt_fn" ${unseeded}/src/*.rs`), '');
  assert.equal(bash(`cd ${unseeded} && grep -rn "fn wt_fn" src`), '');
  assert.equal(bash('cd "$WT" && grep -rn "fn wt_fn" src'), '');
  assert.equal(bash('grep -rn "fn wt_fn" $WT/src'), '');
  assert.equal(bash('grep -rn "fn wt_fn" ~/repo/.claude/worktrees/s2/src'), '');
  assert.match(
    bash('cd ~/repo/.claude/worktrees/s1 && grep -rn "fn wt_fn" src'),
    new RegExp(`projectPath: "${seeded}"`),
  );
  assert.equal(bash('grep -rn "fn wt_fn" src/missing_dir'), '');
  assert.match(
    bash(`grep -rn "fn wt_fn" ${seeded}/src/*.rs`),
    new RegExp(`projectPath: "${seeded}"`),
  );
  assert.equal(bash('grep -n "fn foo_bar" src/lib.rs', { cwd: plain }), '');
});

test('a quiet-bash rewrite is decoded; camelCase names and the Grep tool are lookups', () => {
  const b64 = Buffer.from('grep -n "fn quiet_one" src/a.rs').toString('base64url');
  assert.match(
    bash(`node "/h/.claude/hooks/quiet/quiet-run.mjs" --profile=search --sid=x --b64=${b64}`),
    /"quiet_one"/,
  );
  assert.match(bash('grep -rnw "pressButton" src'), /"pressButton"/);
  assert.match(run('Grep', { pattern: 'pub enum StanceRow', path: 'src' }), /"StanceRow"/);
  assert.equal(run('Grep', { pattern: 'fn foo', glob: '*.md' }), '');
  assert.equal(run('Grep', { pattern: 'type Foo', type: 'md' }), '');
});

test('greps a graph cannot answer get no hint', () => {
  for (const cmd of [
    'grep -rn "connection refused" src', // literal text
    'grep -rn "unknown type name" src', // a DEF keyword inside literal text
    'grep -n "MR_DEV_MODULE_WASM" src/e2e.ts', // ALL_CAPS env var
    'grep -n "const MAX_ENCOUNTERS" src/a.rs', // ALL_CAPS const
    'grep -rn "TODO(" src', // ALL_CAPS "call"
    'grep -rn "#\\[cfg(test)\\]" src', // attribute
    'grep -rn "#\\[spacetimedb::reducer(" src', // multi-segment attribute
    'grep -n "pub(crate) fn (writable|seed)" src/lib.rs',
    'grep -rn "error\\|foo_bar" src', // not every alternative is a name
    'grep -n "fn foo" docs/ARCHITECTURE.md', // not source
    'grep -n "fn foo" /tmp/mr_pass_x.log', // log
    'cargo test 2>&1 | grep -n "fn foo" src/lib.rs', // grep is not the pipeline head
    'sed -n 1,40p src/lib.rs', // not a grep
  ])
    assert.equal(bash(cmd), '', cmd);
});

test('a name already looked up in a graph gets no hint (grep is the backup)', () => {
  run(
    'mcp__codegraph__codegraph_callers',
    { symbol: 'apply_pvp_rating', limit: 50 },
    { session: 'seen' },
  );
  assert.equal(bash('grep -rn "apply_pvp_rating" src', { session: 'seen' }), '');
  bash('codegraph node fuse_core -p /x', { session: 'seen' });
  assert.equal(bash('grep -n "fn fuse_core" src/a.rs', { session: 'seen' }), '');
  bash('mr-cg-index --cbm-query /wt trace_path --function-name cbm_fn', {
    session: 'seen',
  });
  assert.equal(bash('grep -rn "cbm_fn(" src', { session: 'seen' }), '');
});

test('at most two hints per agent; subagents count separately', () => {
  const s = 'cap';
  assert.notEqual(bash('grep -n "fn aa_one" src/a.rs', { session: s }), '');
  assert.notEqual(bash('grep -n "fn bb_two" src/a.rs', { session: s }), '');
  assert.equal(bash('grep -n "fn cc_three" src/a.rs', { session: s }), '');
  assert.match(bash('grep -n "fn dd_four" src/a.rs', { session: s, agent: 'a1' }), /dd_four/);
});

test('malformed input never fails the tool call', () => {
  assert.equal(run('', {}, { raw: 'not json' }), '');
});
