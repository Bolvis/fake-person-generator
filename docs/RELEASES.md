# Building releases

Release packages are uploaded to [GitHub Releases](https://github.com/Bolvis/fake-person-generator/releases). See [INSTALL.md](INSTALL.md) for what each file is.

| Platform | Command | Output | Requirements |
|---|---|---|---|
| Windows | `powershell -ExecutionPolicy Bypass -File tool/release_windows.ps1` | `-setup.exe` installer and `-portable.zip`, both with the Visual C++ runtime | Windows, [Inno Setup 6](https://jrsoftware.org/isinfo.php) |
| macOS | `tool/release_macos.sh` | styled `.dmg` (unsigned) | a Mac |
| Linux | `tool/release_linux.sh` | `.deb`, `.rpm`, `-linux-x86_64.tar.gz` and the Flatpak manifest | Ubuntu 26.04, [nfpm](https://nfpm.goreleaser.com/) |
| Web | `flutter build web --wasm --release` | `build/web`, zip it as `-web.zip` | — |

Build the Linux packages on Ubuntu 26.04: they need at least the build machine's glibc, and Fedora 45 is newer. The Flatpak runs the tarball on the `org.freedesktop.Platform` 26.08 runtime, so its glibc (2.44) is the upper limit for the build machine.

Before a Linux release, add a `<release version="…" date="…"/>` entry to [`linux/packaging/app.metainfo.xml`](../linux/packaging/app.metainfo.xml). The script stops if the version in `pubspec.yaml` has none. Flathub and software centres show this list as the release history.

## Flathub

The Flatpak (app ID `io.github.bolvis.fake_person_generator.FakePersonGenerator`) repackages the `-linux-x86_64.tar.gz` from the GitHub release. Flathub builds offline, so it cannot run `flutter pub get`. The ID has five parts on purpose: Flathub checks that `io.github.<user>.<repo>` matches a real repository, turning `_` back into `-`.

`tool/release_linux.sh` writes two manifests from [`linux/packaging/flatpak.yml`](../linux/packaging/flatpak.yml):

- `build/flatpak/<app id>.yml` uses the local tarball. Use it to test before uploading:

  ```sh
  flatpak install --user flathub org.flatpak.Builder
  cd build/flatpak
  flatpak run org.flatpak.Builder --user --install --force-clean --repo=repo \
    --install-deps-from=flathub build-dir io.github.bolvis.fake_person_generator.FakePersonGenerator.yml
  flatpak run io.github.bolvis.fake_person_generator.FakePersonGenerator
  flatpak run --command=flatpak-builder-lint org.flatpak.Builder \
    manifest io.github.bolvis.fake_person_generator.FakePersonGenerator.yml
  ```

- `build/release/<app id>.yml` downloads the tarball from the GitHub release and pins its sha256. Upload the tarball to the release first, then copy this file and `build/release/flathub.json` into the Flathub repository.

Only x86_64 is built for now (`flathub.json`), because Flutter cannot build the arm64 bundle on an x86_64 machine without an arm64 sysroot.

**First submission:** fork [flathub/flathub](https://github.com/flathub/flathub), branch from `new-pr`, add the manifest and `flathub.json`, and open a pull request against `new-pr`. After review, Flathub creates the repository `flathub/io.github.bolvis.fake_person_generator.FakePersonGenerator`.

**Updates:** open a pull request in that repository with the new manifest (new tarball URL and sha256).

## Web app on GitHub Pages

The [online version](https://bolvis.github.io/fake-person-generator/) is published by the **Deploy web app** workflow ([`.github/workflows/pages.yml`](../.github/workflows/pages.yml)). Run it by hand from the Actions tab. It runs the tests, builds the web app for WebAssembly and deploys it to GitHub Pages.
