# VoiceInk fork

Fork of [Beingpax/VoiceInk](https://github.com/Beingpax/VoiceInk) (GPL v3), a macOS dictation app, built for daily use with `LOCAL_BUILD`. Based on upstream v2.30 @ baf4556c.

If `LOCAL.md` exists, read it: it holds this machine's dictation setup, signing values, and credential notes, and is gitignored.

## Rules

- Keep the diff from upstream small; document major fork changes in `docs/fork-changes.md`.
- Prefer settings, docs, and small diffs over new fork-only Swift files. Edit upstream Swift only for a verified win, marking the edit `// Fork tuning:` or gating it with `#if LOCAL_BUILD`.
- **Shared offline formatting:** Deterministic offline formatting (clock times, spoken numbers, numeric slashes, stutters, compound vocabulary spellings, spoken punctuation, lowercase, trailing period) lives in [`tysszl/dictation-formatting`](https://github.com/tysszl/dictation-formatting) (public MIT, pinned in `VoiceInk.xcodeproj/project.pbxproj`, local checkout `~/claude-projects/dictation-formatting`). Make formatting changes there so every win compounds across VoiceInk and sibling dictation apps: edit, run `swift test`, tag `vX.Y.Z`, push, then bump the pin in each consuming app.
- Do not delete unused upstream code (providers, licensing, Sparkle, announcements): it is harmless or disabled by `LOCAL_BUILD`, and deletions conflict on upstream merges.
- This fork is public on GitHub: personal prompts, dictations, Dictionary words and names stay in `LOCAL.md` or `~/.local/state/`, never in tracked files.
- Machine-specific build config (gitignored; copy the `.example` files): bundle ID and team in `Fork.local.xcconfig`; Apple ID, Developer ID identity, and notary profile in `scripts/local.env`.

## Build and deploy

```bash
./scripts/deploy-local.sh --build --open
```

This builds Debug with `LocalBuild.xcconfig`, signs it with the installed Apple Development identity (ad-hoc if none), moves the installed app to Trash, installs to `/Applications/VoiceInk.app`, and opens it. `--open` alone deploys the existing Xcode Debug build.

- The script refuses to deploy while VoiceInk is running. Quit it first: `osascript -e 'tell application "VoiceInk" to quit'`, wait until `pgrep -x VoiceInk` prints nothing, then deploy.
- Keychain access to stored API keys is keyed to the code signature. If "allow keychain access" prompts appear after a deploy, check that `codesign -dr - /Applications/VoiceInk.app` shows an identity-based requirement, not a `cdhash`.
- After a deploy, confirm Accessibility is still granted to VoiceInk (System Settings, Privacy & Security, Accessibility); macOS sometimes asks again after the binary changes.
- VoiceInk Refine needs Apple's Metal Toolchain. On a new Xcode, run `xcodebuild -downloadComponent MetalToolchain` once.

For a build to install on another Mac (Developer ID-signed, notarized, universal DMG): `./scripts/build-signed.sh`, output in `build/releases/`. It needs the Developer ID Application certificate, a notarytool keychain profile, `dmgbuild` (`python3 -m pip install --user dmgbuild`), and `scripts/local.env`.

## Upstream merges

Follow "Merging upstream" in `docs/fork-changes.md`. After the build runs and the app opens, update the "Based on upstream" line above and "Last synced" in `docs/fork-changes.md`, then commit.

## Shipping

Push to the fork, not upstream. Local `main` may track `upstream/main`, so push explicitly:

```bash
git push origin main
```
