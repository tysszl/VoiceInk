# Fork changes

This fork tracks [Beingpax/VoiceInk](https://github.com/Beingpax/VoiceInk) and keeps a small diff. This file lists every intentional change and how to carry it through an upstream merge. `git diff <last merged upstream ref> main` must agree with it; update it in the same commit as any fork change.

Last synced: upstream v2.30 (`baf4556c`, "Add 2.30 release notes and appcast").

## Build settings

`VoiceInk.xcodeproj/project.pbxproj`, app target, Debug and Release:

| Setting | Fork value | Why |
|---|---|---|
| base configuration | `Fork.xcconfig` | holds the bundle ID and team, read from the gitignored `Fork.local.xcconfig`; the target sets neither `PRODUCT_BUNDLE_IDENTIFIER` nor `DEVELOPMENT_TEAM` |
| `CODE_SIGN_ENTITLEMENTS` | `VoiceInk/VoiceInk.local.entitlements` | no iCloud, Keychain Sharing, or Push |
| `ENABLE_APP_SANDBOX` | `NO` | the Accessibility API needs it |
| `SWIFT_ACTIVE_COMPILATION_CONDITIONS` | adds `LOCAL_BUILD` | turns on upstream's local-build code paths |
| Debug `PRODUCT_NAME`, `INFOPLIST_KEY_CFBundleDisplayName` | `$(TARGET_NAME)`, `VoiceInk` | upstream's Debug build is a separate "VoiceInk Dev" app; the fork's Debug build is the installed app and `deploy-local.sh` expects `Debug/VoiceInk.app` |

`LocalBuild.xcconfig`, `VoiceInk.local.entitlements`, and the `#if LOCAL_BUILD` code are upstream's. With `LOCAL_BUILD`, API keys go to the login keychain under service `com.prakashjoshipax.VoiceInk.Local` (`KeychainService.swift`), CloudKit dictionary sync is off (`VoiceInk.swift`), and licensing is not enforced (`LicenseViewModel.swift`). Keychain access is keyed to the code signature, so keep builds signed with the same identity.

## Swift changes

| File | Change | Why |
|---|---|---|
| `VoiceInk/Infrastructure/SystemIntegration/Paste/CursorPaster.swift` | when Screen Sharing is frontmost, use upstream's Remote Desktop Typing instead of the selected paste method | a clipboard paste in Screen Sharing pastes the remote Mac's clipboard; upstream only offers remote typing as a global setting |
| `VoiceInk/Features/ModelLibrary/Models/TranscriptionModelRegistry.swift`, `VoiceInk/Features/ModelLibrary/State/FluidAudioModelManager.swift` | adds Fluid Speech Mini (`fluid-speech-mini`), downloaded from `FluidVoice-Labs/fluid-speech-mini-coreml` at a pinned revision, with `JointDecision.mlmodelc` saved as `JointDecisionv3.mlmodelc`; it takes FluidAudio's `.redux` version slot, which VoiceInk does not offer, so it gets its own folder (`FluidAudio/Models/parakeet-redux`) and model cache | a Parakeet V3 drop-in that matches Ultra's accuracy at a fifth of the size and holds up better with other voices in the room; FluidAudio has no repo entry for it. Drop this when FluidAudio or upstream adds it, or if Ultra stays the better choice |
| `VoiceInk/Features/ModelLibrary/Models/TranscriptionModelRegistry.swift`, `VoiceInk/Features/ModelLibrary/State/FluidAudioModelManager.swift` | adds Fluid Speech Pro (`fluid-speech-pro`), downloaded the same way as Mini from `FluidVoice-Labs/fluid-speech-pro-coreml` at a pinned revision; it takes FluidAudio's `.phonon2` slot, which VoiceInk does not offer (folder `FluidAudio/Models/phonon-2`) | FluidVoice's 25-language Parakeet V3 model, tuned for noisy rooms; beat Mini on background-vocal rejection at the same speed in `docs/evals/2026-12-v230-models-and-prompts.md` and is now the daily default |
| `VoiceInk/Features/Onboarding/State/OnboardingCoordinator.swift`, `.../Components/TranscriptionModelDownloadCard.swift`, `.../Components/OnboardingTranscriptionSetupCard.swift` | onboarding downloads Fluid Speech Mini instead of Parakeet Ultra, and its text names Mini and says English | Mini is the recommended model and runs well on Macs with less memory |
| `VoiceInk/Features/Recording/Views/NotchRecorderView.swift` | notch pill springs: expand `response` 0.42 → 0.25, collapse 0.45 → 0.28; content fade-in delay 0.09 → 0.03 s | the notch opens and closes about 40% faster |
| `VoiceInk/Infrastructure/Persistence/AppDirectories.swift` | Debug builds with `LOCAL_BUILD` keep their data in `com.prakashjoshipax.VoiceInk` | upstream moves Debug data to `com.prakashjoshipax.VoiceInk.dev`; the fork's installed app is a Debug build, so it would open with an empty history and Dictionary |
| `VoiceInk/App/Updates/UpdaterViewModel.swift` | under `#if LOCAL_BUILD`, automatic update checks stay off; manual checks still work | fork builds update by rebuilding, and upstream's feed offers the paid app |
| `VoiceInk/App/Lifecycle/AppDelegate.swift`, `VoiceInk/App/VoiceInk.swift`, `VoiceInk/Info.plist` | registers the `voiceink://` URL scheme; under `#if LOCAL_BUILD`, `voiceink://toggle` posts `.toggleRecorderPanel` (for mouse utilities via `open -g` without stealing focus), and `voiceink://dictionary/export?path=…` and `voiceink://dictionary/import?mode=merge\|replace&path=…` run the Dictionary panel's own export and import code on the running app's store and write the outcome to `<path>.result.json`. Export overwrites only a file that is already a Dictionary file | lets mouse remappers toggle recording without giving up a keyboard shortcut, and lets `maela-ios/scripts/dictionary-sync` keep Maela and VoiceInk in step with no file panel and without touching `dictionary.store` directly |
| `VoiceInk/Features/Modes/State/ModeConfig.swift`, `.../State/ModeConfigDraft.swift`, `.../State/ModeRuntimeConfiguration.swift`, `.../Views/ModeConfigFormView.swift`, `VoiceInk/Features/Recording/Workflows/TranscriptionPipeline.swift` | two per-Mode switches under Transcription Formatting, Lowercase and Drop trailing period, both off by default. `DictationFormatting.prepareForAI` runs once on every dictation (stutters, compound vocabulary spellings, non-GBP `£` weights, clock times and numeric slashes, protecting both Dictionary terms and Word Replacement targets). On the AI-enhanced path, `DictationFormatting.finalize(beforeAI:)` restores Dictionary casing/spellings and applies Lowercase / Drop trailing period after AI cleanup. When AI is off, skipped, or failed, `completeOffline` + `finalize` adds spoken punctuation, spoken numbers, and a second clock/slash pass. History stores the text that was delivered. Assistant follow-ups are untouched | deterministic offline formatting in exact stage parity with Maela via `tysszl/dictation-formatting` (`0.2.1`), instant and independent of prompts |

Fork edits are marked `// Fork tuning:` or gated by `#if LOCAL_BUILD`. Add no fork-only Swift files to the app target; offline formatting comes from the pinned remote MIT SwiftPM package `https://github.com/tysszl/dictation-formatting.git` (`0.2.1`).

## Fork-only files

- `AGENTS.md`, `docs/fork-changes.md`; `README.md` adds a personal-fork note
- `docs/recommended-setup.md`: the models, providers and cleanup prompt the fork recommends, linked from the README note
- `Fork.xcconfig`, `Fork.local.xcconfig.example`
- `VoiceInk.xcodeproj/project.pbxproj` adds the pinned remote SwiftPM package `tysszl/dictation-formatting` (`0.2.1`, MIT, zero external deps) for offline formatting and Lowercase / Drop trailing period in parity with Maela
- `scripts/deploy-local.sh`: Debug build, install to `/Applications`, open
- `scripts/build-signed.sh`, `scripts/local.env.example`, `scripts/dmg-assets/`: Developer ID-signed, notarized, universal DMG
- `evals/cleanup-prompt/`, `docs/evals/`: the cleanup prompt eval and its reports
- `docs/reviews/`: reviews of other dictation apps for ideas worth adopting
- `.gitignore`: ignores `Fork.local.xcconfig`, `scripts/local.env`, `LOCAL.md`, `__pycache__/`

## Merging upstream

```bash
git fetch upstream --tags
git log --oneline main..upstream/main
git merge <release commit>     # the release commit on upstream/main
```

Merge the commit on `upstream/main` that finishes the release ("Release version X", or the release notes and appcast commit as in v2.30). Check the tag before using it: upstream has tagged the commit before it (v2.25) and a commit off `main` (v2.22, whose diagnostics commits `main` never got). Merging from an off-`main` base conflicts in files the fork never touched; make those match upstream and delete files only the old base added.

Expect conflicts in `project.pbxproj` in the app target's Debug and Release build settings. When they tangle, start from upstream's file and re-apply the fork's Debug and Release blocks and the `Fork.xcconfig` reference.

- Keep ours: the base configuration reference to `Fork.xcconfig`; no `PRODUCT_BUNDLE_IDENTIFIER` or `DEVELOPMENT_TEAM` lines in the app target; `LOCAL_BUILD`; `VoiceInk.local.entitlements`; `ENABLE_APP_SANDBOX = NO`; in Debug, `PRODUCT_NAME = "$(TARGET_NAME)"` and `INFOPLIST_KEY_CFBundleDisplayName = VoiceInk` (the display-name line merges without a conflict, so check it).
- Keep ours: the `DictationFormatting` entries (remote package reference to `tysszl/dictation-formatting`, product dependency, Frameworks build file).
- Take theirs: `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`, everything else.
- Check new `#if DEBUG` code: the installed fork app is a Debug build, so upstream's dev-only behavior reaches it.
- Check upstream changes to `PhoneticVocabularyMatcher.swift`, `VocabularyPhonetics.swift`, or `EnglishLexicon.swift`, and flag them to `maela-ios` so its phonetic matcher stays in sync.
- When upstream moves source folders, Git carries the Swift edits across; update the paths in this file.

Verify:

```bash
rg -n "baseConfigurationReference|CODE_SIGN_ENTITLEMENTS|DEVELOPMENT_TEAM|ENABLE_APP_SANDBOX|PRODUCT_BUNDLE_IDENTIFIER|PRODUCT_NAME|CFBundleDisplayName|SWIFT_ACTIVE_COMPILATION_CONDITIONS" VoiceInk.xcodeproj/project.pbxproj
git diff <merged upstream ref> --stat -- '*.swift'   # expect: AppDirectories, UpdaterViewModel, AppDelegate, VoiceInk, NotchRecorderView, CursorPaster, FluidAudioModelManager, TranscriptionModelRegistry, OnboardingCoordinator, TranscriptionModelDownloadCard, OnboardingTranscriptionSetupCard, ModeConfig, ModeConfigDraft, ModeRuntimeConfiguration, ModeConfigFormView, TranscriptionPipeline, and the fork-only make-dmg-background
git diff --check
./scripts/deploy-local.sh --build --open
```

Then update "Last synced" above and commit the merge with this file.
