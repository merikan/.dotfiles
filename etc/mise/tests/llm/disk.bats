#!/usr/bin/env bats
#
# Tests for llm:disk. Model files outside the store are sparse files: find and stat see their
# size, but they take no disk space.

# shellcheck disable=SC2153 # STATE, GGUF, PRESETS and FAKE_STATE come from test_helper.bash
load test_helper

@test "disk handles -h, --help and bad arguments" {
  check_common_args disk --no-args
}

@test "disk shows the store usage against the budget" {
  dd if=/dev/zero of="$GGUF/org/model-a/model-a.gguf" bs=1024 count=2048 2>/dev/null
  run_task disk
  [ "$status" -eq 0 ]
  [[ $output =~ gguf\ +0\.0\ GB\ \ $GGUF ]]
  [[ $output =~ ollama\ +0\.0\ GB\ \ $XDG_DATA_HOME/llm/ollama ]]
  [[ $output == *"of 150 GB budget"* ]]
  [[ $output != *"OVER BUDGET"* ]]
  [[ $output == *"Free on disk: "* ]]
}

@test "disk warns when the store is over budget" {
  dd if=/dev/zero of="$GGUF/org/model-a/model-a.gguf" bs=1024 count=2048 2>/dev/null
  LLM_DISK_BUDGET_GB=0 run_task disk
  [ "$status" -eq 0 ]
  [[ $output == *"of 0 GB budget"* ]]
  [[ $output == *"OVER BUDGET"* ]]
}

@test "disk lists GGUFs no preset uses" {
  mkdir -p "$GGUF/org/old" "$GGUF/org/model-a/.cache"
  : >"$GGUF/org/old/old.gguf"
  : >"$GGUF/org/model-a/mmproj.gguf"
  : >"$GGUF/org/model-a/.cache/part.gguf"
  run_task disk
  [ "$status" -eq 0 ]
  [[ $output == *"GGUFs not used by any preset"*"org/old/old.gguf"* ]]
  [[ $output != *"mmproj.gguf"* ]]
  [[ $output != *"part.gguf"* ]]
  [[ $output != *"model-a.gguf"* ]]
}

@test "disk lists nothing when every GGUF is used" {
  run_task disk
  [ "$status" -eq 0 ]
  [[ $output != *"GGUFs not used"* ]]
  [[ $output != *"Models outside the store"* ]]
}

@test "disk lists model files outside the store per place" {
  local hub="$HOME/.cache/huggingface/hub" blobs="$HOME/.ollama/models/blobs"
  mkdir -p "$hub/models--org--x/snapshots/1" "$blobs"
  truncate -s 300M "$hub/models--org--x/snapshots/1/x.gguf"
  truncate -s 200M "$blobs/sha256-abc"
  truncate -s 50M "$blobs/sha256-small"
  run_task disk
  [ "$status" -eq 0 ]
  [[ $output == *"Models outside the store"* ]]
  [[ $output == *"0.3 GB  ~/.cache/huggingface/hub (1 model files)"$'\n'"      models--org--x/snapshots/1/x.gguf"* ]]
  [[ $output == *"0.2 GB  ~/.ollama/models (1 model files)"* ]]
  [[ $output != *"sha256-"* ]]
}

@test "disk skips model files in the stray-ignore file" {
  local hub="$HOME/.cache/huggingface/hub"
  mkdir -p "$hub/models--handy--asr/snapshots/1"
  truncate -s 300M "$hub/models--handy--asr/snapshots/1/asr.safetensors"
  printf '# keep Handy\n\n*/models--handy--*\n' >"$HOME/.config/llama/stray-ignore"
  run_task disk
  [ "$status" -eq 0 ]
  [[ $output != *"Models outside the store"* ]]
}
