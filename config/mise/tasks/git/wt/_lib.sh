# shellcheck shell=bash
#
# Shared helpers for the git:wt:* mise tasks. Sourced, never executed: it has no
# exec bit, so mise does not list it as a task. Keep it next to the tasks.

info() { echo -e "\033[0;32m[INFO]\033[0m  $1" >&2; }
warn() { echo -e "\033[1;33m[WARN]\033[0m  $1" >&2; }
error() { echo -e "\033[0;31m[ERROR]\033[0m $1" >&2; }
die() {
  error "$*"
  exit 1
}

wt_prereq() {
  command -v git >/dev/null 2>&1 || die "Required tool not found: git"
  git rev-parse --git-dir >/dev/null 2>&1 || die "Not inside a git repository."
}

# -----------------------------------------------------------------------------
# Fetch from the remote that owns the base ref (or origin). A failed fetch is
# a warning, not an error: local refs are still useful, just possibly stale.
#
# @param base  base ref given by the user, may be empty
# -----------------------------------------------------------------------------
wt_fetch() {
  local base="$1" remote="origin"
  if [[ -n "$base" && "$base" == */* ]]; then
    local candidate="${base%%/*}"
    grep -qxF "$candidate" < <(git remote) && remote="$candidate"
  fi
  grep -qxF "$remote" < <(git remote) || return 0
  info "Fetching $remote..."
  git fetch --prune --quiet "$remote" ||
    warn "git fetch $remote failed; using local refs, which may be stale."
}

# -----------------------------------------------------------------------------
# @param base  base ref given by the user, may be empty
# @return      base ref (stdout): the given one, else origin/HEAD, origin/main,
#              origin/master, main, master
# -----------------------------------------------------------------------------
wt_resolve_base() {
  local base="$1"
  if [[ -n "$base" ]]; then
    git rev-parse --verify --quiet "$base^{commit}" >/dev/null ||
      die "Base ref not found: $base"
    echo "$base"
    return
  fi
  local ref
  if ref=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null); then
    echo "$ref"
    return
  fi
  for ref in origin/main origin/master main master; do
    if git rev-parse --verify --quiet "$ref^{commit}" >/dev/null; then
      echo "$ref"
      return
    fi
  done
  die "Could not determine base branch; pass one with --base."
}

# -----------------------------------------------------------------------------
# List worktrees, skipping bare entries.
#
# @return  one tab-separated line per worktree (stdout):
#          path, head, branch ('-' if detached), locked, prunable (true/false)
# -----------------------------------------------------------------------------
wt_list() {
  local path="" head="" branch="" locked=false prunable=false bare=false line
  _wt_list_flush() {
    if [[ -n "$path" ]] && ! $bare; then
      printf '%s\t%s\t%s\t%s\t%s\n' "$path" "$head" "${branch:--}" "$locked" "$prunable"
    fi
    path="" head="" branch="" locked=false prunable=false bare=false
  }
  while IFS= read -r line; do
    case "$line" in
    "worktree "*) path="${line#worktree }" ;;
    "HEAD "*) head="${line#HEAD }" ;;
    "branch "*) branch="${line#branch refs/heads/}" ;;
    "bare") bare=true ;;
    "locked" | "locked "*) locked=true ;;
    "prunable" | "prunable "*) prunable=true ;;
    "") _wt_list_flush ;;
    esac
  done < <(git worktree list --porcelain)
  _wt_list_flush
}

# -----------------------------------------------------------------------------
# The commit a branch was created at, from the oldest entry of its reflog.
#
# @param branch  short branch name
# @return        sha (stdout), empty if the reflog is missing or expired
# -----------------------------------------------------------------------------
wt_branch_created_at() {
  git reflog show --format=%H "refs/heads/$1" -- 2>/dev/null | tail -n 1 || true
}

# -----------------------------------------------------------------------------
# Classify how a branch tip relates to base.
#
# @param head    branch tip sha
# @param branch  short branch name
# @param base    base ref
# @return        status word (stdout)
# -----------------------------------------------------------------------------
wt_merge_status() {
  local head="$1" branch="$2" base="$3"

  if git merge-base --is-ancestor "$head" "$base"; then
    # Reachable from base. If the tip never moved since the branch was
    # created, nothing was ever done on it.
    if [[ "$(wt_branch_created_at "$branch")" == "$head" ]]; then
      echo "EMPTY"
    else
      echo "MERGED"
    fi
    return
  fi

  local cherry plus minus
  cherry=$(git cherry "$base" "$head")
  plus=$(grep -c '^+' <<<"$cherry" || true)
  minus=$(grep -c '^-' <<<"$cherry" || true)

  if [[ "$plus" -eq 0 && "$minus" -gt 0 ]]; then
    echo "PICKED"
    return
  fi

  # Squash merge: the whole branch diff matches a single commit on base.
  # Compared via patch-id so nothing is written to the object store.
  local mb branch_id
  mb=$(git merge-base "$base" "$head")
  branch_id=$(git diff "$mb" "$head" | git patch-id --stable | cut -d' ' -f1)
  if [[ -n "$branch_id" ]] &&
    grep -qxF "$branch_id" < <(git log -p --no-merges "$mb..$base" | git patch-id --stable | cut -d' ' -f1); then
    echo "SQUASHED"
    return
  fi

  if [[ "$minus" -gt 0 ]]; then
    echo "PARTIAL"
  else
    echo "UNMERGED"
  fi
}

# -----------------------------------------------------------------------------
# @param head    HEAD sha
# @param branch  short branch name, empty if detached
# @param base    base ref
# @return        BASE, DETACHED or a wt_merge_status word (stdout)
# -----------------------------------------------------------------------------
wt_classify() {
  local head="$1" branch="$2" base="$3"
  if [[ -z "$branch" ]]; then
    echo "DETACHED"
  elif [[ "$branch" == "$base" || "$branch" == "${base#*/}" ]]; then
    echo "BASE"
  else
    wt_merge_status "$head" "$branch" "$base"
  fi
}

# -----------------------------------------------------------------------------
# @param status  status word
# @return        ANSI color code for it (stdout), e.g. "0;32"
# -----------------------------------------------------------------------------
wt_status_color() {
  case "$1" in
  MERGED | PICKED | SQUASHED) echo "0;32" ;;
  PARTIAL | EMPTY | DETACHED) echo "1;33" ;;
  UNMERGED | PRUNABLE) echo "0;31" ;;
  *) echo "0;36" ;;
  esac
}

# -----------------------------------------------------------------------------
# Ignored artifacts that 'git worktree remove' would delete. A symlinked
# .gitignore.d (e.g. a directory shared between worktrees) is not followed.
#
# @param path  worktree path
# @return      the .gitignore.d directory (stdout); status 1 if there is none
# -----------------------------------------------------------------------------
wt_artifacts_dir() {
  local dir="$1/.gitignore.d"
  [[ -d "$dir" && ! -L "$dir" ]] || return 1
  echo "$dir"
}

# -----------------------------------------------------------------------------
# @param branch  short branch name
# @return        one line per stash made on the branch (stdout):
#                stash ref, tab, stash subject
# -----------------------------------------------------------------------------
wt_branch_stashes() {
  git stash list --format='%gd%x09%gs' | grep -E "	(WIP on|On) ${1}: " || true
}

# -----------------------------------------------------------------------------
# @param path    worktree path
# @param branch  short branch name, empty if detached
# @param head    HEAD sha
# @param base    base ref
# @param status  status word from wt_classify
# @return        space separated flags (stdout)
# -----------------------------------------------------------------------------
wt_flags() {
  local path="$1" branch="$2" head="$3" base="$4" status="$5"
  local list=()

  # Fail closed: if the worktree can't be inspected, say so instead of
  # reporting it as clean.
  local changes untracked
  if changes=$(git -C "$path" status --porcelain --untracked-files=no 2>/dev/null) &&
    untracked=$(git -C "$path" ls-files --others --exclude-standard --directory --no-empty-directory 2>/dev/null); then
    [[ -n "$changes" ]] && list+=("dirty")
    [[ -n "$untracked" ]] && list+=("untracked")
  else
    list+=("unreadable")
  fi

  local artifacts_dir
  if artifacts_dir=$(wt_artifacts_dir "$path"); then
    local files count
    if files=$(find "$artifacts_dir" -type f 2>/dev/null); then
      count=$(grep -c . <<<"$files" || true)
      [[ "$count" -gt 0 ]] && list+=("gitignore.d:$count")
    else
      list+=("gitignore.d:?")
    fi
  fi

  if [[ -n "$branch" ]]; then
    local stashes
    stashes=$(wt_branch_stashes "$branch" | grep -c . || true)
    [[ "$stashes" -gt 0 ]] && list+=("stash:$stashes")

    local upstream track
    upstream=$(git for-each-ref --format='%(upstream:short)' "refs/heads/$branch")
    track=$(git for-each-ref --format='%(upstream:track,nobracket)' "refs/heads/$branch")
    if [[ -z "$upstream" ]]; then
      list+=("no-upstream")
    elif [[ "$track" == "gone" ]]; then
      list+=("gone")
    else
      local ahead behind
      ahead=$(sed -nE 's/.*ahead ([0-9]+).*/\1/p' <<<"$track")
      behind=$(sed -nE 's/.*behind ([0-9]+).*/\1/p' <<<"$track")
      [[ -n "$ahead" ]] && list+=("ahead:$ahead")
      [[ -n "$behind" ]] && list+=("behind:$behind")
    fi
  fi

  if [[ "$status" == "UNMERGED" || "$status" == "PARTIAL" ]]; then
    local stale
    stale=$(git rev-list --count "$head..$base")
    [[ "$stale" -gt 0 ]] && list+=("stale:$stale")
  fi

  echo "${list[*]:-}"
}
