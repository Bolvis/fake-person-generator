# AGENTS.md

Rules for AI agents (and people) working on Fake Person Generator, a Flutter app for desktop (macOS, Windows, Linux) and the web that generates safe fake test data. See [README.md](README.md) for what the app does and [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) for how to run it.

## Core rules

1. **Keep the UI compact.** This is a small utility, and users should see everything at a glance.
   - Prefer dense layouts: tight padding, small gaps, and one row where one row fits.
   - Merge related fields instead of adding new rows. For example, phone and IBAN are each a single copyable field.
   - Do not add big headers, banners, cards inside cards, or extra explanation text. Use tooltips for details.
   - Before adding a new control, check whether an existing one can do the job.
   - Check new UI at a small window size. It must not overflow or need scrolling for the main content.
2. **Keep the UI still.** Interacting with a control must not move other controls.
   - A state change (selected, hovered, copied, loading) must not change a widget's size. For example, preset chips show selection by colour, not by an added check mark.
   - Pin controls that users reach for repeatedly (Regenerate, Visible fields, Generate) so they stay in place when content around them grows or wraps.
   - Cover layout stability with a widget test that compares positions before and after the interaction.
3. **Use Conventional Commits** for every commit message: `<type>(<optional scope>): <summary>`.
   - Types: `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `style`, `chore`, `build`, `ci`.
   - Summary: imperative mood, lower case, no full stop, at most about 72 characters. Example: `feat(iban): copy IBAN without whitespace`.
   - Scopes used in this project: `ui`, `person`, `iban`, `phone`, `ssn`, `presets`, `web`, `countries`.
   - Mark breaking changes with `!` (`feat!: ...`) and a `BREAKING CHANGE:` footer.
   - Keep each commit to one logical change.

## Project structure

- `lib/core/`: models, checksums, random helpers and preset storage. No Flutter widgets here.
- `lib/data/`: country definitions (`countries.dart`) and generators (`person`, `ssn`, `phone`, `iban`). These are pure Dart and must not depend on `lib/ui/`.
- `lib/ui/`: widgets.
- Platform-specific code goes behind conditional imports, as in `preset_storage.dart` → `_io.dart` / `_web.dart`. Do not import `dart:io` or `package:web` directly anywhere else.
- To add a country, add it in `countries.dart` and its generators in `ssn.dart`, `phone.dart` and `iban.dart`. Then update the countries table and its safety badges in the README.

## Data safety

- Generated data must never belong to a real person. Prefer ranges that are reserved for fiction or testing. When only a valid format is possible, label it with the right safety badge (**Reserved**, **Test range**, **Format only**).
- Identifiers must pass their real checksums (MOD-97 for IBANs, national check digits, SSN checksums). Cover each new generator with tests.

## Dart and Flutter style

Based on the [Flutter AI rules guidance](https://docs.flutter.dev/ai/get-started).

- Follow [Effective Dart](https://dart.dev/effective-dart). Use `PascalCase` for types, `camelCase` for members, `snake_case` for files. Keep lines to 80 characters.
- Write concise, declarative, readable code. Prefer composition over inheritance and immutable data (`final` fields, `const` constructors).
- Use sound null safety. Avoid `!` unless a value is guaranteed non-null.
- Use modern Dart where it makes code clearer: records, patterns, `switch` expressions, and arrow functions for one-liners.
- Use `async`/`await` with proper error handling. Never swallow exceptions silently.
- Prefer small private widget classes over helper methods that return widgets. Use `const` constructors wherever possible.
- Keep `build()` methods free of expensive work.
- State management: use built-in tools (`setState`, `ValueNotifier`, `ChangeNotifier`). Do not add third-party state packages unless asked.
- Theming: use `Theme.of(context)` and the `ColorScheme`, not hard-coded colors. Light and dark themes must both work.
- Accessibility: give icon-only buttons a tooltip or semantic label. Keep touch targets and contrast usable, even in the compact layout.
- Write `///` doc comments for public APIs, explaining *why* rather than *what*. Skip comments that only repeat the code.
- Use `dart:developer` `log` instead of `print`.

## Dependencies

- Keep dependencies few. Add one only when it saves real effort, and use `flutter pub add <package>` (or `flutter pub add dev:<package>`).
- Every package must support all target platforms: desktop and web.

## Workflow and verification

Run these before you consider a change done, and fix everything they report:

```sh
dart format .
flutter analyze
flutter test
flutter test --platform chrome test/web_storage_test.dart   # when touching web or storage code
```

- Add or update tests with every behavior change: unit tests for `lib/core` and `lib/data`, widget tests for UI.
- After editing widgets in a running app, use hot reload to check the result.
- GitHub Actions workflows run only when started by hand. Use `workflow_dispatch` (with inputs where a run needs parameters, such as a release tag) and never add automatic triggers such as `push`, `pull_request`, `release` or `schedule`.
- If the Dart and Flutter MCP server (`dart mcp-server`) is available, prefer its tools for analysis, symbol lookup, running tests, formatting and pub.dev searches.
- Commit only when asked, and only with Conventional Commit messages (see Core rules).
- Keep the README and `docs/` in sync when user-visible behavior, countries, safety badges or the release process change.
