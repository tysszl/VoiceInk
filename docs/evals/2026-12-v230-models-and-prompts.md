# VoiceInk v2.30 models and cleanup prompts, December 2026

**Verdict:**
- **Cleanup model:** keep Cerebras `qwen-3.8-27b`. **VoiceInk Refine Mini** is fast (0.19 s median on Apple M4, half of Refine V1's 0.37 s) but fails 42.3% of outputs (worse than V1's 33%), answering dictated questions, dropping informal tone/profanity, and missing most Dictionary spellings.
- **Cleanup prompt:** a plain-prose v2.30 prompt (`hybrid-short`: upstream's structure plus our hill-climbed wording, dictated punctuation cues, `"1."`/`"- "` list markers, and paragraph rule, with no XML tags or few-shot examples) scored **94.6%** (9/168 bad, 0 Dictionary misses) at 526 prompt tokens—beating both the migrated XML lean template (92.3%, 708 tokens) and upstream v2.30's built-in Default (85.7%, 420 tokens).
- **Local ASR:** **Fluid Speech Pro** beats **Fluid Speech Mini** on noisy-room/background-vocal rejection and garbled tokens at the same speed (55 ms median, 167x RTFx, 184 MB peak footprint). **Cohere Transcribe 2 Nano** (Metal, 319 MB) is a credible #2—strong brand/tech spelling and low CPU load, but 2.3x slower (127 ms median), occasionally formats four-digit spoken amounts as cents (e.g. `"thirty-five twenty"` → `$35.20`), and hallucinated a leading filler word from a breath click. **Cohere Transcribe 2** (1.3 GB) is 3x slower than Nano without beating it on quality.

## Track A: Cleanup eval (v2.30 request layout)

56 real dictation cases × 3 runs (168 outputs per variant), Cerebras `qwen-3.8-27b` (`LAYOUT=v230`, Dictionary in user message) and local **VoiceInk Refine Mini** via `mlx_lm.server` (`LAYOUT=bare`, `WORKERS=1`, temperature 0.3, exact baked-in prompt + Dictionary). All 160 unique outputs were anonymized, shuffled, and blind-graded together against `evals/cleanup-prompt/checklist.md`. Raw cases and outputs stay local in `~/.local/state/evals/voiceink/cleanup-prompt/v230/`.

| Variant | Pass | Bad | Median | p90 | Avg prompt tok | Main failure modes |
|---|---:|---:|---:|---:|---:|---|
| `hybrid-short` (Cerebras) | 159/168 (94.6%) | 9 (5.4%) | 0.34 s | 0.49 s | 526 | Occasional dropped opener (`"Okay, so"`), one prose-vs-bullet miss |
| `lean-v230` (Cerebras, migrated XML + examples) | 155/168 (92.3%) | 13 (7.7%) | 0.35 s | 0.47 s | 708 | 3 Dictionary misses on one phonetic term, 3 deleted unclear words |
| `upstream-default` (Cerebras, no screen context) | 144/168 (85.7%) | 24 (14.3%) | 0.31 s | 0.51 s | 420 | 15 word/opener deletions (`"remove filler words"` too aggressive), 4 missed lists |
| `refine-mini` (local MLX 4-bit on M4) | 97/168 (57.7%) | 71 (42.3%) | 0.19 s | 0.51 s | — | 50 word drops/rewrites, 18 Dictionary misses, 6 answered questions, 9 voice/profanity drops, 7 missed cues |

A 14-case × 3-run check of the migrated Lowercase prompt in the v2.30 layout (42 outputs, 0.33 s median) matched prior Lowercase scores with no regression from moving `<custom_vocabulary>` to the user message.

## Track B: Local ASR eval (Apple M4)

24 stratified real recordings (8 × 0–6 s, 8 × 6–15 s, 5 × 15–35 s, 3 × 35 s+; 370.5 s total), run through VoiceInk's exact `FluidAudio` (`encoderPrecision: .int8`, ANE) and `TranscribeCpp` (`.metal` GPU, `.clean` style) libraries in isolated subprocesses on an Apple M4 (macOS 27.2.1; Metal 4 tensor API disabled on pre-M5 hardware). Post-idle latency measures 3 representative clips separated by 12-second idle pauses. Raw transcripts stay local in `~/.local/state/evals/voiceink/asr-2.30/`.

| Model | Disk | Warm load | Median | p90 | 0–6 s / 35 s+ | Idle p50 (12 s) | RTFx | CPU time | Peak proc FP |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Fluid Speech Mini (ANE) | 241 MB | ~11.4 s | 55 ms | 144 ms | 42 / 197 ms | 104 ms | 173.7x | 2.82 s | 199 MB |
| Fluid Speech Pro (ANE) | 622 MB | ~10.6 s | 55 ms | 194 ms | 41 / 194 ms | 83 ms | 167.0x | 2.80 s | 184 MB |
| Cohere Transcribe 2 Nano (`.clean`, Metal) | 319 MB | 77 ms | 127 ms | 365 ms | 49 / 498 ms | 125 ms | 97.8x | 0.48 s | 204 MB (+mmap) |
| Cohere Transcribe 2 (`.clean`, Metal) | 1.3 GB | 484 ms | 370 ms | 1,144 ms | 145 / 1,607 ms | 268 ms | 32.1x | 0.65 s | 201 MB (+mmap) |

Quality differences verified by listening to the source recordings on disagreements (13 of 24 clips had any difference):

- **Fluid Speech Pro vs Mini:** On a noisy recording with loud background music vocals before speech, Mini transcribed the song lyrics and misheard a proper noun; Pro rejected the background vocals cleanly and matched Mini's speed and footprint. Mini also produced one garbled doubled-suffix token that Pro handled cleanly.
- **Cohere Transcribe 2 Nano vs Fluid Speech Pro:** Nano produced identical text in `.clean` and `.default` modes across all 24 clips, dropped one spoken stutter (`"and and"`), rejected the background vocals cleanly, and capitalized/spelled several brand and software names better out of raw ASR. However, it misformatted a spoken four-digit dollar amount as dollars-and-cents (`$35.20` instead of `$3520`), hallucinated an opening filler word from a soft breath click, and had a minor casing artifact across a 30-second chunk boundary.
- **Cohere Transcribe 2 (full):** 3x slower than Nano and 6.7x slower than Fluid Pro, with the same dollar-amount error, a stray period at a chunk boundary, and worse brand capitalization than Nano on two clips.
