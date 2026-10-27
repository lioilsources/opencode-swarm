---
name: release-mobile
description: Mobile release checklist for Flutter apps — version bump in pubspec, changelog, build flavors, flutter build appbundle/ipa, store metadata, no secrets in the repo. Use ONLY when the task asks to prepare a release or store build.
---
# Mobile release checklist (Flutter)

1. **Version**: bump `version: X.Y.Z+BUILD` in `pubspec.yaml` (semver for X.Y.Z, BUILD strictly increasing).
2. **Changelog**: add a section to `CHANGELOG.md` (user-facing wording, newest first).
3. **Checks**: `dart analyze`, `flutter test`, and the app-specific smoke test if present.
4. **Builds** (only on a machine with the SDKs; never in CI secrets-less sandboxes):
   - Android: `flutter build appbundle --release [--flavor prod]` → `build/app/outputs/bundle/`.
   - iOS: `flutter build ipa --release --export-options-plist=ios/ExportOptions.plist`.
5. **Store metadata**: texts/screenshots live in `fastlane/metadata/` (or `store/`); keep CZ + EN in sync.
6. **Secrets**: keystores, `key.properties`, App Store Connect keys and `.env` are never committed — check `git status` before finishing.
7. Report: new version, changelog entry, commands run and their results. Do not upload to stores unless explicitly told.
