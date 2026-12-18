# Fake Person Generator

A small Flutter app for desktop (macOS, Windows, Linux) and the web that generates safe test data: a fake person (name, birth date, email, phone, national ID number) and IBANs. Every field has a copy button, and ⌘/Ctrl+G regenerates everything.

```sh
flutter run -d macos      # or windows / linux
flutter run -d chrome --web-port=5055
flutter test
flutter test --platform chrome test/web_storage_test.dart
```

## Presets and visible fields

The ⚙ (tune) button next to **Regenerate all** chooses which fields are shown. Hidden fields are also left out of "Copy all person fields", and a section whose fields are all hidden disappears. This choice is kept across restarts but is not part of a preset.

Saved presets are stored in `presets.json`, and the visible fields in `settings.json`, in the app's Application Support folder on desktop. On the web both go in the browser's `localStorage`.

`localStorage` belongs to one origin, port included, so run Chrome with a fixed `--web-port` (the VS Code launch configuration does this). Plain `flutter run -d chrome` picks a new port each time, and saved presets and settings seem to vanish. Flutter's Chrome also uses a throwaway profile: its storage is kept in `.dart_tool/chrome-device` only when that Chrome window closes normally.

## Safety badges

| Badge | Meaning |
|---|---|
| **Reserved** | From a range officially reserved for fiction or examples (emails on `example.com/.net/.org`; phones in SE, FR and UK). |
| **Test range** | From a range reserved for test identities (FI HETU individual number 900–999; NO synthetic fødselsnummer with month + 80). |
| **Format only** | Valid format and checksum only, so it could match a real value (other phones and ID numbers, and every IBAN). Use only in test systems. |

IBANs pass the MOD-97 check and the national check digits where a country has them. The account numbers are random, so an IBAN could belong to a real account. Hover over a badge for details.

## Countries

FI, SE, NO, EE, PL, DE, NL, FR, ES, GB. Each country lives in `lib/data/countries.dart`, with its generators in `ssn.dart`, `phone.dart` and `iban.dart`.
