#!/usr/bin/env bats
#
# Tests for etc/mise/tasks/agents/skills/update. Each test copies the script into a scratch git
# repo and replaces node and npx with fakes, so nothing is downloaded and the real repo and
# skills are never touched. Run with `mise run test`.

REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../../../../.." && pwd)"

setup() {
  # Physical path: the script finds the repo with git, which resolves symlinks such as
  # macOS's /var -> /private/var in the default TMPDIR.
  mkdir -p "$BATS_TEST_TMPDIR/repo"
  REPO="$(cd "$BATS_TEST_TMPDIR/repo" && pwd -P)"
  FAKE_BIN="$BATS_TEST_TMPDIR/bin"
  SKILLS="$REPO/config/agents/skills"
  SCRIPT="$REPO/etc/mise/tasks/agents/skills/update"
  export FAKE_NPX_LOG="$BATS_TEST_TMPDIR/npx.log"
  export HOME="$BATS_TEST_TMPDIR/home"
  # Keep the user's git config (hooks, signing) out of the scratch repo.
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

  mkdir -p "$REPO/etc/mise/tasks/agents/skills" "$REPO/config/mise/lib" "$FAKE_BIN" "$HOME" \
    "$SKILLS/writing-review" "$SKILLS/old-skill"
  cp "$REPO_ROOT/etc/mise/tasks/agents/skills/update" "$SCRIPT"
  cp "$REPO_ROOT/config/mise/lib/common.sh" "$REPO/config/mise/lib/"
  echo "own" >"$SKILLS/writing-review/SKILL.md"
  echo "old" >"$SKILLS/old-skill/SKILL.md"

  write_fakes
  git -C "$REPO" init -q
  git -C "$REPO" add -A
  git -C "$REPO" -c user.name=test -c user.email=test@example.com \
    commit -qm init

  PATH="$FAKE_BIN:$PATH"
  cd "$REPO" || return 1
}

# Fake node prints its own path for `node -p process.execPath`. Fake npx mimics
# `npx --yes skills@latest add <repo> ... [--skill s [--rename n]]...`: it creates the skills in
# $HOME/.agents/skills, records them in the lock file and prints the JSON report. A repo without
# skill names installs $FAKE_ALL_SKILLS (default "tdd grilling"). Knobs for failures:
#   FAKE_NPX_FAIL=<repo>         exit 1 for that repo
#   FAKE_NPX_STATUS=<status>     report status instead of "installed"
#   FAKE_NPX_SPLIT=<skill>       pin that skill to another commit than the rest of its repo
write_fakes() {
  cat >"$FAKE_BIN/node" <<EOF
#!/usr/bin/env bash
echo "$FAKE_BIN/node"
EOF
  cat >"$FAKE_BIN/npx" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
echo "$*" >>"$FAKE_NPX_LOG"
shift 3 # --yes skills@latest add
repo=$1
shift
skills=() rename=""
while [[ $# -gt 0 ]]; do
  case $1 in
  --skill) skills+=("$2"); shift ;;
  --rename) rename=$2; shift ;;
  esac
  shift
done
[[ ${#skills[@]} -gt 0 ]] || read -ra skills <<<"${FAKE_ALL_SKILLS:-tdd grilling}"
if [[ $repo == "${FAKE_NPX_FAIL:-}" ]]; then
  echo "fake npx: cannot install $repo" >&2
  exit 1
fi
lock="$XDG_STATE_HOME/skills/.skill-lock.json"
mkdir -p "$(dirname "$lock")"
[[ -f $lock ]] || echo '{"skills":{}}' >"$lock"
report='[]'
for skill in "${skills[@]}"; do
  name=${rename:-$skill}
  commit=abc123
  [[ $skill == "${FAKE_NPX_SPLIT:-}" ]] && commit=def456
  mkdir -p "$HOME/.agents/skills/$name"
  echo "$repo" >"$HOME/.agents/skills/$name/SKILL.md"
  jq --arg n "$name" --arg s "$skill" --arg r "$repo" --arg c "$commit" \
    '.skills[$n] = {source: $r, commit: $c, sourceType: "github",
      sourceUrl: "https://github.com/\($r).git", skillPath: "skills/\($s)/SKILL.md"}' \
    "$lock" >"$lock.tmp"
  mv "$lock.tmp" "$lock"
  report=$(jq --arg n "$name" --arg st "${FAKE_NPX_STATUS:-installed}" \
    '. + [{name: $n, status: $st}]' <<<"$report")
done
echo "$report"
EOF
  chmod +x "$FAKE_BIN/node" "$FAKE_BIN/npx"
}

# Fails if the scratch repo has any change, i.e. the script touched the skills or sources file.
assert_repo_unchanged() {
  local changes
  changes=$(git -C "$REPO" status --porcelain)
  if [[ -n $changes ]]; then
    echo "repo changed:" >&2
    echo "$changes" >&2
    return 1
  fi
}

# Replace the SOURCES list in the copied script with the given lines.
set_sources() {
  local lines="" line
  for line in "$@"; do
    lines+="  \"$line\"\n"
  done
  awk -v lines="$lines" '
    /^SOURCES=\(/ { print; printf "%s", lines; skip = 1; next }
    skip && /^\)/ { skip = 0 }
    !skip
  ' "$SCRIPT" >"$SCRIPT.tmp"
  mv "$SCRIPT.tmp" "$SCRIPT"
  git -C "$REPO" add "$SCRIPT"
  git -C "$REPO" -c user.name=test -c user.email=test@example.com \
    commit -qm sources
}

@test "-h prints the usage and exits 0" {
  run bash "$SCRIPT" -h
  [ "$status" -eq 0 ]
  [[ $output == *"Usage: mise run agents:skills:update"* ]]
  [[ $output == *"--dry-run"* ]]
}

@test "an unknown option fails with the usage" {
  run bash "$SCRIPT" --bogus
  [ "$status" -eq 1 ]
  [[ $output == *"Unknown option: --bogus"* ]]
  [[ $output == *"Usage:"* ]]
}

@test "a positional argument fails" {
  run bash "$SCRIPT" extra
  [ "$status" -eq 1 ]
  [[ $output == *"Expected 0, got 1"* ]]
}

@test "dry run lists the changes and leaves the repo unchanged" {
  run bash "$SCRIPT" --dry-run
  [ "$status" -eq 0 ]
  [[ $output == *"removed: old-skill"* ]]
  [[ $output == *"added:   tdd"* ]]
  [[ $output == *"added:   ponytail"* ]]
  [[ $output != *"writing-review"* ]]
  [[ $output == *"[DRY-RUN] Would replace $SKILLS"* ]]
  [[ $output == *"Dry run complete"* ]]
  assert_repo_unchanged
}

@test "-n is the short form of --dry-run" {
  run bash "$SCRIPT" -n
  [ "$status" -eq 0 ]
  [[ $output == *"Dry run complete"* ]]
  assert_repo_unchanged
}

@test "a run replaces the skills and keeps the own skills" {
  run bash "$SCRIPT"
  [ "$status" -eq 0 ]
  [[ $output == *"Done. Review with"* ]]
  [ ! -e "$SKILLS/old-skill" ]
  [ "$(cat "$SKILLS/writing-review/SKILL.md")" = "own" ]
  [ "$(cat "$SKILLS/no-ai-slop/SKILL.md")" = "petergyang/no-ai-slop" ]
  run ls "$SKILLS"
  [ "$output" = "$(printf '%s\n' codeguard grilling i-have-adhd no-ai-slop ponytail security-audit tdd writing-review)" ]
}

@test "a run writes the sources file grouped by repository" {
  run bash "$SCRIPT"
  [ "$status" -eq 0 ]
  local sources="$REPO/config/agents/skills-sources.json"
  [ "$(jq -r '."mattpocock/skills".commit' "$sources")" = "abc123" ]
  [ "$(jq -r '."mattpocock/skills".url' "$sources")" = "https://github.com/mattpocock/skills/tree/abc123" ]
  [ "$(jq -c '."mattpocock/skills".skills' "$sources")" = '{"grilling":"skills/grilling","tdd":"skills/tdd"}' ]
  [ "$(jq -c '.local' "$sources")" = '{"skills":{"writing-review":"config/agents/skills/writing-review"}}' ]
  [ "$(jq -r 'keys | length' "$sources")" -eq 7 ]
}

@test "a rerun without upstream changes leaves the repo unchanged" {
  bash "$SCRIPT"
  git -C "$REPO" add -A
  git -C "$REPO" -c user.name=test -c user.email=test@example.com \
    commit -qm update
  run bash "$SCRIPT"
  [ "$status" -eq 0 ]
  [[ $output != *"added:"* && $output != *"removed:"* ]]
  assert_repo_unchanged
}

@test "every source is installed with the right CLI arguments" {
  run bash "$SCRIPT" -n
  [ "$status" -eq 0 ]
  grep -qx -- "--yes skills@latest add mattpocock/skills --global --yes --agent codex --json" "$FAKE_NPX_LOG"
  grep -qx -- "--yes skills@latest add petergyang/no-ai-slop --global --yes --agent codex --json --skill no-ai-slop" "$FAKE_NPX_LOG"
  [ "$(wc -l <"$FAKE_NPX_LOG")" -eq 6 ]
}

@test "a renamed skill is installed under the new name" {
  set_sources "mattpocock/skills tdd=matt-tdd"
  run bash "$SCRIPT"
  [ "$status" -eq 0 ]
  grep -qx -- "--yes skills@latest add mattpocock/skills --global --yes --agent codex --json --skill tdd --rename matt-tdd" "$FAKE_NPX_LOG"
  [ -d "$SKILLS/matt-tdd" ]
  [ "$(jq -r '."mattpocock/skills".skills."matt-tdd"' "$REPO/config/agents/skills-sources.json")" = "skills/tdd" ]
}

@test "a renamed skill that is not alone on its line fails" {
  set_sources "mattpocock/skills grilling tdd=matt-tdd"
  run bash "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ $output == *"renamed skill 'tdd=matt-tdd' must be alone on its line"* ]]
  assert_repo_unchanged
}

@test "a failing install stops the run and leaves the repo unchanged" {
  FAKE_NPX_FAIL="DietrichGebert/ponytail" run bash "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ $output == *"installing DietrichGebert/ponytail failed"* ]]
  [[ $output == *"fake npx: cannot install DietrichGebert/ponytail"* ]]
  [[ $output != *"Installing ayghri/i-have-adhd"* ]]
  assert_repo_unchanged
}

@test "an install that reports another status than installed fails" {
  FAKE_NPX_STATUS="skipped" run bash "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ $output == *"installing mattpocock/skills failed"* ]]
  assert_repo_unchanged
}

@test "two sources with the same skill name fail" {
  FAKE_ALL_SKILLS="ponytail" run bash "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ $output == *"skill 'ponytail' comes from both mattpocock/skills and DietrichGebert/ponytail"* ]]
  assert_repo_unchanged
}

@test "an upstream skill with the name of an own skill fails" {
  FAKE_ALL_SKILLS="writing-review" run bash "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ $output == *"own skill 'writing-review' has the same name as a skill from mattpocock/skills"* ]]
  assert_repo_unchanged
}

@test "skills of one source pinned to different commits fail" {
  FAKE_NPX_SPLIT="tdd" run bash "$SCRIPT"
  [ "$status" -ne 0 ]
  [[ $output == *"mattpocock/skills: skills are pinned to different commits"* ]]
  assert_repo_unchanged
}

@test "the temporary dir is removed after the run" {
  export TMPDIR="$BATS_TEST_TMPDIR/tmp"
  mkdir -p "$TMPDIR"
  run bash "$SCRIPT" -n
  [ "$status" -eq 0 ]
  [ -z "$(ls -A "$TMPDIR")" ]
}
