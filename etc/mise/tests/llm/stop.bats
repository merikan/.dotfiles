#!/usr/bin/env bats
#
# Tests for llm:stop.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "stop handles -h, --help and bad arguments" {
  check_common_args stop --no-args
}

@test "stop stops both engines" {
  fake_engine llama
  fake_engine ollama
  local llama_pid ollama_pid
  llama_pid=$(<"$STATE/llama.pid") ollama_pid=$(<"$STATE/ollama.pid")
  run_task stop
  [ "$status" -eq 0 ]
  [[ $output == *"all engines stopped"* ]]
  run ! alive "$llama_pid"
  run ! alive "$ollama_pid"
  [ ! -e "$STATE/llama.pid" ] && [ ! -e "$STATE/ollama.pid" ]
}

@test "stop --dry-run lists the engines and keeps them running" {
  fake_engine llama
  local llama_pid
  llama_pid=$(<"$STATE/llama.pid")
  run_task stop --dry-run
  [ "$status" -eq 0 ]
  [[ $output == *"[DRY-RUN] Would stop llama (pid $llama_pid)"* ]]
  [[ $output != *"Would stop ollama"* ]]
  alive "$llama_pid"
}

@test "stop cleans up a stale pid file" {
  echo 999999 >"$STATE/llama.pid"
  run_task stop
  [ "$status" -eq 0 ]
  [ ! -e "$STATE/llama.pid" ]
}
