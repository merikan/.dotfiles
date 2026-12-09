# Local LLM glossary

Only the terms that affect decisions on this machine. For sizing rules, see
[choosing-models.md](choosing-models.md).

## Model size

**Parameters (B)**: the number of weights in billions. "35B" means 35 billion. More parameters
generally means smarter, but bigger and slower.

**Dense model**: every parameter is used for every token. A 32B dense model reads all 32B weights
per token.

**MoE (Mixture of Experts)**: the model holds many "expert" sub-networks and uses only a few per
token. Named like `35B-A3B`: 35B total (must fit in memory), 3B active (decides speed).

**Active parameters**: the weights actually used per token. Sets generation speed on a Mac.

## File formats

**GGUF**: single-file (or sharded) format used by llama.cpp and Ollama. Contains weights, the
tokenizer and the chat template.

**Shard**: part of a large GGUF split into files like `-00001-of-00002.gguf`. Point llama-server at
the first shard; all shards must be from the same quant.

**safetensors**: the original, unquantized weights published by model makers. Not used directly here.

**MLX**: Apple's ML framework and its model format. Runs only on Apple Silicon. Used through Ollama, next to its regular models.

**mmproj**: a separate GGUF holding the vision encoder for image input. Only needed for images.

## Quantization

**Quantization (quant)**: storing weights with fewer bits to save memory and gain speed, at some
quality cost.

**Bits per weight (bpw)**: average storage per weight. FP16 = 16, Q8 = ~8.5, Q4 = ~4.5-5.

**Q4_K_M, Q5_K_M, Q6_K, Q8_0**: llama.cpp quant types. The number is roughly the bits; `K` is the
k-quant method; `S/M/L` is small/medium/large (how many tensors get extra precision).

**IQ4_XS, IQ3_XXS**: "i-quants", smaller for the same quality, sometimes slower on Apple GPUs.

**UD (Unsloth Dynamic)**: Unsloth's quants that choose precision per layer. `UD-Q4_K_XL` usually
beats a plain `Q4_K_M` of similar size.

**imatrix**: importance matrix used while quantizing to protect the most important weights. Good
quants are made with one.

## Memory and context

**Unified memory**: on Apple Silicon, CPU and GPU share the same RAM. "VRAM" = part of your 64 GB.

**Context length (ctx-size)**: how many tokens the model sees at once (prompt + history +
answer). Set per model in `presets.ini`. Bigger context = more KV cache memory.

**Context window (harness side)**: the harness's own idea of the context length (`contextWindow`,
`limit.context`, `CLAUDE_CODE_MAX_CONTEXT_TOKENS`). Used to decide when to compact. Must not be
larger than the server's `ctx-size`.

**Compaction**: the harness summarizes older conversation to stay inside the context window.

**Token**: a piece of text, roughly 3/4 of an English word. 1K tokens is about 750 words.

**KV cache**: memory holding the attention keys and values of every token in the context. Grows
linearly with context length. Can be quantized (`cache-type-k/v = q8_0`) to halve it.

**Linear / hybrid attention**: architectures (Qwen4, Qwen3-Next) where most layers keep a small
fixed state instead of a growing KV cache. Makes long contexts cheap.

**Offload / `-ngl` (n-gpu-layers)**: how many layers run on the GPU. On a Mac use `all`; partial
offload only matters when a model does not fit.

**Flash attention (`-fa`)**: a faster, memory-saving attention implementation. Leave it on `auto`.

## Speed

**Prompt processing (PP, prefill)**: reading the input. Compute-bound. Measured in tokens/s,
usually hundreds to thousands.

**Token generation (TG, decode)**: writing the answer, one token at a time. Bound by memory
bandwidth. This is the "tokens per second" people quote.

**TTFT (time to first token)**: wait before output starts, mostly prompt processing.

**Prompt cache**: llama-server reuses already-processed context between turns, so only new text
is processed.

**Speculative decoding / MTP**: a small draft model (or extra prediction heads) guesses several
tokens that the big model verifies at once. Faster when guesses are often right.

## Sampling (generation settings)

**Temperature (`temp`)**: randomness. Low (0.2-0.7) = focused, high (1.0) = varied. Use the model
card's value.

**top-p / top-k / min-p**: limit which candidate tokens may be picked. Use the model card's values.

**Presence / repetition penalty**: discourage repeating tokens. Fixes loops, but too high hurts quality.

**Thinking / reasoning mode**: the model writes hidden reasoning before answering. Better results,
more tokens.

**Thinking level / reasoning effort**: how much the model reasons, sent as `reasoning_effort`
(e.g. low/high). Each model's chat template accepts its own set of values; harness levels must be
mapped to them.

## Uncensored models

**Refusal**: the model declining a request ("I can't help with that"). Trained in during
instruction tuning, alongside other safety behaviour (often called alignment or guardrails).

**Uncensored model**: a variant of a model with refusals removed or weakened, by abliteration or
by fine-tuning on data without refusals. See [choosing-models.md](choosing-models.md#uncensored-models).

**Refusal direction**: research by Arditi et al. (2024, "Refusal in LLMs is mediated by a single
direction") found that refusing is controlled by one direction in the model's internal
activations. Compare the activations for harmful and harmless prompts, and the difference points
in that direction.

**Abliteration** (ablation + obliteration): removing the refusal direction from the model's
weights, so the model can no longer represent "refuse". No training needed, but it costs some
quality. Models named `...-abliterated`.

**Heretic**: an open-source tool that abliterates automatically. Instead of a hand-picked edit, an
optimizer (Optuna) searches for the edit that minimizes two scores at once: the refusal rate, and
the KL divergence from the original model. It can also steer other traits (sycophancy, "slop").
The repository was archived in November 2026.

**KL divergence**: a measure of how different two models' outputs are. Low KL divergence from the
original means the edited model still behaves like the original on normal prompts.

**Healing**: extra training (often DPO) after abliteration to win back lost quality.

**DPO (Direct Preference Optimization)**: a training method that teaches a model to prefer good
answers over bad ones from pairs of examples.

## Serving

**Chat template**: the format that turns messages into the model's prompt. Stored in the GGUF;
llama-server applies it with `--jinja` (default on).

**OpenAI-compatible API**: the `/v1/chat/completions` endpoint shape both llama-server and Ollama
expose, so tools like opencode work with either.

**Router mode**: llama-server managing several models from `presets.ini`, loading one on request.

**Preset**: one `[section]` in `config/llama/presets.ini`: model path plus its parameters.

**Tool calling / function calling**: the model emitting structured calls (read file, run
command). Needed for coding agents; weak in small or heavily quantized models.
