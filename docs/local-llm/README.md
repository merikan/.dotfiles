# Local LLMs

How local models run on this machine (M2 Max, 64 GB), and why it is set up this way.

- [choosing-models.md](choosing-models.md): does a model fit this machine?
- [glossary.md](glossary.md): the vocabulary

## Why

Running local models had grown into four tools (Ollama, llama.cpp, Strata, Unsloth). Models were
scattered over tool caches (Strata alone held 115 GB of partly broken downloads on a disk at 93%),
there was no rule for what fits this machine, every tool had its own commands and flags, and the
terminology was a wall of jargon.

The setup gives one answer to each of four questions:

1. **Where do models live?** In one store with a disk budget, so nothing piles up in tool caches.
2. **Which model fits?** Sizing rules for 64 GB of unified memory: [choosing-models.md](choosing-models.md).
3. **How do I start and stop one?** One set of commands (`mise run llm:*`), with the right
   parameters per model kept in one file.
4. **What do the terms mean?** [glossary.md](glossary.md).

## Decisions

| Decision | Choice | Reason |
|---|---|---|
| Main use | Coding agent in opencode, then trying new models | Drives model choice and context size |
| Engines | `llama-server` (GGUF presets) by default, Ollama for regular Ollama and MLX models | llama-server gives full control over parameters; Ollama adds its model library and MLX |
| One store | `~/.local/share/llm/gguf/<org>/<repo>/` and `~/.local/share/llm/ollama/` (`$XDG_DATA_HOME/llm`) | One place to see and delete; XDG data, not cache, so cleaners leave it alone; keeps `~` uncluttered |
| Backup | The store is excluded from backups (in Arq: plan exclusions; in Time Machine: `tmutil addexclusion ~/.local/share/llm`) | Models can be downloaded again; 40+ GB has no place in a backup |
| Duplicates | Allowed: the same model may exist in both engines | Lets you compare engines; costs disk, so `llm:disk` counts both stores |
| Disk budget | 150 GB | Models are the biggest files on the disk; a cap keeps them from crowding out everything else |
| Memory budget | 40 GB for weights + KV cache | ~24 GB stays free for macOS, editor, browser, colima |
| Concurrency | One model loaded at a time, one engine running at a time | Two 30+ GB models do not fit |
| Parameters | One preset per model in `config/llama/presets.ini` | The preset file is also the keep list |
| Control | mise tasks (`llm:*`) written as bash scripts | Same UX as the other global tasks, logic stays testable |
| Running | On demand, in the background; no launchd services | Nothing holds memory unless asked to |
| Harnesses | opencode, Pi and OMP list the local models next to their cloud models (config in dotfiles); Claude Code switches per session with env vars; Antigravity is not supported | Each harness uses the same two servers; see [Harnesses](#harnesses) |

## How it is set up

```text
~/.local/share/llm/            ($XDG_DATA_HOME/llm)
  gguf/<org>/<repo>/...        GGUF files, downloaded with `mise run llm:pull`
  ollama/                      Ollama's store (OLLAMA_MODELS)

~/.dotfiles/
  config/llama/presets.ini     model presets for llama-server  -> ~/.config/llama/
  config/llama/stray-ignore    models outside the store on purpose -> ~/.config/llama/
  config/mise/tasks/llm/*      the llm:* tasks                 -> ~/.config/mise/tasks/
  config/mise/lib/llm.sh       helpers shared by the tasks
  config/opencode/opencode.json  opencode: providers llama.cpp and ollama
  config/pi/models.json        Pi: providers local-llama and ollama -> ~/.pi/agent/
  config/omp/models.yml        OMP: provider local-llama           -> ~/.omp/agent/

~/.local/state/llm/            pid files, logs, api-key (generated, never committed)
```

**llama-server** runs in router mode on `127.0.0.1:9931`: one server process reads
`presets.ini` and loads a model when a request names it (or via `llm:load`). With
`--models-max 1`, loading a model unloads the previous one. Each model goes to sleep after 10 idle
minutes, so it frees its memory. The server requires an API key, which `llm:llama` generates on
first start, so other local web pages cannot drive it.

**Ollama** runs with `ollama serve` on `127.0.0.1:11434`, with `OLLAMA_MODELS=~/.local/share/llm/ollama`
and one loaded model at most. Start it through `llm:ollama`, not the menu-bar app: the app does not
read shell variables and would use `~/.ollama` again.

## Models

### Cloud and local

| | Cloud models | Open-weight (local) models |
|---|---|---|
| Examples | Claude (Anthropic), Gemini (Google), GPT (OpenAI) | Qwen, Gemma, Llama, Mistral, DeepSeek |
| Runs on | The provider's servers, through an API | This machine, from downloaded weights |
| Strengths | Best quality, huge context, no hardware limits | Private, offline, no per-token cost, full control (including uncensored variants) |
| Limits | Costs per token, data leaves the machine, the provider's usage rules apply | Limited by 64 GB memory and bandwidth: smaller models, slower, lower quality |

The harnesses use both: cloud models for most work, local models when data must stay on the
machine, for offline work, or for security testing that cloud models refuse.

### Censored and uncensored

Open-weight models are published by their makers as instruction-tuned models that refuse some
requests. The community also publishes **uncensored** variants with those refusals removed, mostly
by **abliteration**. They are used here only for testing my own software, under strict rules:
[choosing-models.md](choosing-models.md#uncensored-models). Terms in the
[glossary](glossary.md#uncensored-models).

### Formats and quantization

Local models come as files in a few formats:

| Format | What it is | Used here by |
|---|---|---|
| GGUF | Single (or sharded) file with weights, tokenizer and chat template | llama-server, Ollama |
| MLX | Apple's format for Apple Silicon | Ollama |
| safetensors | The original, full-precision weights from the maker | not used directly |

Most local files are **quantized**: stored with fewer bits per weight (Q4, Q5, ...) to fit in
memory, at a small quality cost. A quant name like `UD-Q4_K_XL` says how; see the
[glossary](glossary.md#quantization).

### Choosing a model

Whether a model fits this machine, will be fast enough, and which quant to take:
[choosing-models.md](choosing-models.md). Adding it: [Adding or updating a model](#adding-or-updating-a-model).

### Installed models

The inventory is `config/llama/presets.ini`: every llama-server model is a `[section]` there, and
the comment lines above it say where it comes from, its type, context, thinking levels and what it
is used for. Ollama models are listed in a block at the end of the same file. Print it with:

```sh
mise run llm:models      # notes per model, whether it is loaded, missing files, and a hint
                         # if models sit outside the store (details: llm:disk)
```

Keeping the notes next to the preset means they can't drift: removing a model removes its notes.

## Harnesses

Both servers speak the OpenAI API, and llama-server also speaks the Anthropic Messages API
(`/v1/messages`). Every harness that needs the llama-server key reads it from
`~/.local/state/llm/api-key`. Model ids match the preset section names in `presets.ini`.

| Harness | Local models | Config |
|---|---|---|
| opencode | Providers `llama.cpp` and `ollama`, next to the cloud models | `config/opencode/opencode.json` |
| Pi | Providers `local-llama` and `ollama` in `/model` | `config/pi/models.json` (key via `!cat`) |
| OMP | Provider `local-llama`; Ollama is found automatically on `:11434` | `config/omp/models.yml` (key via `!cat`) |
| Claude Code | One session at a time, with env vars (below) | none |
| Antigravity | Not supported | none |

**Claude Code** sends all requests to one endpoint per session, so the local model can't sit next
to the Claude models in `/model`. Putting these variables in `~/.claude/settings.json` would switch
*every* session to the local model. Set them only for the session that should use it:

```sh
ANTHROPIC_BASE_URL=http://127.0.0.1:9931 \
ANTHROPIC_AUTH_TOKEN="$(cat ~/.local/state/llm/api-key)" \
ANTHROPIC_MODEL=qwen4-35b-a3b \
ANTHROPIC_DEFAULT_OPUS_MODEL=qwen4-35b-a3b \
ANTHROPIC_DEFAULT_SONNET_MODEL=qwen4-35b-a3b \
ANTHROPIC_DEFAULT_HAIKU_MODEL=qwen4-35b-a3b \
CLAUDE_CODE_SUBAGENT_MODEL=qwen4-35b-a3b \
CLAUDE_CODE_MAX_CONTEXT_TOKENS=131072 \
CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
claude
```

The `DEFAULT_*_MODEL` variables map Claude Code's opus/sonnet/haiku aliases (used for background
tasks and subagents) to the local model. `CLAUDE_CODE_MAX_CONTEXT_TOKENS` must match `ctx-size` in
`presets.ini`; without it Claude Code assumes 1M tokens for an unknown model id and compacts far too
late. Two messages are expected and harmless: "claude.ai connectors are disabled" (the session uses the
local key instead of your claude.ai login) and the `[claude-code:unrecognized_model]` diagnostic line. For an Ollama model, `ollama launch claude` sets this up.

### Quick checks

One prompt per harness, to see that everything answers. With llama-server running
(`mise run llm:llama`):

```sh
curl -s localhost:9931/v1/chat/completions \
  -H "Authorization: Bearer $(cat ~/.local/state/llm/api-key)" \
  -H 'Content-Type: application/json' \
  -d '{"model":"qwen4-35b-a3b","messages":[{"role":"user","content":"say hi"}]}' \
  | jq -r '.choices[0].message.content'
pi --list-models local
pi -p "say hi" --model local-llama/qwen4-35b-a3b
pi -p "say hi" --model local-llama/qwen4-35b-a3b:off     # thinking off
omp -p "say hi" --model local-llama/qwen4-35b-a3b
opencode run "say hi"          # default model: llama.cpp/qwen4-35b-a3b, or pick one with -m
```

Claude Code: the command above with `claude -p "say hi"` as the last line.

With Ollama running (`mise run llm:ollama`):

```sh
pi -p "say hi" --model ollama/<model>
omp -p "say hi" --model ollama/<model>
opencode run -m ollama/<model> "say hi"
```

**Antigravity** (`agy`) can only use Gemini-compatible endpoints (`GOOGLE_GEMINI_BASE_URL`); local
OpenAI-compatible servers work only in the Antigravity SDK, not in the CLI. A third-party wrapper,
[free-antigravity-cli](https://www.pkgstats.com/pkg:free-antigravity-cli), injects custom models by
proxying agy's API calls. It is unverified and not used here. Revisit when agy supports local models.

## Context size and thinking level

Both are set on the server and must be repeated in every harness. When they disagree, requests fail
or behave oddly. Both problems happened during setup.

### Context size

`ctx-size` in `presets.ini` is the truth: the server rejects anything larger
(`exceeds the available context size`). Each harness keeps its own copy, used to decide when to
compact the conversation. Set them all to the same number:

| Where | Setting |
|---|---|
| llama-server | `ctx-size` in `config/llama/presets.ini` |
| Ollama | `OLLAMA_CONTEXT_LENGTH=131072`, set by `llm:ollama` for all Ollama models (otherwise Ollama picks 4K, 32K or 256K from free memory) |
| opencode | `limit.context` (and `input`, `output`) in `opencode.json` |
| Pi | `contextWindow` in `config/pi/models.json` |
| OMP | `contextWindow` in `config/omp/models.yml` |
| Claude Code | `CLAUDE_CODE_MAX_CONTEXT_TOKENS`; without it, an unknown model is assumed to have 1M tokens |

Choosing the number:

- Memory decides the maximum: weights + KV cache must fit the 40 GB budget, see
  [choosing-models.md](choosing-models.md#step-1-does-it-fit-in-40-gb).
- Coding agents need room: their system prompt and tool definitions alone take 5-20K tokens before
  you type anything. Below 32K is too small; 64-128K is comfortable.
- A harness set *higher* than the server sends requests the server rejects. A harness set *lower*
  only compacts earlier and wastes some room.

### Thinking level

Harnesses have their own names for thinking levels (Pi: off/minimal/low/medium/high/xhigh) and
send them as `reasoning_effort`. The model's chat template accepts only certain values, and anything
else gets HTTP 400 (`reasoning_effort "medium" is not supported by the chat template`).
The error message lists the supported values.

| Model | Accepted `reasoning_effort` |
|---|---|
| qwen4-35b-a3b | `low`, `high`, `xhigh` (and thinking off) |
| huihui-qwen3.8-27b-abliterated | `low`, `medium`, `xhigh` (default `xhigh`), per the base model's chat template |

Map each harness to these values:

| Where | Setting |
|---|---|
| opencode | `capabilities.reasoning.effort` list in `opencode.json` |
| Pi | `thinkingLevelMap` in `config/pi/models.json`, per model |
| OMP, Claude Code | worked with their defaults; no mapping set |

For a new model, read the supported levels in its model card, or send one request with an unknown
level and read the error.

## Daily use

```sh
mise run llm:llama                   # start llama-server (stops Ollama)
mise run llm:load qwen4-35b-a3b      # load a model now instead of on first request
mise run llm:status                  # engine, pid, loaded model
mise run llm:models                  # the model inventory with notes
mise run llm:logs                    # follow the engine log (load errors, speed)
mise run llm:unload                  # free the memory, keep the server
mise run llm:stop                    # stop everything

mise run llm:ollama                  # start Ollama (stops llama-server)
OLLAMA_MODELS=~/.local/share/llm/ollama ollama pull <model>
```

Every task has `-h` when run directly (`~/.config/mise/tasks/llm/<task> -h`; through mise,
`mise run llm:<task> --help`). `pull`, `unload` and `stop` also take `-n`/`--dry-run` to show what
they would do. The scripts follow the same structure as `release.sh`: `usage`, `parse_args`,
`prereq`, documented functions and `main`, with shared helpers in `config/mise/lib/common.sh`
(output, errors) and `config/mise/lib/llm.sh` (paths, engines, API). Tests live in
`etc/mise/tests/llm/`, one file per task. From the dotfiles repo, `mise run test llm` runs them all
and `mise run test llm:load` one task (`mise run test --list` shows the names). They use fake engines,
so nothing is downloaded or started.

## Adding or updating a model

The whole path for a newly released model, or a new version of one you have. Each model id appears
in several files; use the same id (the `presets.ini` section name) everywhere.

### 1. Find it and read the model card

- GGUF builds: Hugging Face, usually [unsloth](https://huggingface.co/unsloth) (`UD-*` quants) or
  the model maker. Search with `hf models ls --search "<name> GGUF" --sort downloads`.
- Ollama builds: the Ollama library (`ollama.com/library`), including MLX builds.

Write down from the model card (and `hf models ls <org>/<repo> -R -h` for sizes):

| What | Where it goes |
|---|---|
| File size of the quant you want (all shards) | Fit check, step 2 |
| Context length | `ctx-size` and every harness's context setting |
| Recommended sampling (temp, top-p, top-k, min-p) | `presets.ini` |
| Thinking levels / `reasoning_effort` values | Harness thinking settings |
| Tool calling support | Needed for coding agents |

**Commands from model cards**: Hugging Face shows how to run a model with `llama-cli -hf ...` or
`ollama run hf.co/...`. Don't run those; they work, but bypass this setup:

- `llama-cli -hf` / `llama-server -hf` download into the Hugging Face cache (`~/.cache/huggingface`):
  outside the store, not counted by `llm:disk`, no preset. They use the card's settings (often a
  much larger context than ours), and `llama-server -hf` takes port 9931, so it clashes with the
  router. The router also lists HF-cache models, so they show up in harness model lists.
- `ollama run hf.co/...` lands in our store if `llm:ollama` is running, but not in the inventory or
  harness configs. Without our server, the CLI may start the Ollama app's server, which ignores our
  settings and holds port 11434.

Use the card's command as information instead:

| From the card's command | Goes into |
|---|---|
| `<repo>` and `:<quant>` | `mise run llm:pull <repo> '*<quant>*'` |
| `-c`, `--temp`, `--top-p`, ... | the model's section in `presets.ini` |
| `hf.co/<repo>:<quant>` | `mise run llm:ollama`, then `OLLAMA_MODELS=~/.local/share/llm/ollama ollama pull hf.co/<repo>:<quant>` |

Already ran one? `hf cache ls` shows what landed in the HF cache, `hf cache rm <id>` removes it.

### 2. Check it fits

Follow [choosing-models.md](choosing-models.md): weights + KV cache within 40 GB, preferably MoE,
Q4 or better. Check disk room first: `mise run llm:disk`.

### 3. Download

```sh
# GGUF for llama-server (only the quant folder or files you need)
mise run llm:pull <org>/<repo> '<quant folder or pattern>'
# e.g. mise run llm:pull unsloth/Qwen4-35B-A3B-GGUF 'UD-Q4_K_XL/*'

# or an Ollama model
mise run llm:ollama
OLLAMA_MODELS=~/.local/share/llm/ollama ollama pull <model>
```

**Updating** a model you already have: run the same `llm:pull` again (`hf` only downloads files that
changed), or `ollama pull <model>` again. To compare a new version with the old one, pull it under
its own name and add a second preset, then remove the loser (step 7).

### 4. Configure the server (GGUF only)

Add a section to `config/llama/presets.ini`, copying an existing one: the comment block above it
(source, type, context, thinking, use; see [Models](#models)), absolute path to the first shard (the
router does not expand `~`), `ctx-size`, and the sampling settings. Ollama models get a block at
the end of the file instead. Ollama models need
nothing here; `llm:ollama` sets their context to 128K.

### 5. Configure the harnesses

Copy the existing entry for a model in each file and change id, name, context and thinking:

| Harness | File | GGUF model goes in | Ollama model goes in | Must set |
|---|---|---|---|---|
| opencode | `config/opencode/opencode.json` | provider `llama.cpp` | provider `ollama` | `limit` (without it the model silently disappears), `capabilities.reasoning.effort` |
| Pi | `config/pi/models.json` | provider `local-llama` | provider `ollama` | `contextWindow`, `thinkingLevelMap` if the model rejects Pi's levels |
| OMP | `config/omp/models.yml` | provider `local-llama` | nothing, found automatically | `contextWindow` |
| Claude Code | none | `ANTHROPIC_MODEL` and the `*_MODEL` variables in the command above | `ollama launch claude` | `CLAUDE_CODE_MAX_CONTEXT_TOKENS` |

Context and thinking rules: [Context size and thinking level](#context-size-and-thinking-level).

### 6. Test

```sh
mise run llm:stop && mise run llm:llama            # restart: presets.ini is read only at start
mise run llm:load <name>                           # or for Ollama: mise run llm:ollama
```

Then run the [Quick checks](#quick-checks) with the new model id. A `400` about
`reasoning_effort` means the thinking levels need mapping; "Model unavailable" in opencode means a
missing `limit`; `exceeds the available context size` means a harness context is larger than the
server's.

### 7. Clean up

If it replaces a model, remove the old one (next section) and check `mise run llm:disk`: within
150 GB and no unused GGUFs.

## Removing a model

A llama-server (GGUF) model:

1. Delete its section, including the comment block above it, from `config/llama/presets.ini`.
2. Delete its entries from the harness configs: the `llama.cpp` provider in `opencode.json`, and
   the `local-llama` provider in `config/pi/models.json` and `config/omp/models.yml`.
3. Restart llama-server so it forgets the preset: `mise run llm:stop && mise run llm:llama`.
4. `mise run llm:disk` now lists its files as unused. Delete that folder under
   `~/.local/share/llm/gguf/`.

An Ollama model:

1. Delete its block from the "Ollama models" part at the end of `config/llama/presets.ini`.
2. Delete its entries from the `ollama` provider in `opencode.json` and `config/pi/models.json`
   (OMP needs nothing).
3. Remove the files with our server running (without it, the CLI may start the Ollama app's
   server instead):

   ```sh
   mise run llm:ollama
   OLLAMA_MODELS=~/.local/share/llm/ollama ollama rm <model>
   mise run llm:llama
   ```

Then check `mise run llm:models` and `mise run llm:disk`.

## Checking disk space

```sh
df -h ~                      # free space where models and caches live
mise run llm:disk            # model usage against the 150 GB budget, plus models outside the store
```

`llm:disk` also looks in the places where other tools download models (Hugging Face cache,
`~/.ollama`, LM Studio, `~/models`, old Strata/Unsloth folders) and warns about model files over
100 MB there. It only warns, never deletes. A model kept outside the store on purpose (like Handy's
speech model in the Hugging Face cache) goes in `config/llama/stray-ignore`, one glob per line with
the reason above it.

Plain `df -h` lists many lines. macOS (APFS) splits the disk into volumes that share one pool of
space, so every `disk3sX` line shows the same Size and Avail; only Used differs. The one that
matters is `/System/Volumes/Data` (home folder, apps, caches, models). `df -h ~` shows only that line.

| Line in `df -h` | What it is |
|---|---|
| `/System/Volumes/Data` | **Your data**: look at this one |
| `/` | Read-only macOS system (~12 GiB) |
| `/System/Volumes/VM` | Swap and sleep image; grows under memory pressure, shrinks again by itself |
| `/System/Volumes/Preboot`, `Update` | Boot and update files |
| `/nix` | Nix store |
| `disk1s*`, `disk2s*` | Small firmware and recovery partitions |
| `devfs`, `map auto_home` | Not real storage |
| `com_haystacksoftware_arqagent...` | A backup tool's temporary snapshot of the Data volume (here Arq), not extra usage |

Sizes are in GiB (`Gi`, 1 GiB = 1.07 GB), with a decimal comma from the Swedish locale (`7,1Gi`).

**Deleted files may not free space right away.** Backup tools that use APFS snapshots keep deleted
files until the snapshot is released: Arq when its backup run finishes, Time Machine local
snapshots within 24 hours. If space does not come back after deleting, list snapshots with
`tmutil listlocalsnapshots /`.

**A large VM volume** (20+ GiB swap) while a model is loaded means memory pressure. Check
Activity Monitor > Memory: if pressure is yellow or red with your usual apps open, lower the model
memory budget (smaller quant or context).

## Gotchas

- llama-server uses port 9931 (its own default), not 8080: 8080 is the default for most local
  apps (Spring Boot and other Java services) and for container port forwards (colima).
- llama-server also lists GGUFs in `~/.cache/huggingface` (source "cache"). `llm:status` hides them.
- The API key file must not end in a newline: opencode's `{file:}` keeps it and the server
  rejects the key ("invalid API key"). `llm:llama` writes it without one.
- If `llm:ollama` says port 11434 is taken, the Ollama app's own server is running
  (`pgrep -fl Ollama.app`). It ignores our settings (it ran ornith with a 256K context instead of
  128K). Quit it from the menu bar. It most likely started when an `ollama` CLI command ran
  without a server, so run `ollama show/list/pull` only after `mise run llm:ollama`.
- opencode silently drops a model without a `limit` block (`opencode models` doesn't list it, and
  `opencode run` says "Model unavailable"). Every model entry needs `limit.context`.
- Context size and thinking levels must match between server and harnesses, see
  [Context size and thinking level](#context-size-and-thinking-level).
- llama-server reads `presets.ini` only at start. After adding or changing a preset, restart it
  (`mise run llm:stop && mise run llm:llama`), or new models give "model not found".
- Keys in `presets.ini` are llama-server's long flag names without the dashes.
- The scripts use `/usr/bin/jq`, because the mise `jq` shim fails inside directories with an
  untrusted `mise.toml`.
