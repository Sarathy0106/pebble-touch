---
description: Build and verify PebbleTouch after each implementation phase
---

# Build and Verify Workflow

After each phase:

1. **Build with `xcodebuild` and confirm zero warnings.**
   Run `xcodebuild -project PebbleTouch.xcodeproj -scheme PebbleTouch -configuration Debug build` (or with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES` / inspecting output) and verify the build succeeds with 0 warnings.
2. **Run unit tests and report results.**
   Run `xcodebuild -project PebbleTouch.xcodeproj -scheme PebbleTouch -configuration Debug test` and report exact pass/fail counts and test names observed.
3. **Describe manual trackpad verification.**
   Provide exact steps for the user to manually test on their MacBook Force Touch trackpad and describe what they should expect to feel.
4. **State assumptions and unverified items.**
   Explicitly list any assumptions made and anything that could not be verified programmatically (e.g., physical haptic feel on the trackpad cannot be verified without human hands).
