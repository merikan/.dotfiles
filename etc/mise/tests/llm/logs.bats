#!/usr/bin/env bats
#
# Tests for llm:logs.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "logs handles -h, --help and bad arguments" {
  check_common_args logs --no-args
}

@test "logs fails when no engine runs" {
  run_task logs
  [ "$status" -eq 1 ]
  [[ $output == *"no engine running"* ]]
}

@test "logs follows the running engine's log" {
  fake_engine ollama
  printf '#!/usr/bin/env bash\necho "tail $*"\n' >"$FAKE_STATE/tail"
  chmod +x "$FAKE_STATE/tail"
  PATH="$FAKE_STATE:$PATH" run_task logs
  [ "$status" -eq 0 ]
  [ "$output" = "tail -n 50 -f $STATE/ollama.log" ]
}
