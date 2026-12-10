#!/usr/bin/env bats
#
# Tests for llm:llama.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "llama handles -h, --help and bad arguments" {
  check_common_args llama --no-args
}

@test "llama starts llama-server in router mode with our settings" {
  rm "$FAKE_API_KEY_FILE"
  run_task llama
  [ "$status" -eq 0 ]
  [[ $output == *"llama-server ready at http://127.0.0.1:9931/v1"* ]]
  alive "$(<"$STATE/llama.pid")"
  wait_for_file "$FAKE_STATE/llama-server.args"
  [ "$(<"$FAKE_STATE/llama-server.args")" = "--host 127.0.0.1 --port 9931 --models-preset $PRESETS --models-max 1 --api-key-file $FAKE_API_KEY_FILE" ]
}

@test "llama creates a private API key without a trailing newline" {
  rm "$FAKE_API_KEY_FILE"
  run_task llama
  [ "$status" -eq 0 ]
  [[ $(<"$FAKE_API_KEY_FILE") =~ ^[0-9a-f]{48}$ ]]
  [ "$(wc -c <"$FAKE_API_KEY_FILE" | tr -d ' ')" -eq 48 ]
  [ "$(stat -f %Lp "$FAKE_API_KEY_FILE")" = "600" ]
}

@test "llama keeps an existing API key" {
  run_task llama
  [ "$status" -eq 0 ]
  [ "$(<"$FAKE_API_KEY_FILE")" = "test-key" ]
}

@test "llama does nothing when it already runs" {
  fake_engine llama
  run_task llama
  [ "$status" -eq 0 ]
  [[ $output == *"llama-server already running"* ]]
  [[ $output != *"starting"* ]]
}

@test "llama stops ollama first" {
  fake_engine ollama
  local ollama_pid
  ollama_pid=$(<"$STATE/ollama.pid")
  run_task llama
  [ "$status" -eq 0 ]
  [[ $output == *"stopping ollama (pid $ollama_pid)"* ]]
  run ! alive "$ollama_pid"
  [ ! -e "$STATE/ollama.pid" ]
}

@test "llama fails when the port is taken" {
  FAKE_BUSY_PORTS=9931 run_task llama
  [ "$status" -eq 1 ]
  [[ $output == *"port 9931 is taken by another process"* ]]
  [ ! -e "$STATE/llama.pid" ]
}

@test "llama uses LLM_GGUF_PORT" {
  LLM_GGUF_PORT=9999 run_task llama
  [ "$status" -eq 0 ]
  wait_for_file "$FAKE_STATE/llama-server.args"
  [[ $(<"$FAKE_STATE/llama-server.args") == *"--port 9999 "* ]]
}

@test "llama fails without a presets file" {
  rm "$PRESETS"
  run_task llama
  [ "$status" -eq 1 ]
  [[ $output == *"presets file not found: $PRESETS"* ]]
}
