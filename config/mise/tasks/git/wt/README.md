# git:wt tasks

Mise tasks for answering "can I delete this worktree?" and "what's in it?".

`wt cleanup` only finds branches merged with a merge commit or a
fast-forward. Squash-merged and cherry-picked branches look unmerged to it,
and it silently deletes ignored files such as `.gitignore.d/`. These tasks
detect squash merges and cherry-picks, keep worktrees that hold local files,
and call `wt remove` to delete the rest.

## Tasks

### `git:wt:status`

Lists every worktree with its merge status against the default branch
(`MERGED`, `SQUASHED`, `PICKED`, `PARTIAL`, `UNMERGED`, `EMPTY`, ...) and
flags for anything removal would lose: uncommitted or untracked files,
stashes, unpushed commits, files in `.gitignore.d/`.

Why: `git branch --merged` and `wt cleanup` can't see squash merges or
cherry-picks, so finished worktrees pile up. Run `-h` for every status and
flag.

### `git:wt:changes [branch|path]`

Shows what a worktree holds: commits since it forked (marked `+` if only on
the branch, `=` if already on base), uncommitted changes, stashes and
`.gitignore.d/` artifacts. Summary by default, full patches with `--diff`.

Why: A `dirty` or `stash:1` flag tells you something is there but not what.
Run this to see what you did in a worktree before you delete or resume it.

### `git:wt:prune`

Removes worktrees that `git:wt:status` reports as fully landed and clean,
then deletes their local branches. Lists the candidates and asks once;
`--dry-run` previews, `--yes` skips the prompt.

Why: It cleans up squash-merged and cherry-picked worktrees too, and skips
any worktree with local state. Removal goes through `wt remove`, so
`pre_remove` and `post_remove` hooks still run.

## Files

- `_lib.sh`: shared helpers (base branch, merge classification, flags).
  Sourced by the tasks; not executable, so mise doesn't list it.
- Keep the files together. Each task finds `_lib.sh` and `status` in its own
  directory, so moving the folder is fine, but symlinking one file is not.

Requires `git`, plus [`wt`](https://github.com/timvw/wt) for `git:wt:prune`.

## Related

`git worktree-fix` (`~/.local/bin/git-worktree-fix`) repairs worktrees after
the repository has moved on disk. It stays a git subcommand rather than a
task so it works when the repo is broken, without mise. It only looks under
`wt.basedir` (default `./.wt`); for worktrees elsewhere, run
`git worktree repair` in the main checkout.
