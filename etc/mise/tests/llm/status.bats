#!/usr/bin/env bats
#
# Tests for llm:status.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "status handles -h, --help and bad arguments" {
  check_common_args status --no-args
}

@test "status says when no engine runs" {
  run_task status
  [ "$status" -eq 0 ]
  [[ $output == *"no engine running"* ]]
}

@test "status lists the router's models without cached ones" {
  fake_engine llama
  set_model_state model-a loaded
  run_task status
  [ "$status" -eq 0 ]
  [[ $output == *"llama-server  running  pid $(<"$STATE/llama.pid")"* ]]
  [[ $output == *"LOADED"$'\t'"model-a"* ]]
  [[ $output == *"UNLOADED"$'\t'"model-b"* ]]
  [[ $output != *"cached"* ]]
}

@test "status shows ollama ps for a running ollama" {
  fake_engine ollama
  run_task status
  [ "$status" -eq 0 ]
  [[ $output == *"ollama        running"* ]]
  [[ $output == *"  gemma4:12b"*"(OLLAMA_HOST=127.0.0.1:11434)"* ]]
}

@test "status fails when the running server rejects the API key" {
  fake_engine llama
  printf 'other-key' >"$FAKE_API_KEY_FILE.tmp"
  FAKE_API_KEY_FILE="$FAKE_API_KEY_FILE.tmp" run_task status
  [ "$status" -eq 1 ]
  [[ $output == *"llama-server: HTTP 401 on GET /models: Invalid API Key"* ]]
}
