// git-env: a hook's repository variables never steer the git a harness script runs elsewhere.
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { cp, mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const HARNESS = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const SYNC = path.join(HARNESS, 'scripts', 'sync-agents.mjs');

// git's own list of repository-local variables, read once with the inherited env (a listing only).
const LOCAL_VARS = execFileSync('git', ['rev-parse', '--local-env-vars'], { encoding: 'utf8' })
  .split('\n')
  .filter(Boolean);
const cleanEnv = Object.fromEntries(
  Object.entries(process.env).filter(([k]) => !LOCAL_VARS.includes(k)),
);
const cg = (dir, ...a) =>
  execFileSync('git', ['-C', dir, ...a], { env: cleanEnv, encoding: 'utf8' }).trim();
const ID = ['-c', 'user.email=t@t', '-c', 'user.name=t'];

// A repo with one commit on main and a linked worktree on branch wt; env = that worktree's hook vars.
async function decoy() {
  const root = await mkdtemp(path.join(tmpdir(), 'git-env-decoy-'));
  const repo = path.join(root, 'repo');
  mkdirSync(repo);
  cg(repo, 'init', '-q', '-b', 'main');
  writeFileSync(path.join(repo, 'f.txt'), 'f\n');
  cg(repo, 'add', '-A');
  cg(repo, ...ID, 'commit', '-qm', 'decoy root');
  cg(repo, 'worktree', 'add', '-q', '-b', 'wt', path.join(root, 'wt'));
  const gitdir = cg(path.join(root, 'wt'), 'rev-parse', '--absolute-git-dir');
  const snapshot = () => ({
    bare: cg(repo, 'config', '--get', 'core.bare'),
    wtCount: cg(repo, 'rev-list', '--count', 'wt'),
    mainHead: cg(repo, 'rev-parse', 'main'),
  });
  return {
    root,
    repo,
    snapshot,
    env: { ...cleanEnv, GIT_DIR: gitdir, GIT_INDEX_FILE: path.join(gitdir, 'index') },
  };
}

test('gitFreeEnv drops exactly the names git lists as repository-local', async () => {
  const { gitFreeEnv, LOCAL_ENV_VARS } = await import('../git-env.mjs');
  assert.ok(LOCAL_VARS.includes('GIT_DIR') && LOCAL_VARS.includes('GIT_INDEX_FILE'));
  // The hardcoded list is git's list exactly: no missing name and no extra one.
  assert.deepEqual([...LOCAL_ENV_VARS].sort(), [...LOCAL_VARS].sort());
  const kept = {
    PATH: '/usr/bin:/bin',
    GIT_ASKPASS: '/bin/askpass',
    GIT_EDITOR: 'vi',
    GIT_AUTHOR_NAME: 'Ann',
  };
  const input = { ...kept };
  for (const name of LOCAL_VARS) input[name] = `/leak/${name}`;
  const before = { ...input };
  const out = gitFreeEnv(input);
  assert.deepEqual(out, kept);
  assert.notEqual(out, input);
  assert.deepEqual(input, before, 'the input is not mutated');
});

test('gitFreeEnv with no argument reads process.env', async () => {
  const { gitFreeEnv } = await import('../git-env.mjs');
  const saved = process.env.GIT_WORK_TREE;
  process.env.GIT_WORK_TREE = '/leak/work-tree';
  try {
    const out = gitFreeEnv();
    assert.equal('GIT_WORK_TREE' in out, false);
    assert.equal(out.PATH, process.env.PATH);
    assert.equal(process.env.GIT_WORK_TREE, '/leak/work-tree');
  } finally {
    if (saved === undefined) delete process.env.GIT_WORK_TREE;
    else process.env.GIT_WORK_TREE = saved;
  }
});

test('new-project under a linked worktree hook env commits to its own repo, not the hook repo', async () => {
  const d = await decoy();
  let dir;
  try {
    const before = d.snapshot();
    assert.equal(before.bare, 'false');
    assert.equal(before.wtCount, '1');
    dir = await mkdtemp(path.join(tmpdir(), 'harness-'));
    await cp(path.join(HARNESS, 'templates'), path.join(dir, 'templates'), { recursive: true });
    await cp(path.join(HARNESS, 'scripts'), path.join(dir, 'scripts'), { recursive: true });
    const r = spawnSync('node', ['scripts/new-project.mjs', 'demo-env', 'node-ts-app'], {
      cwd: dir,
      env: d.env,
      encoding: 'utf8',
    });
    assert.equal(r.status, 0, r.stdout + r.stderr);
    assert.deepEqual(d.snapshot(), before, 'the hook repo is untouched');
    const proj = path.join(dir, 'projects', 'demo-env');
    assert.ok(existsSync(path.join(proj, '.git')), 'the new project has its own .git');
    assert.match(cg(proj, 'log', '--oneline'), /scaffold from template/);
  } finally {
    if (dir) await rm(dir, { recursive: true, force: true });
    await rm(d.root, { recursive: true, force: true });
  }
});

test('sync-agents CLI under a linked worktree hook env still reads the project by origin/master', async () => {
  const d = await decoy();
  let root;
  try {
    const before = d.snapshot();
    root = await mkdtemp(path.join(tmpdir(), 'sync-agents-'));
    const projects = path.join(root, 'p');
    // The CLI uses the real SYNCED map ({ 'monster-realm': ['tester'] }) and the real harness agent.
    const proj = path.join(projects, 'monster-realm');
    const agents = path.join(proj, '.claude', 'agents');
    mkdirSync(agents, { recursive: true });
    writeFileSync(path.join(agents, 'tester.md'), 'stale\n');
    cg(proj, 'init', '-q', '-b', 'master');
    cg(proj, 'add', '-A');
    cg(proj, ...ID, 'commit', '-qm', 'old');
    cg(proj, 'update-ref', 'refs/remotes/origin/master', 'HEAD');
    const want = readFileSync(path.join(HARNESS, '.claude', 'agents', 'tester.md'), 'utf8');
    writeFileSync(path.join(agents, 'tester.md'), want); // fixed in the working tree only
    const r = spawnSync('node', [SYNC, '--projects-dir', projects], {
      env: d.env,
      encoding: 'utf8',
    });
    assert.equal(r.status, 1, r.stdout + r.stderr);
    assert.match(r.stdout, /DRIFT monster-realm\/tester: origin\/master differs/);
    assert.deepEqual(d.snapshot(), before, 'the hook repo is untouched');
  } finally {
    if (root) await rm(root, { recursive: true, force: true });
    await rm(d.root, { recursive: true, force: true });
  }
});
