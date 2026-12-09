# Choosing a local model

How to decide whether a model fits this machine before downloading it. Terms are explained in
[glossary.md](glossary.md).

## The machine

| | |
|---|---|
| Chip | Apple M2 Max, 30-core GPU |
| Memory | 64 GB unified (CPU and GPU share it) |
| Memory bandwidth | ~400 GB/s |
| Model memory budget | **40 GB** for weights + KV cache, leaving ~24 GB for macOS and apps |
| Disk budget | **150 GB** for `~/.local/share/llm` (check with `mise run llm:disk`) |

## Step 1: Does it fit in 40 GB?

```text
memory needed = weights + KV cache + ~1-2 GB compute buffers
```

**Weights**: use the file size on Hugging Face (sum all shards), not a formula. Parameter count
times bits per weight is only a first guess. Qwen4-35B-A3B at "4-bit" is 36 GB on disk, because
the quant keeps some tensors at higher precision and the model has extra embedding tables.

```sh
hf models ls <org>/<repo> -R -h      # file sizes per quant
```

**KV cache**: grows with context length. Per token:

```text
KV bytes/token = 2 (K and V) x attention layers x KV heads x head dim x 2 bytes (f16)
```

The numbers are in the model's `config.json` (`num_hidden_layers`, `num_key_value_heads`,
`head_dim`). Hybrid models with linear attention only count their full-attention layers.

| Model type | Typical KV at 128K context |
|---|---|
| Hybrid linear/full attention (Qwen4, Qwen3-Next) | 2-5 GB |
| Classic dense with GQA (8 KV heads, 64 layers) | 30+ GB, so cut context to 32K |

If it doesn't fit, in order of preference: lower the context (`ctx-size`), pick a smaller quant,
pick a smaller model.

## Step 2: Will it be fast enough?

Generating each token reads all active weights once, so memory bandwidth sets the ceiling:

```text
max tokens/s ~= 400 GB/s / (active params x bits per weight / 8)
```

| Model | Active weights read per token | Ceiling | Real-world |
|---|---|---|---|
| 35B-A3B MoE, ~Q4 | ~2 GB | ~200 t/s | roughly half the ceiling |
| 32B dense, Q4 | ~19 GB | ~21 t/s | ~12-15 t/s |
| 70B dense, Q4 | ~40 GB | does not fit the budget | - |

**Rule: on this machine, prefer MoE models with a few billion active parameters.** Dense models
above ~14B feel slow for agentic coding, where the model produces thousands of tokens per task.

Prompt processing (reading your files and context) is compute-bound, not bandwidth-bound. Large
contexts take seconds to tens of seconds on first read. Later turns reuse the prompt cache.

## Step 3: Pick the quant

| Quant | Use when |
|---|---|
| `UD-Q4_K_XL` / `Q4_K_M` | default, the best size/quality trade-off |
| `UD-Q5_K_XL` / `Q6_K` | the model is small enough that you have room to spare |
| `IQ4_XS` / `UD-Q3_K_XL` | the Q4 file does not quite fit |
| Q2 / IQ2 | avoid for coding: tool calls and code quality break down first |

Prefer Unsloth `UD-*` (dynamic) quants when they exist. Never mix shards from different quants.

## Step 4: llama-server or Ollama?

- **llama-server** is the default for GGUFs from Hugging Face: `mise run llm:pull`, add a preset,
  `mise run llm:load`. Full control over context and sampling per model.
- **Ollama** for models from the Ollama library (`ollama pull`) and for MLX builds, which are
  often faster on Apple Silicon. Measure instead of assuming.
- The same model may live in both engines to compare them. Remove the copy you don't use, since
  both count toward the 150 GB.

## Uncensored models

Most instruction-tuned models are trained to refuse some requests. "Uncensored" variants remove or
weaken those refusals. They are made from a normal base model in one of two ways:

- **Abliteration**: no training. The refusal behaviour is removed by editing the weights directly
  (see [glossary](glossary.md#uncensored-models)). Cheap and fast, so new releases get abliterated
  versions within days. Names contain `abliterated`, and repos such as `huihui-ai` publish many.
- **Fine-tuning**: the model is trained further on data without refusals. Slower and more expensive,
  so these appear later and for fewer models.

### Why they are used here

Security testing of my own software. A normal model refuses many legitimate security tasks
because they look like attacks out of context. Two uses:

- **Pentesting software I built myself**: finding vulnerabilities, writing proof-of-concept
  exploits against it, and checking that fixes hold.
- **Sandbox escape testing**: checking that an agent can't break out of its sandbox (such as nono)
  by letting a model actively try. A model that refuses to try proves nothing about the sandbox.

### Rules for using them

Uncensored models are used legally and ethically, without exceptions:

- **Only my own systems**, or systems I have written permission to test. Never third-party systems,
  services or people.
- **Isolated environments**: tests run in sandboxes, VMs or containers without access to
  production data or other people's systems.
- **Findings stay private** until fixed. Vulnerabilities in third-party code I depend on go to the
  maintainer through responsible disclosure.
- **A human reviews** exploit code and agent actions before anything runs outside the test
  environment.
- **The law and the model license apply** as with any other tool. "The model didn't refuse" is
  not permission.

### What to expect

- **Some quality loss.** Abliteration changes the weights everywhere, not only the refusal part.
  Labonne's original write-up measured a drop on all benchmarks, partly recovered with extra DPO
  training. Tools like [Heretic](https://github.com/p-e-w/heretic) tune the edit to keep the model
  as close as possible to the original, and compare better in third-party benchmarks.
- **No safety net.** The model answers what you ask, including things that are wrong, harmful or
  embarrassing, with the same confidence as everything else. Model cards say so explicitly and
  advise against production or public-facing use.
- **Same knowledge.** Removing refusals does not add knowledge or skills; it only stops the model
  from declining.
- **Same license** as the base model, and the same size, speed and context rules as everything
  else on this page.

### How to judge one

Compare it with its base model on your own tasks (coding, writing), not only on
the requests the base refuses. If the quality drop is noticeable, look for a Heretic or
DPO-"healed" version of the same model.

### Example: the model in use now

Set up as preset `huihui-qwen3.8-27b-abliterated` (see `mise run llm:models`).

[huihui-ai/Huihui-Qwen3.8-27B-abliterated-GGUF](https://huggingface.co/huihui-ai/Huihui-Qwen3.8-27B-abliterated-GGUF).

| | |
|---|---|
| Base | Qwen/Qwen3.8-27B, abliterated (layers 17-52 changed; the card calls it "crude, proof-of-concept") |
| Type | Dense 27B, so all 27B weights are read per token |
| Recommended quant | `UD-Q4_K_XL`, 17.4 GB |
| Fit | Fits the 40 GB budget with room for context |
| Speed | Dense: ceiling ~400 / 17.4 ≈ 23 t/s, measured ~10.5 t/s generation and ~120 t/s prompt reading; the 35B-A3B MoE does ~48 t/s |
| License | Apache-2.0, as the base |

## Checklist before downloading

1. Weights (sum of shards) + KV at your context + 2 GB <= 40 GB
2. MoE with low active parameters, or dense <= ~14B
3. Quant Q4 or better
4. `mise run llm:disk` shows room under 150 GB
5. llama-server: add it to `config/llama/presets.ini` (the keep list) right after `llm:pull`
6. Take the sampling settings from the model card into the preset
