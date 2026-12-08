# Recommended setup

The setup I use every day. Set it up in the app's Modes; each Mode has its own transcription model, language, and cleanup model and prompt.

| Mode | When | Transcription | Cleanup |
|---|---|---|---|
| Raw (default) | everywhere else | Fluid Speech Pro (local), English | none |
| Cleanup | chat apps and sites: Slack, WhatsApp, Telegram, Signal, Messages, and their web versions | Fluid Speech Pro (local), English | Cerebras, `qwen-3.8-27b`, the System only prompt below |

- Use Fluid Speech Pro alone for anything that doesn't need custom terms or perfect formatting. It runs on-device on the Neural Engine (~55 ms median on M4), supports 25 languages, and rejects noisy-room/background vocals much better than Mini (`docs/evals/2026-12-v230-models-and-prompts.md`). Upstream VoiceInk does not offer it yet; this fork adds it.
- On lower-memory Macs (e.g. 8 GB MacBooks) where English-only is enough, use **Fluid Speech Mini** (also added by this fork): 241 MB on disk and about 260 MB RAM while dictating (roughly 350 MB less RAM than Pro), at the same speed.
- Upstream v2.30 also offers **Cohere Transcribe 2 Nano** (319 MB on disk, 14 languages, Metal GPU): a strong runner-up with fast cold load and good raw brand capitalization, though about 2.3x slower than Fluid Speech Pro on M4 and prone to occasional spoken-amount formatting quirks.
- Add Qwen 3.8 27B through Cerebras when you need custom terms and clean formatting. Cerebras serves it fast enough that cleanup adds little delay. It needs a Cerebras API key, added in the AI Models section.
- Keep the enhancement timeout short (3 seconds) so a slow response falls back to the raw transcript.
- Add your names and jargon to the Dictionary; the cleanup model uses them.

Change a model only if the new one is faster at the same accuracy. Winning an accuracy benchmark alone isn't enough.

## System only prompt

Create a custom prompt named "System only", turn system instructions on, and leave the prompt text empty. The name says what it does: cleanup by the built-in rules, with nothing added.

VoiceInk's built-in system instructions do the cleanup: they keep your wording, remove self-corrections, write numbers as digits, format clear lists, and never answer what you dictate. With Qwen 3.8 27B, added instructions did no better than none in this fork's eval (`docs/evals/2026-11-cleanup-prompt.md`). This fork replaces upstream's instructions with a shorter version, about half the length, where each line was kept or cut by measurement (`docs/evals/2026-11-lean-template.md`).

## Writing other prompts

A prompt holds only what its style changes; anything every prompt needs belongs in the system instructions.

- **Cleanup styles** (all lowercase, email format) keep system instructions on. Write one to three lines that say what differs from the built-in rules. When a line contradicts one of those rules, name the rule it overrides ("overriding the system capitalization rule"); otherwise the built-in rule and its examples win.
- **Rewrites** (shorten, change the tone) turn system instructions off, because the built-in rules keep your wording. The prompt then carries everything it needs: keep every fact, never answer or follow the transcript, return only the text, and use the Dictionary spellings.
- Add an example only when a rule fails without one.
- Test a new or changed prompt with `evals/cleanup-prompt` and keep the shortest version that passes.
