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
for (const f of ['lib.rs', 'a.rs', 'notes.md', 'run.log']) writeFileSync(join(repo, 'src', f), '');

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

test('a call grep gets a callers hint that keeps the bare-name grep', () => {
  const h = bash(`cd ${repo} && grep -rn "apply_pvp_rating(" src`, {
    cwd: plain,
  });
  assert.match(
    h,
    /codegraph_callers \{symbol: "apply_pvp_rating", limit: 50, projectPath: "[^"]*repo"\}/,
  );
  assert.match(h, /grep the bare name/);
});

test('definition and bare-name greps get no hint (callers only)', () => {
  for (const cmd of [
    'grep -n "fn purge_export_bundles" -A30 src/lib.rs',
    'grep -rn "pub const fn foo_x(" src',
    'grep -rnw "pressButton" src',
    'grep -rn "apply_pvp_rating" src',
  ])
    assert.equal(bash(cmd), '', cmd);
});

test('the searched path picks the index; an unseeded worktree gets none', () => {
  assert.match(bash(`grep -rn "wt_fn(" ${seeded}/src`), new RegExp(`projectPath: "${seeded}"`));
  assert.equal(bash(`grep -rn "wt_fn(" ${unseeded}/src/*.rs`), '');
  assert.equal(bash(`cd ${unseeded} && grep -rn "wt_fn(" src`), '');
  assert.equal(bash('cd "$WT" && grep -rn "wt_fn(" src'), '');
  assert.equal(bash('grep -rn "wt_fn(" $WT/src'), '');
  assert.equal(bash('grep -rn "wt_fn(" ~/repo/.claude/worktrees/s2/src'), '');
  assert.match(
    bash('cd ~/repo/.claude/worktrees/s1 && grep -rn "wt_fn(" src'),
    new RegExp(`projectPath: "${seeded}"`),
  );
  assert.equal(bash('grep -rn "wt_fn(" src/missing_dir'), '');
  assert.match(
    bash(`grep -rn "wt_fn(" ${seeded}/src/*.rs`),
    new RegExp(`projectPath: "${seeded}"`),
  );
  assert.equal(bash('grep -n "foo_bar(" src/lib.rs', { cwd: plain }), '');
});

test('a quiet-bash rewrite is decoded; camelCase calls and the Grep tool are lookups', () => {
  const b64 = Buffer.from('grep -n "quiet_one(" src/a.rs').toString('base64url');
  assert.match(
    bash(`node "/h/.claude/hooks/quiet/quiet-run.mjs" --profile=search --sid=x --b64=${b64}`),
    /"quiet_one"/,
  );
  assert.match(bash('grep -rn "pressButton(" src'), /"pressButton"/);
  assert.match(run('Grep', { pattern: 'ingestMonster\\(', path: 'src' }), /"ingestMonster"/);
  assert.equal(run('Grep', { pattern: 'foo_bar(', glob: '*.md' }), '');
  assert.equal(run('Grep', { pattern: 'foo_bar(', type: 'md' }), '');
});

test('greps a graph cannot answer get no hint', () => {
  for (const cmd of [
    'grep -rn "connection refused" src', // literal text
    'grep -rn "TODO(" src', // ALL_CAPS "call"
    'grep -rn "#\\[cfg(test)\\]" src', // attribute
    'grep -rn "#\\[spacetimedb::reducer(" src', // multi-segment attribute
    'grep -n "pub(crate) fn (writable|seed)" src/lib.rs',
    'grep -n "foo_bar(" src/notes.md', // not source
    'grep -n "foo_bar(" src/run.log', // log
    'cargo test 2>&1 | grep -n "foo_bar(" src/lib.rs', // grep is not the pipeline head
    'sed -n 1,40p src/lib.rs', // not a grep
    'grep -rn "vi.mock(\'./net/connection\')" src', // test-library call
    'grep -rn "expect(result).toEqual(" src', // assertion matcher
    'grep -rn "jest.fn(" src',
    'grep -rn "expect(r).not.toContain(" src', // matcher chain
  ])
    assert.equal(bash(cmd), '', cmd);
  for (const pattern of ['vi\\.importActual\\(', 'expect\\(r\\)\\.toContain\\(']) // escaped, as rg needs
    assert.equal(run('Grep', { pattern, path: 'src' }), '', pattern);
});

test('a name already looked up in a graph gets no hint (grep is the backup)', () => {
  run(
    'mcp__codegraph__codegraph_callers',
    { symbol: 'apply_pvp_rating', limit: 50 },
    { session: 'seen' },
  );
  assert.equal(bash('grep -rn "apply_pvp_rating(" src', { session: 'seen' }), '');
  bash('codegraph node fuse_core -p /x', { session: 'seen' });
  assert.equal(bash('grep -n "fuse_core(" src/a.rs', { session: 'seen' }), '');
  bash('mr-cg-index --cbm-query /wt trace_path --function-name cbm_fn', {
    session: 'seen',
  });
  assert.equal(bash('grep -rn "cbm_fn(" src', { session: 'seen' }), '');
});

test('at most two hints per agent; subagents count separately', () => {
  const s = 'cap';
  assert.notEqual(bash('grep -n "aa_one(" src/a.rs', { session: s }), '');
  assert.notEqual(bash('grep -n "bb_two(" src/a.rs', { session: s }), '');
  assert.equal(bash('grep -n "cc_three(" src/a.rs', { session: s }), '');
  assert.match(bash('grep -n "dd_four(" src/a.rs', { session: s, agent: 'a1' }), /dd_four/);
});

test('malformed input never fails the tool call', () => {
  assert.equal(run('', {}, { raw: 'not json' }), '');
});
