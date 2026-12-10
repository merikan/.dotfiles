#!/usr/bin/env bats
#
# Tests for llm:load.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "load handles -h, --help and bad arguments" {
  check_common_args load
}

@test "load loads a preset and waits until it is loaded" {
  fake_engine llama
  run_task load model-a
  [ "$status" -eq 0 ]
  [[ $output == *"loading model-a"* ]]
  [[ $output == *"model-a loaded"* ]]
  [ "$(model_state model-a)" = "loaded" ]
  grep -qx 'POST /models/load {"model":"model-a"}' "$FAKE_STATE/curl.log"
}

@test "load counts a loaded or sleeping model as loaded" {
  fake_engine llama
  for state in loaded sleeping; do
    set_model_state model-a "$state"
    : >"$FAKE_STATE/curl.log"
    run_task load model-a
    [ "$status" -eq 0 ]
    [[ $output == *"model-a already loaded ($state)"* ]]
    run ! grep -q 'POST' "$FAKE_STATE/curl.log"
  done
}

@test "load fails for an unknown preset and lists the presets" {
  fake_engine llama
  run_task load nope
  [ "$status" -eq 1 ]
  [[ $output == *"no preset named 'nope', available: model-a model-b"* ]]
}

@test "load fails when llama-server is not running" {
  run_task load model-a
  [ "$status" -eq 1 ]
  [[ $output == *"llama-server is not running"* ]]
}

@test "load fails and points to the log when the model fails" {
  fake_engine llama
  FAKE_LOAD_RESULT=failed run_task load model-a
  [ "$status" -eq 1 ]
  [[ $output == *"model-a failed to load (failed), see: tail -n 50 $STATE/llama.log"* ]]
}

@test "load fails with the server's message when the server is down" {
  fake_engine llama
  touch "$FAKE_STATE/down"
  run_task load model-a
  [ "$status" -eq 1 ]
  [[ $output == *"llama-server not reachable at http://127.0.0.1:9931"* ]]
}

@test "load needs exactly one model" {
  run_task load
  [ "$status" -eq 1 ]
  [[ $output == *"Expected 1, got 0"* ]]
  run_task load model-a model-b
  [ "$status" -eq 1 ]
  [[ $output == *"Expected 1, got 2"* ]]
}
