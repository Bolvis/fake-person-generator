# Building releases

Release packages are uploaded to [GitHub Releases](https://github.com/Bolvis/fake-person-generator/releases). See [INSTALL.md](INSTALL.md) for what each file is.

| Platform | Command | Output | Requirements |
|---|---|---|---|
| Windows | `powershell -ExecutionPolicy Bypass -File tool/release_windows.ps1` | `-setup.exe` installer and `-portable.zip`, both with the Visual C++ runtime | Windows, [Inno Setup 6](https://jrsoftware.org/isinfo.php) |
| macOS | `tool/release_macos.sh` | styled `.dmg` (unsigned) | a Mac |
| Linux | **Linux release** workflow, or `tool/release_linux.sh` | `-linux-x86_64.tar.gz`, `-linux-aarch64.tar.gz` and the Flatpak manifest | glibc 2.44 or older (see below) |
| Web | `flutter build web --wasm --release` | `build/web`, zip it as `-web.zip` | — |

Linux ships only as a Flatpak. It runs the tarball on the `org.freedesktop.Platform` 26.08 runtime, so the build machine's glibc must not be newer than the runtime's (2.44), for example Ubuntu 26.04 or Fedora 45.

Before a Linux release, add a `<release version="…" date="…"/>` entry to [`linux/packaging/app.metainfo.xml`](../linux/packaging/app.metainfo.xml). The script stops if the version in `pubspec.yaml` has none. Flathub shows this list as the release history.

## Flathub

The Flatpak (app ID `io.github.bolvis.fake_person_generator.FakePersonGenerator`) repackages the `-linux-<cpu>.tar.gz` from the GitHub release. Flathub builds offline, so it cannot run `flutter pub get`. The ID has five parts on purpose: Flathub checks that `io.github.<user>.<repo>` matches a real repository, turning `_` back into `-`.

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

- `build/release/<app id>.yml` downloads the tarballs from the GitHub release and pins their sha256. Use the copy the workflow attaches to the release, which has both CPUs, and put it in the Flathub repository.

The **Linux release** workflow ([`.github/workflows/linux-release.yml`](../.github/workflows/linux-release.yml)) builds both tarballs, x86_64 on `ubuntu-24.04` and aarch64 on `ubuntu-24.04-arm`, because Flutter cannot build the arm64 app on an x86_64 machine without an arm64 sysroot. It then writes the manifest with one source per CPU. Like every workflow here, it runs only when started by hand from the Actions tab. Give it a release tag (for example `v1.0.2`, matching `pubspec.yaml`) to build that tag and attach the tarballs and manifest to its release. Publish the release first. Without a tag, it keeps them as workflow artifacts only. Keep `FLUTTER_VERSION` in the workflow in step with your local Flutter.

Locally, `tool/release_linux.sh` builds only your machine's tarball and warns that the other CPU is missing; that is enough for testing. `tool/release_linux.sh --manifest` writes the manifests from the tarballs already in `build/release`.

**First submission:** fork [flathub/flathub](https://github.com/flathub/flathub), branch from `new-pr`, add the manifest, and open a pull request against `new-pr`. After review, Flathub creates the repository `flathub/io.github.bolvis.fake_person_generator.FakePersonGenerator`.

**Updates:** open a pull request in that repository with the new manifest (new tarball URL and sha256).

## Web app on GitHub Pages

The [online version](https://bolvis.github.io/fake-person-generator/) is published by the **Deploy web app** workflow ([`.github/workflows/pages.yml`](../.github/workflows/pages.yml)). Run it by hand from the Actions tab. It runs the tests, builds the web app for WebAssembly and deploys it to GitHub Pages.
