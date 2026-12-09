# shellcheck shell=bash
# Shared settings and helpers for the llm:* mise tasks (config/mise/tasks/llm/).
# Source it, don't run it. Generic helpers (info, warn, error, die) come from common.sh.

# shellcheck source-path=SCRIPTDIR source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

LLM_MODELS_DIR="${LLM_MODELS_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/llm}"
LLM_GGUF_DIR="$LLM_MODELS_DIR/gguf"
LLM_OLLAMA_DIR="$LLM_MODELS_DIR/ollama"
LLM_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/llm"
LLM_PRESETS="${LLM_PRESETS:-$HOME/.config/llama/presets.ini}"
LLM_API_KEY_FILE="$LLM_STATE_DIR/api-key"
LLM_DISK_BUDGET_GB="${LLM_DISK_BUDGET_GB:-150}"
LLM_STRAY_IGNORE="${LLM_STRAY_IGNORE:-$HOME/.config/llama/stray-ignore}"
# Places where other tools put models; llm:disk warns about model files found here.
LLM_STRAY_DIRS=(
  "$HOME/.cache/huggingface/hub"
  "$HOME/Library/Caches/llama.cpp"
  "$HOME/.ollama/models"
  "$HOME/.lmstudio/models"
  "$HOME/.cache/lm-studio"
  "$HOME/models"
  "$HOME/.cache/strata"
  "$HOME/.unsloth"
)

LLM_GGUF_PORT="${LLM_GGUF_PORT:-9931}"
LLM_GGUF_URL="http://127.0.0.1:$LLM_GGUF_PORT"
# shellcheck disable=SC2034 # used by the task scripts
LLM_OLLAMA_URL="http://127.0.0.1:11434"

mkdir -p "$LLM_STATE_DIR" "$LLM_GGUF_DIR" "$LLM_OLLAMA_DIR"

# Prefer macOS's jq: the mise shim fails inside directories with an untrusted mise.toml.
if [[ -x /usr/bin/jq ]]; then
  jq() { /usr/bin/jq "$@"; }
fi

# -----------------------------------------------------------------------------
# Fail if any of the given commands is missing.
#
# @param tools  Command names
# -----------------------------------------------------------------------------
require_tools() {
  local tool
  for tool in "$@"; do
    command -v "$tool" >/dev/null 2>&1 || die "Required tool not found: $tool"
  done
}

pid_file() { echo "$LLM_STATE_DIR/$1.pid"; }
log_file() { echo "$LLM_STATE_DIR/$1.log"; }

# engine_pid <llama|ollama>: prints the pid if the engine started by these tasks is alive
engine_pid() {
  local f pid
  f="$(pid_file "$1")"
  [[ -f "$f" ]] || return 1
  pid="$(<"$f")"
  if kill -0 "$pid" 2>/dev/null; then
    echo "$pid"
  else
    rm -f "$f"
    return 1
  fi
}

engine_running() { engine_pid "$1" >/dev/null; }

stop_engine() {
  local engine="$1" pid
  pid="$(engine_pid "$engine")" || return 0
  info "stopping $engine (pid $pid)"
  kill "$pid"
  for _ in $(seq 1 50); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.2
  done
  if kill -0 "$pid" 2>/dev/null; then
    warn "$engine did not exit in 10s, sending SIGKILL"
    kill -9 "$pid" 2>/dev/null || true
  fi
  rm -f "$(pid_file "$engine")"
}

port_in_use() { lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; }

wait_for_url() {
  local url="$1" name="$2" log="$3"
  for _ in $(seq 1 100); do
    curl -fsS -o /dev/null "$url" 2>/dev/null && return 0
    sleep 0.2
  done
  echo "error: $name did not come up at $url, last log lines:" >&2
  tail -n 20 "$log" >&2
  exit 1
}

# Local-only API key for llama-server, so random web pages cannot drive the router.
ensure_api_key() {
  if [[ ! -s "$LLM_API_KEY_FILE" ]]; then
    # No trailing newline: opencode's {file:} substitution keeps it, and the server then rejects the key.
    (umask 077 && printf '%s' "$(openssl rand -hex 24)" >"$LLM_API_KEY_FILE")
  fi
}

# gguf_api <method> <path> [curl args]: prints the response body; on HTTP errors, dies with the
# server's own error message instead of curl's bare exit code.
gguf_api() {
  local method="$1" path="$2" response code body
  shift 2
  response="$(curl -sS -w '\n%{http_code}' -X "$method" "$LLM_GGUF_URL$path" \
    -H "Authorization: Bearer $(<"$LLM_API_KEY_FILE")" \
    -H 'Content-Type: application/json' "$@")" ||
    die "llama-server not reachable at $LLM_GGUF_URL"
  code="${response##*$'\n'}"
  body="${response%$'\n'*}"
  if ((code >= 400)); then
    die "llama-server: HTTP $code on $method $path: $(jq -r '.error.message // .' <<<"$body" 2>/dev/null || echo "$body")"
  fi
  printf '%s\n' "$body"
}

# model_state <model>: router status of a preset (unloaded, loading, loaded, sleeping, failed)
model_state() {
  gguf_api GET /models | jq -r --arg m "$1" '.data[] | select(.id == $m) | .status.value'
}

require_gguf() {
  engine_running llama || die "llama-server is not running, start it with: mise run llm:llama"
}

# preset_names: model sections in presets.ini (skips the [*] defaults section)
preset_names() {
  sed -n 's/^\[\(.*\)\][[:space:]]*$/\1/p' "$LLM_PRESETS" | grep -v '^\*$'
}

# preset_models: the model= paths in presets.ini, with ~ expanded
preset_models() {
  sed -n 's/^[[:space:]]*model[[:space:]]*=[[:space:]]*//p' "$LLM_PRESETS" | sed "s|^~|$HOME|"
}

# stray_ignored <path>: true if the path matches a glob in the stray-ignore file
stray_ignored() {
  local f="$1" pattern
  [[ -f "$LLM_STRAY_IGNORE" ]] || return 1
  while IFS= read -r pattern; do
    [[ -z "$pattern" || "$pattern" == \#* ]] && continue
    # shellcheck disable=SC2053 # pattern is a glob on purpose
    [[ "$f" == $pattern ]] && return 0
  done <"$LLM_STRAY_IGNORE"
  return 1
}

# stray_files: model files (>100 MB) outside the store, one "<dir>\t<bytes>\t<path>" line each,
# skipping paths in the stray-ignore file. -L follows the Hugging Face cache's snapshot symlinks.
stray_files() {
  local dir f
  for dir in "${LLM_STRAY_DIRS[@]}"; do
    [[ -d "$dir" ]] || continue
    while IFS= read -r -d '' f; do
      stray_ignored "$f" && continue
      printf '%s\t%s\t%s\n' "$dir" "$(stat -L -f %z "$f")" "$f"
    done < <(find -L "$dir" -type f -size +100M \( -name '*.gguf' -o -name '*.safetensors' -o -name 'sha256-*' \) -print0 2>/dev/null)
  done
}
