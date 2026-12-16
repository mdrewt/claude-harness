// The environment for a git command that works on a repository of its own choosing.
//
// A git hook runs with variables that name the repository being committed to. From a linked
// worktree, GIT_DIR and GIT_INDEX_FILE are absolute paths into the main repository's `.git`, so a
// child `git init`, `git add` or `git commit` run in another folder (a scaffolded project, a
// project checkout) acts on that repository instead: it marks it bare and commits onto the
// worktree's branch. Every script under `scripts/` that runs git somewhere other than the repository
// it was started in passes `gitFreeEnv()` as the child's environment; the pre-commit hook also runs
// the tests with the same set unset (lefthook.yml), which covers git calls outside `scripts/`.

/**
 * The names `git rev-parse --local-env-vars` prints (git 2.43): the variables that select a
 * repository, its index, its objects or its configuration. Git clears the same set before it runs
 * a command inside a submodule.
 */
export const LOCAL_ENV_VARS = [
  'GIT_ALTERNATE_OBJECT_DIRECTORIES',
  'GIT_CONFIG',
  'GIT_CONFIG_PARAMETERS',
  'GIT_CONFIG_COUNT',
  'GIT_OBJECT_DIRECTORY',
  'GIT_DIR',
  'GIT_WORK_TREE',
  'GIT_IMPLICIT_WORK_TREE',
  'GIT_GRAFT_FILE',
  'GIT_INDEX_FILE',
  'GIT_NO_REPLACE_OBJECTS',
  'GIT_REPLACE_REF_BASE',
  'GIT_PREFIX',
  'GIT_SHALLOW_FILE',
  'GIT_COMMON_DIR',
];

/** A copy of `env` without git's repository-local variables; `env` itself is left unchanged. */
export function gitFreeEnv(env = process.env) {
  const out = { ...env };
  for (const name of LOCAL_ENV_VARS) delete out[name];
  return out;
}
