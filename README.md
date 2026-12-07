# Pr0j3ct W1ng3

Pr0j3ct W1ng3 — visual demo iOS app (SwiftUI) in a jailbreak-style UI.

> This project is a visual/demo UI only. It does not perform a real jailbreak.

## What's inside
- `W1ng3/` — SwiftUI source code
- `project.yml` — XcodeGen project spec
- `.github/workflows/build.yml` — GitHub Actions workflow that builds an unsigned `.ipa`

## Build on GitHub Actions
1. Create an empty GitHub repository.
2. Upload the contents of this folder to the repository root.
3. Open the **Actions** tab and run **Build Pr0j3ct W1ng3 IPA** (or push to `main`).
4. Download the `Pr0j3ct-W1ng3-unsigned-ipa` artifact.

## Notes
- The workflow builds with code signing disabled and packages an unsigned IPA.
- You can sign the IPA yourself after download.
- Target: iOS 16.0+ (iPhone).
- Product name: **Pr0j3ct W1ng3**.
