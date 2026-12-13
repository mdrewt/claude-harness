#!/usr/bin/env node
import { execFileSync } from 'node:child_process';
// Wire the harness's shared skills + global agents + hooks into ~/.claude so they are
// discoverable in EVERY Claude Code session (any project or git worktree), while the
// harness repo stays the single source of truth — the links point back into it.
//
// Run: just setup-claude             create or repair the links (default)
//      just setup-claude --check     verify only; exit 1 on any drift (CI-style)
//      just setup-claude --dry-run   show what would change, touch nothing
//
// Safe + idempotent: it only manages symlinks it owns, never overwrites a real file
// or directory at a destination, and prunes only its own dangling links.
import {
  existsSync,
  lstatSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  readlinkSync,
  rmSync,
  symlinkSync,
} from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

// scripts/.. = the harness repo root, resolved wherever this is cloned.
const HARNESS = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CLAUDE = join(homedir(), '.claude');

// Project-agnostic "consultant" agents that belong at the user level so any project
// or worktree session can reach them. The project-scoped agents (planner, reviewer,
// tester, …) are committed into each project's own .claude/agents and are
// deliberately NOT promoted here.
const GLOBAL_AGENTS = ['expert', 'review-lens'];

// Bespoke user-level hooks we own (referenced from ~/.claude/settings.json). The cbm-* hook
// files are vendor-owned and stay on disk untouched; registering them in settings.json is
// retired (the VENDOR-DRIFT checks below flag it).
const GLOBAL_HOOKS = ['usage-logger', 'graph-hint'];

// Resources the anchored skill/agent text reads through ~/.claude/harness/. Checked
// for existence so a moved repo or renamed standard surfaces instead of silently
// turning into "file not found" inside a skill.
const RESOURCES = [
  'harness/standards/security.md',
  'harness/standards/principles.md',
  'harness/standards/testing-tdd.md',
  'harness/standards/git.md',
  'harness/standards/spec-driven.md',
  'harness/standards/decisions.md',
  'harness/docs/research/INDEX.md',
  'harness/docs/context-hygiene.md',
  'harness/docs/routing.md',
];

const args = process.argv.slice(2);
const unknown = args.filter((a) => !['--check', '--dry-run', '--allow-worktree'].includes(a));
if (unknown.length) {
  console.error(`[setup-claude] unknown argument(s): ${unknown.join(' ')}`); // a typo must not run apply mode
  process.exit(2);
}
const CHECK = args.includes('--check');
const DRY = args.includes('--dry-run');
const tilde = (p) => p.replace(homedir(), '~');

// A worktree copy must never become the global anchor: ~/.claude/{harness,skills,agents,hooks}
// would follow an unmerged branch into every session and break when the worktree is removed
// (happened 2026-12-11). --check and --dry-run stay allowed; --allow-worktree overrides.
if (
  !CHECK &&
  !DRY &&
  !args.includes('--allow-worktree') &&
  /[\\/]\.claude[\\/]worktrees[\\/]/.test(HARNESS)
) {
  console.error(
    `[setup-claude] refused: ${tilde(HARNESS)} is a worktree. Run it from the main checkout (or pass --allow-worktree).`,
  );
  process.exit(2);
}
if (CHECK && /[\\/]\.claude[\\/]worktrees[\\/]/.test(HARNESS)) {
  console.log(
    `[setup-claude] note: checking from a worktree — links are compared with ${tilde(HARNESS)}, so link DRIFT against the main checkout is expected; run --check from the main checkout for the real state.`,
  );
}

// Desired link set: anchor + every harness skill + the global agents + owned hooks.
const links = [{ label: 'anchor', src: HARNESS, dst: join(CLAUDE, 'harness') }];

const skillsDir = join(HARNESS, '.claude', 'skills');
for (const name of existsSync(skillsDir) ? readdirSync(skillsDir) : []) {
  const src = join(skillsDir, name);
  if (existsSync(join(src, 'SKILL.md'))) {
    links.push({ label: 'skill', src, dst: join(CLAUDE, 'skills', name) });
  }
}
for (const name of GLOBAL_AGENTS) {
  const src = join(HARNESS, '.claude', 'agents', `${name}.md`);
  links.push({ label: 'agent', src, dst: join(CLAUDE, 'agents', `${name}.md`) });
}
for (const name of GLOBAL_HOOKS) {
  links.push({
    label: 'hook',
    src: join(HARNESS, 'hooks', name),
    dst: join(CLAUDE, 'hooks', name),
  });
}

// The Bash noise filter (docs/DECISIONS.md "Noisy Bash output") is linked as a DIRECTORY: quiet-bash.mjs imports
// quiet-lib.mjs and quiet-profiles.mjs as siblings, so the whole folder has to
// travel together. It is wired at the user level as well as per project because the
// supervisor loop `cd`s into projects/monster-realm before launching, and a
// harness-only wiring would miss every build-loop run — which is where the tokens
// actually go.
links.push({
  label: 'hook-dir',
  src: join(HARNESS, '.claude', 'hooks', 'quiet'),
  dst: join(CLAUDE, 'hooks', 'quiet'),
});

const isLink = (p) => {
  try {
    return lstatSync(p).isSymbolicLink();
  } catch {
    return false;
  }
};
const linkTarget = (p) => {
  try {
    return readlinkSync(p);
  } catch {
    return '';
  }
};

// The main checkout this copy belongs to (itself, unless run from a .claude/worktrees/<name> copy).
const ROOT = HARNESS.replace(/[\\/]\.claude[\\/]worktrees[\\/][^\\/]+$/, '');
const intoHarness = (p) => {
  const t = resolve(dirname(p), linkTarget(p));
  return t === ROOT || t.startsWith(ROOT + sep);
};

// Current on-disk state of a desired link.
const classify = (link) => {
  if (!existsSync(link.src)) return 'no-source';
  if (isLink(link.dst)) {
    if (linkTarget(link.dst) === link.src) return 'ok';
    // ours to replace: it points into this harness or nowhere; a live link elsewhere is someone else's
    return intoHarness(link.dst) || !existsSync(link.dst) ? 'drift' : 'conflict';
  }
  if (existsSync(link.dst)) return 'conflict'; // a real file/dir — never clobber
  return 'missing';
};

const counts = { ok: 0, created: 0, fixed: 0, pruned: 0, conflict: 0, 'no-source': 0 };
let failures = 0;

for (const link of links) {
  const state = classify(link);
  const where = tilde(link.dst);
  if (state === 'ok') {
    counts.ok++;
  } else if (state === 'no-source') {
    counts['no-source']++;
    failures++;
    console.log(`  MISSING-SRC  ${link.label}  ${where}  (source not found: ${tilde(link.src)})`);
  } else if (state === 'conflict') {
    counts.conflict++;
    failures++;
    console.log(
      `  CONFLICT     ${link.label}  ${where}  — real file/dir or another owner's link here; left untouched`,
    );
  } else if (CHECK) {
    failures++;
    console.log(`  ${state === 'drift' ? 'DRIFT  ' : 'MISSING'}      ${link.label}  ${where}`);
  } else if (DRY) {
    console.log(
      `  would ${state === 'drift' ? 'fix' : 'add'}  ${link.label}  ${where} -> ${tilde(link.src)}`,
    );
  } else {
    mkdirSync(dirname(link.dst), { recursive: true });
    if (state === 'drift') rmSync(link.dst, { force: true });
    symlinkSync(link.src, link.dst);
    counts[state === 'drift' ? 'fixed' : 'created']++;
    console.log(
      `  ${state === 'drift' ? 'fixed  ' : 'created'}  ${link.label}  ${where} -> ${tilde(link.src)}`,
    );
  }
}

// Prune our own orphans: dangling symlinks under ~/.claude/{skills,agents,hooks} that
// point into the harness (e.g. left by a removed harness skill). Never touches real
// files (cbm-* hooks, codebase-memory) or links pointing elsewhere.
for (const sub of ['skills', 'agents', 'hooks']) {
  const dir = join(CLAUDE, sub);
  for (const name of existsSync(dir) ? readdirSync(dir) : []) {
    const p = join(dir, name);
    if (!isLink(p) || existsSync(p)) continue; // keep valid links and real entries
    if (!intoHarness(p)) continue; // not ours
    if (CHECK) {
      failures++;
      console.log(`  ORPHAN       ${tilde(p)}  (dangling -> ${tilde(linkTarget(p))})`);
    } else if (DRY) {
      console.log(`  would prune  ${tilde(p)}  (dangling)`);
    } else {
      rmSync(p, { force: true });
      counts.pruned++;
      console.log(`  pruned       ${tilde(p)}  (dangling)`);
    }
  }
}

// Resource reachability: the anchored skill/agent references resolve only if these exist.
let missingRes = 0;
for (const rel of RESOURCES) {
  if (!existsSync(join(CLAUDE, rel))) {
    missingRes++;
    failures++;
    console.log(`  MISSING-RES  ~/.claude/${rel}  (referenced by a skill/agent)`);
  }
}

// Vendor-doctrine drift (docs/DECISIONS.md "Code intelligence"): a codebase-memory-mcp install/update re-registers
// its "ALWAYS FIRST" SessionStart banner and restores its stale skill — both were
// deliberately retired in favor of the code-intel skill. Catch the resurrection.
try {
  const settings = readFileSync(join(CLAUDE, 'settings.json'), 'utf8');
  if (settings.includes('cbm-session-reminder')) {
    failures++;
    console.log(
      '  VENDOR-DRIFT ~/.claude/settings.json registers cbm-session-reminder — retired per docs/DECISIONS.md "Code intelligence"; remove the SessionStart entries (a cbm install/update re-adds them)',
    );
  }
  for (const hook of ['cbm-subagent-reminder', 'cbm-code-discovery-gate']) {
    if (settings.includes(hook)) {
      failures++;
      console.log(
        `  VENDOR-DRIFT ~/.claude/settings.json registers ${hook} — a cbm install/update re-adds its SubagentStart/PreToolUse hooks; remove the entries and keep cbm's install_hooks=false (docs/DECISIONS.md "Code intelligence")`,
      );
    }
  }
  // A linked hook does nothing unless settings.json runs it (a settings rewrite can drop it).
  for (const hook of [...GLOBAL_HOOKS, 'quiet/']) {
    if (!settings.includes(`.claude/hooks/${hook}`)) {
      failures++;
      console.log(
        `  UNREGISTERED ~/.claude/settings.json never runs ~/.claude/hooks/${hook}; re-add its entry`,
      );
    }
  }
  if (settings.includes('mcp__codegraph__*')) {
    failures++;
    console.log(
      '  VENDOR-DRIFT ~/.claude/settings.json has the mcp__codegraph__* wildcard back — a codegraph install/upgrade restored it; re-enumerate codegraph_explore (docs/DECISIONS.md "Code intelligence")',
    );
  }
} catch {
  failures++;
  console.log('  MISSING ~/.claude/settings.json is unreadable, so no owned hook is registered');
}
try {
  const vendorSkill = join(CLAUDE, 'skills', 'codebase-memory', 'SKILL.md');
  if (
    existsSync(vendorSkill) &&
    !readFileSync(vendorSkill, 'utf8').includes('superseded by the code-intel skill')
  ) {
    failures++;
    console.log(
      '  VENDOR-DRIFT ~/.claude/skills/codebase-memory/SKILL.md exists without its supersession marker — a cbm install/update restored stale vendor content; delete it or re-stub (see docs/DECISIONS.md "Code intelligence")',
    );
  }
  // cbm 0.13's install also writes three subagents whose routing bypasses the code-intel skill
  // (cbm alone, master snapshot): an agent type is offered to every session that sees it.
  for (const name of ['codebase-memory', 'codebase-memory-scout', 'codebase-memory-auditor']) {
    if (existsSync(join(CLAUDE, 'agents', `${name}.md`))) {
      failures++;
      console.log(
        `  VENDOR-DRIFT ~/.claude/agents/${name}.md — a cbm install/update added its own subagent (cbm-only routing); delete it (docs/DECISIONS.md "Code intelligence")`,
      );
    }
  }
} catch {}
// cbm's own config (in its _config.db, read through its CLI): an update can reset it. The harness
// needs no vendor hooks, no auto-indexing of whatever directory a session opens, and worktrees
// refused unless indexed on purpose. That config is the SHARED store's; a slice worktree's index
// lives in its own cache and daemon domain (mr-cg-index), which this check does not read.
try {
  const out = execFileSync('codebase-memory-mcp', ['config', 'list'], {
    encoding: 'utf8',
    timeout: 20000,
    stdio: ['ignore', 'pipe', 'ignore'],
  });
  const want = { install_hooks: 'false', ignore_worktrees: 'true', auto_index: 'false' };
  for (const [key, val] of Object.entries(want)) {
    const m = out.match(new RegExp(`^\\s*${key}\\s*=\\s*(\\S+)`, 'm'));
    if (!m || m[1] !== val) {
      failures++;
      console.log(
        `  VENDOR-DRIFT codebase-memory-mcp config ${key}=${m ? m[1] : '?'} (want ${val}) — run: codebase-memory-mcp config set ${key} ${val}`,
      );
    }
  }
} catch {} // binary absent: nothing to check
try {
  const userClaudeMd = readFileSync(join(CLAUDE, 'CLAUDE.md'), 'utf8');
  const noteAt = userClaudeMd.indexOf('Code intelligence routing');
  const fenceAt = userClaudeMd.indexOf('CODEGRAPH_START');
  if (noteAt === -1 || (fenceAt !== -1 && noteAt > fenceAt)) {
    failures++;
    console.log(
      '  VENDOR-DRIFT ~/.claude/CLAUDE.md routing note missing or below the CODEGRAPH fence — a codegraph install/upgrade likely rewrote the file; restore the note above the fence (docs/DECISIONS.md "Code intelligence")',
    );
  }
} catch {}

const mode = CHECK ? 'check' : DRY ? 'dry-run' : 'apply';
console.log(
  `\n[setup-claude] ${mode}: ${links.length} links — ok ${counts.ok}, created ${counts.created}, fixed ${counts.fixed}, pruned ${counts.pruned}, conflict ${counts.conflict}, missing-src ${counts['no-source']} | resources ${RESOURCES.length - missingRes}/${RESOURCES.length}`,
);

if (CHECK && failures > 0) {
  console.log('  -> run `just setup-claude` to repair (resource gaps need a harness fix).');
  process.exit(1);
}
if (!CHECK && !DRY && (counts.conflict > 0 || counts['no-source'] > 0)) process.exit(1);
