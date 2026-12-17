# PebbleTouch Engineering Rules

- **No hardcoding.** Numbers, texts, weights, and keys live in profiles (`profiles.json`), a constants/strings file, or the typed settings model.
- **Minimal code.** Use the built-in platform APIs before writing custom code. Delete dead code. No commented-out blocks. No speculative abstractions or placeholder TODOs.
- **Clean architecture.** Single responsibility, protocols at boundaries, dependency injection, no massive views, no business logic inside SwiftUI views beyond presentation.
- **Small files**, with names matching their contents.
- **Typed everywhere.** No stringly-typed settings keys scattered around.
- **Errors handled explicitly.** No force-unwraps (`!`), no `try!`.
- **Comments explain why, not what.**
- **Propose before large changes.** Anything beyond the approved plan needs user approval first.
- **Never silently expand scope.**
