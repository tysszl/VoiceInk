# Cleanup prompt eval

Tests VoiceInk v2.30's cleanup prompts and local cleanup models against `checklist.md`.

In v2.30, upstream removed the shared `AIPrompts.swift` wrapper: every prompt is self-contained, placeholders such as `{{transcript}}` become `<TRANSCRIPT>`, and custom vocabulary is sent at the start of the user message inside `<custom_vocabulary>...</custom_vocabulary>` (`LAYOUT=v230`, default). VoiceInk Refine sends its fixed system prompt plus `<CUSTOM_VOCABULARY>` and the bare transcript as the user turn (`LAYOUT=bare`).

- `variants.json`: generic prompt variants under test. Personal prompts stay in `~/.local/state/evals/voiceink/cleanup-prompt/`; pass a file with `VARIANTS=<file>`.
- `run.py`: sends each case to Cerebras `qwen-3.8-27b` exactly as VoiceInk v2.30 does (temperature 0.3, reasoning off, deduplicated Dictionary terms read from `dictionary.store` or `VOCAB_FILE`), 3 runs per variant by default. Reads VoiceInk's Cerebras key from the login keychain.
- Cases and results stay local in `~/.local/state/evals/voiceink/cleanup-prompt/`, because they are real dictations. Case `r13696` is held out.

For a local model, point `ENDPOINT` at an OpenAI-compatible server (`mlx_lm.server`, `llama-server`, LM Studio) and set `MODEL`, `WORKERS=1` (so request times are real), and `LAYOUT=bare` for VoiceInk Refine. A variant with `"vocab": false` omits the Dictionary block.

Re-run after an upstream prompt-format change, a new cleanup model, or a prompt edit: `python3 run.py 3`, then blind-grade unique outputs against `checklist.md`.
