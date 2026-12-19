# Development

Fake Person Generator is a Flutter app for desktop (macOS, Windows, Linux) and the web. Coding rules, project structure and the checks to run before a change is done are in [AGENTS.md](../AGENTS.md).

## Running from source

```sh
flutter run -d macos      # or windows / linux
flutter run -d chrome --web-port=5055
```

## Tests

```sh
dart format .
flutter analyze
flutter test
flutter test --platform chrome test/web_storage_test.dart   # web storage
```

## Storage

Saved presets are stored in `presets.json`, and the visible fields in `settings.json`, in the app's Application Support folder on desktop. On the web both go in the browser's `localStorage`. The visible fields are not part of a preset.

`localStorage` belongs to one origin, port included, so run Chrome with a fixed `--web-port` (the VS Code launch configuration does this). Plain `flutter run -d chrome` picks a new port each time, and saved presets and settings seem to vanish. Flutter's Chrome also uses a throwaway profile: its storage is kept in `.dart_tool/chrome-device` only when that Chrome window closes normally.

## Adding a country

Add the country in `lib/data/countries.dart` and its generators in `ssn.dart`, `phone.dart` and `iban.dart`, with tests. Then update the countries table in the [README](../README.md), including the safety badge for each value.

Generated IBANs pass the MOD-97 check and the national check digits where a country has them. ID numbers pass their national checksums.
