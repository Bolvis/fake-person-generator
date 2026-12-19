# Building releases

Release packages are uploaded to [GitHub Releases](https://github.com/Bolvis/fake-person-generator/releases). See [INSTALL.md](INSTALL.md) for what each file is.

| Platform | Command | Output | Requirements |
|---|---|---|---|
| Windows | `powershell -ExecutionPolicy Bypass -File tool/release_windows.ps1` | `-setup.exe` installer and `-portable.zip`, both with the Visual C++ runtime | Windows, [Inno Setup 6](https://jrsoftware.org/isinfo.php) |
| macOS | `tool/release_macos.sh` | styled `.dmg` (unsigned) | a Mac |
| Linux | `tool/release_linux.sh` | `.deb` and `.rpm` | Ubuntu 26.04, [nfpm](https://nfpm.goreleaser.com/) |
| Web | `flutter build web --wasm --release` | `build/web`, zip it as `-web.zip` | — |

Build the Linux packages on Ubuntu 26.04: they need at least the build machine's glibc, and Fedora 45 is newer.

## Web app on GitHub Pages

The [online version](https://bolvis.github.io/fake-person-generator/) is published by the **Deploy web app** workflow ([`.github/workflows/pages.yml`](../.github/workflows/pages.yml)). Run it by hand from the Actions tab. It runs the tests, builds the web app for WebAssembly and deploys it to GitHub Pages.
