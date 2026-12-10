#!/usr/bin/env bats
#
# Tests for llm:models.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "models handles -h, --help and bad arguments" {
  check_common_args models --no-args
}

@test "models prints the inventory with comments and the Ollama list" {
  run_task models
  [ "$status" -eq 0 ]
  [[ $output == *"model-a  [server not running]"$'\n'"  source:   org/model-a"$'\n'"  use:      tests"* ]]
  [[ $output == *"model-b  [server not running]"$'\n'"  source:   org/model-b"* ]]
  [[ $output == *"Ollama models ($XDG_DATA_HOME/llm/ollama)"$'\n'"    gemma4:12b  general chat"* ]]
  [[ $output != *"n-gpu-layers"* ]]
}

@test "models flags a missing model file" {
  run_task models
  [ "$status" -eq 0 ]
  [[ $output == *"! model file missing, download it with llm:pull: $GGUF/org/model-b/model-b.gguf"* ]]
  [[ $output != *"missing"*"model-a.gguf"* ]]
}

@test "models shows the router state of each preset" {
  fake_engine llama
  set_model_state model-a sleeping
  run_task models
  [ "$status" -eq 0 ]
  [[ $output == *"model-a  [sleeping]"* ]]
  [[ $output == *"model-b  [unloaded]"* ]]
}

@test "models tells to restart for a preset the running server does not know" {
  fake_engine llama
  test_jq 'del(.data[] | select(.id == "model-b"))' "$FAKE_STATE/models.json" >"$FAKE_STATE/m.json"
  mv "$FAKE_STATE/m.json" "$FAKE_STATE/models.json"
  run_task models
  [ "$status" -eq 0 ]
  [[ $output == *"model-b  [not known to the running server: restart it after editing presets.ini"* ]]
}

@test "models hints at models outside the store" {
  mkdir -p "$HOME/models"
  truncate -s 250M "$HOME/models/big.gguf"
  run_task models
  [ "$status" -eq 0 ]
  [[ $output == *"! 0.3 GB of models outside the store, see: mise run llm:disk"* ]]
}

@test "models fails without a presets file" {
  rm "$PRESETS"
  run_task models
  [ "$status" -eq 1 ]
  [[ $output == *"presets file not found"* ]]
}
