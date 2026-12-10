#!/usr/bin/env bats
#
# Tests for llm:pull.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "pull handles -h, --help and bad arguments" {
  check_common_args pull
}

@test "pull downloads a repo into the store" {
  run_task pull org/model-c
  [ "$status" -eq 0 ]
  [ "$(<"$FAKE_STATE/hf.log")" = "download org/model-c --local-dir $GGUF/org/model-c" ]
  [[ $output == *"downloaded into $GGUF/org/model-c"* ]]
}

@test "pull passes the include glob to hf" {
  run_task pull org/model-c 'UD-Q4_K_XL/*'
  [ "$status" -eq 0 ]
  [ "$(<"$FAKE_STATE/hf.log")" = "download org/model-c --local-dir $GGUF/org/model-c --include UD-Q4_K_XL/*" ]
}

@test "pull --dry-run prints the hf command and downloads nothing" {
  run_task pull --dry-run org/model-c '*.gguf'
  [ "$status" -eq 0 ]
  [[ $output == *"[DRY-RUN] Would run: hf download org/model-c --local-dir $GGUF/org/model-c --include *.gguf"* ]]
  [ ! -e "$FAKE_STATE/hf.log" ]
}

@test "pull rejects repos that are not <org>/<name>" {
  local repo
  for repo in model-c org/model/c ../etc org/.. '..org/x' 'org/x y' '/abs/path'; do
    run_task pull "$repo"
    [ "$status" -eq 1 ] || { echo "accepted: $repo"; return 1; }
    [[ $output == *"repo must look like <org>/<name>, got: $repo"* ]]
  done
  [ ! -e "$FAKE_STATE/hf.log" ]
}

@test "pull needs one or two arguments" {
  run_task pull
  [ "$status" -eq 1 ]
  [[ $output == *"Expected 1 or 2, got 0"* ]]
  run_task pull org/a b c
  [ "$status" -eq 1 ]
  [[ $output == *"Expected 1 or 2, got 3"* ]]
}
