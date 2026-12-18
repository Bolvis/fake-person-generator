# Fake Person Generator

A small Flutter desktop app (macOS, Windows, Linux) for generating safe test data: a fake person (name, birth date, email, phone, national ID number) and IBANs. Every field has a copy button.

```sh
flutter run -d macos      # or windows / linux
flutter test
```

## Safety badges

| Badge | Meaning |
|---|---|
| **Reserved** | From a range officially reserved for fiction or examples (emails on `example.com/.net/.org`; phones in SE, FR and UK). |
| **Test range** | From a range reserved for test identities (FI HETU individual number 900–999; NO synthetic fødselsnummer with month + 80). |
| **Format only** | Valid format and checksum only, so it could match a real value. Use only in test systems. |

IBANs pass the MOD-97 check and the national check digits where a country has them. The account numbers are random.

## Countries

FI, SE, NO, EE, PL, DE, NL, FR, ES, GB. Each country lives in `lib/data/countries.dart`, with its generators in `ssn.dart`, `phone.dart` and `iban.dart`.
