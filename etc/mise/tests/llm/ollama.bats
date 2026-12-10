#!/usr/bin/env bats
#
# Tests for llm:ollama.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "ollama handles -h, --help and bad arguments" {
  check_common_args ollama --no-args
}

@test "ollama starts ollama serve with the store and our limits" {
  run_task ollama
  [ "$status" -eq 0 ]
  [[ $output == *"ollama ready at http://127.0.0.1:11434"* ]]
  alive "$(<"$STATE/ollama.pid")"
  wait_for_file "$FAKE_STATE/ollama.env"
  [ "$(<"$FAKE_STATE/ollama.env")" = "$(printf '%s\n' \
    OLLAMA_CONTEXT_LENGTH=131072 OLLAMA_KEEP_ALIVE=10m OLLAMA_MAX_LOADED_MODELS=1 \
    "OLLAMA_MODELS=$XDG_DATA_HOME/llm/ollama")" ]
}

@test "ollama stops llama-server first" {
  fake_engine llama
  local llama_pid
  llama_pid=$(<"$STATE/llama.pid")
  run_task ollama
  [ "$status" -eq 0 ]
  run ! alive "$llama_pid"
  [ ! -e "$STATE/llama.pid" ]
}

@test "ollama fails when the Ollama app holds the port" {
  FAKE_BUSY_PORTS=11434 run_task ollama
  [ "$status" -eq 1 ]
  [[ $output == *"port 11434 is taken, probably by the Ollama menu-bar app"* ]]
  [ ! -e "$STATE/ollama.pid" ]
}

@test "ollama does nothing when it already runs" {
  fake_engine ollama
  run_task ollama
  [ "$status" -eq 0 ]
  [[ $output == *"ollama already running"* ]]
  [[ $output != *"starting"* ]]
}
