<p align="center">
  <img src="assets/icon/app_icon.png" alt="Fake Person Generator icon" width="96">
</p>

<h1 align="center">Fake Person Generator</h1>

<p align="center">
  Safe, realistic fake people and IBANs for testing, in one click.<br>
  <a href="https://bolvis.github.io/fake-person-generator/"><b>Try it in your browser</b></a>
  ·
  <a href="https://github.com/Bolvis/fake-person-generator/releases"><b>Download</b></a>
</p>

![Fake Person Generator showing a generated Finnish person and IBAN](docs/screenshot.png)

Fake Person Generator is a small app for Windows, macOS, Linux and the web. It creates test data that looks real and passes real validation: a name, birth date, email, phone number and national ID number, plus a bank account number (IBAN). Each value is labelled with how safe it is to use.

## How to use it

1. **Pick a country** and, if you like, a gender and an age range.
2. Click **Generate**, or press **Ctrl+G** (**⌘G** on a Mac) to regenerate everything at once.
3. Click the **copy** button next to any value to put it on the clipboard.
4. Check the **safety badge** next to a value before you use it (see below).

You can also:

- **Save a preset** to keep a combination of country, gender and age you use often.
- Use the **⚙ button** in the top right to choose which fields are shown.

## Safety badges

The data is made up, but some numbers could still match a real person or account by chance. Every value carries a badge that tells you how safe it is.

| Badge | What it means |
|---|---|
| 🟢 **Reserved** | Taken from a range officially set aside for examples and fiction, so it never belongs to anyone. All emails use `example.com`, `example.net` or `example.org`. |
| 🔵 **Test range** | Taken from a range set aside for test identities, so it is not given to real people. |
| 🟠 **Format only** | Correctly formed and passes its check digits, but could match a real value. Use it only in test systems. |

Hover over a badge in the app for details.

## Supported countries

| Country | National ID | Phone | ID number | IBAN |
|---|---|---|---|---|
| 🇫🇮 Finland | HETU | 🟠 Format only | 🔵 Test range | 🟠 Format only |
| 🇸🇪 Sweden | Personnummer | 🟢 Reserved | 🟠 Format only | 🟠 Format only |
| 🇳🇴 Norway | Fødselsnummer | 🟠 Format only | 🔵 Test range | 🟠 Format only |
| 🇪🇪 Estonia | Isikukood | 🟠 Format only | 🟠 Format only | 🟠 Format only |
| 🇵🇱 Poland | PESEL | 🟠 Format only | 🟠 Format only | 🟠 Format only |
| 🇩🇪 Germany | Sozialversicherungsnummer | 🟠 Format only | 🟠 Format only | 🟠 Format only |
| 🇳🇱 Netherlands | BSN | 🟠 Format only | 🟠 Format only | 🟠 Format only |
| 🇫🇷 France | NIR | 🟢 Reserved | 🟠 Format only | 🟠 Format only |
| 🇪🇸 Spain | DNI | 🟠 Format only | 🟠 Format only | 🟠 Format only |
| 🇬🇧 United Kingdom | National Insurance number | 🟢 Reserved | 🟠 Format only | 🟠 Format only |

## More information

- [Installing the app](docs/INSTALL.md): downloads for each platform and first-run tips.
- [Development](docs/DEVELOPMENT.md): running from source, tests and where data is stored.
- [Releases](docs/RELEASES.md): building release packages and deploying the web app.
- [AGENTS.md](AGENTS.md): coding rules for contributors and AI agents.

## License

[MIT](LICENSE)
