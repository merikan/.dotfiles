# shellcheck shell=bash
# shellcheck disable=SC2016 # jq programs use $variables on purpose
#
# Shared setup for the llm:* task tests. Each test gets its own HOME, so the model store, state
# dir, presets and stray-model places all live in the test's temp dir. The engines, curl, lsof
# and hf are fakes from fakes/, so nothing is downloaded, started for real or touched outside it.

bats_require_minimum_version 1.5.0 # for run !

TASKS_DIR="$(cd "$BATS_TEST_DIRNAME/../../../../config/mise/tasks/llm" && pwd)"

setup() {
  export HOME="$BATS_TEST_TMPDIR/home"
  export XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state"
  unset LLM_MODELS_DIR LLM_PRESETS LLM_DISK_BUDGET_GB LLM_STRAY_IGNORE LLM_GGUF_PORT
  export FAKE_STATE="$BATS_TEST_TMPDIR/fake"
  export FAKE_API_KEY_FILE="$XDG_STATE_HOME/llm/api-key"
  PATH="$BATS_TEST_DIRNAME/fakes:$PATH"

  GGUF="$XDG_DATA_HOME/llm/gguf"
  STATE="$XDG_STATE_HOME/llm"
  PRESETS="$HOME/.config/llama/presets.ini"
  mkdir -p "$FAKE_STATE" "$STATE" "$GGUF/org/model-a" "$(dirname "$PRESETS")"
  : >"$GGUF/org/model-a/model-a.gguf"
  printf 'test-key' >"$FAKE_API_KEY_FILE"

  cat >"$PRESETS" <<EOF
[*]
n-gpu-layers = all

; source:   org/model-a
; use:      tests
[model-a]
model = $GGUF/org/model-a/model-a.gguf

; source:   org/model-b
[model-b]
model = $GGUF/org/model-b/model-b.gguf

; == Ollama models ==
; Not presets.
;
;   gemma4:12b  general chat
EOF

  # The router's view: both presets unloaded, plus a cached model that is not a preset.
  cat >"$FAKE_STATE/models.json" <<'EOF'
{"data": [
  {"id": "model-a", "source": "preset", "status": {"value": "unloaded"}},
  {"id": "model-b", "source": "preset", "status": {"value": "unloaded"}},
  {"id": "cached", "source": "cache", "status": {"value": "unloaded"}}
]}
EOF

  cd "$BATS_TEST_TMPDIR" || return 1
}

teardown() {
  local f
  for f in "$STATE"/*.pid; do
    [[ -f $f ]] && kill "$(<"$f")" 2>/dev/null
  done
  return 0
}

# run_task <task> [args]: run a task script with bats' run. fd 3 is closed so an engine the task
# starts in the background cannot keep bats waiting.
run_task() {
  run bash "$TASKS_DIR/$1" "${@:2}" 3>&-
}

# fake_engine <llama|ollama>: a live process with a pid file, as if the task had started it.
fake_engine() {
  sleep 600 3>&- &
  echo $! >"$STATE/$1.pid"
}

# set_model_state <model> <state>: change a model's state in the fake router.
set_model_state() {
  local models="$FAKE_STATE/models.json"
  test_jq --arg m "$1" --arg s "$2" '(.data[] | select(.id == $m) | .status.value) = $s' \
    "$models" >"$models.tmp"
  mv "$models.tmp" "$models"
}

# model_state <model>: a model's state in the fake router.
model_state() {
  test_jq -r --arg m "$1" '.data[] | select(.id == $m) | .status.value' "$FAKE_STATE/models.json"
}

# alive <pid>: true if the process runs.
alive() { kill -0 "$1" 2>/dev/null; }

# wait_for_file <file>: wait up to 5 s for a file a background fake engine writes.
wait_for_file() {
  local _
  for _ in $(seq 1 50); do
    [[ -s $1 ]] && return 0
    sleep 0.1
  done
  echo "timed out waiting for $1" >&2
  return 1
}

# test_jq: macOS's jq when present (the mise shim can fail in an untrusted dir), else jq on PATH.
test_jq() { if [[ -x /usr/bin/jq ]]; then /usr/bin/jq "$@"; else command jq "$@"; fi; }

# check_common_args <task> [--no-args]: the argument handling every task shares. -h and --help
# print the usage, an unknown option fails with it, and with --no-args a positional argument
# fails too. None of it may start an engine.
check_common_args() {
  local task="$1" flag
  for flag in -h --help; do
    run_task "$task" "$flag"
    [ "$status" -eq 0 ] || { echo "$flag: exit $status"; return 1; }
    [[ $output == *"Usage: mise run llm:$task"* ]] || { echo "$flag: $output"; return 1; }
  done
  run_task "$task" --bogus
  [ "$status" -eq 1 ] || { echo "--bogus: exit $status"; return 1; }
  [[ $output == *"[ERROR]"*"--bogus"*"Usage: mise run llm:$task"* ]] || { echo "--bogus: $output"; return 1; }
  if [[ ${2:-} == --no-args ]]; then
    run_task "$task" extra
    [ "$status" -eq 1 ] || { echo "extra: exit $status"; return 1; }
  fi
  [ ! -e "$STATE/llama.pid" ] && [ ! -e "$STATE/ollama.pid" ]
}
