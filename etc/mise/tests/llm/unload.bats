#!/usr/bin/env bats
#
# Tests for llm:unload.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "unload handles -h, --help and bad arguments" {
  check_common_args unload --no-args
}

@test "unload unloads every loaded, loading or sleeping model" {
  fake_engine llama
  set_model_state model-a loaded
  set_model_state model-b sleeping
  run_task unload
  [ "$status" -eq 0 ]
  [[ $output == *"unloading model-a"* && $output == *"unloading model-b"* ]]
  grep -qx 'POST /models/unload {"model":"model-b"}' "$FAKE_STATE/curl.log"
  [ "$(model_state model-a)" = "unloaded" ]
  [ "$(model_state model-b)" = "unloaded" ]
}

@test "unload --dry-run lists the models and unloads nothing" {
  fake_engine llama
  set_model_state model-a loaded
  run_task unload -n
  [ "$status" -eq 0 ]
  [[ $output == *"[DRY-RUN] Would unload model-a"* ]]
  [ "$(model_state model-a)" = "loaded" ]
  run ! grep -q 'POST' "$FAKE_STATE/curl.log"
}

@test "unload says when no model is loaded" {
  fake_engine llama
  run_task unload
  [ "$status" -eq 0 ]
  [[ $output == *"no model loaded"* ]]
}

@test "unload fails when llama-server is not running" {
  run_task unload
  [ "$status" -eq 1 ]
  [[ $output == *"llama-server is not running"* ]]
}
