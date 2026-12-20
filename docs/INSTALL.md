# Installing Fake Person Generator

The quickest way to try the app is the [web version](https://bolvis.github.io/fake-person-generator/), which needs no installation.

To install it, download the file for your system from [GitHub Releases](https://github.com/Bolvis/fake-person-generator/releases).

## Windows

- **`-setup.exe`**: an installer. It installs for your user only, so it does not need admin rights.
- **`-portable.zip`**: unzip it anywhere and run `fake_person_generator.exe`.

Both include the Visual C++ runtime.

## macOS

Download the `.dmg`, open it and drag the app onto **Applications**.

The app is not signed, so macOS blocks it the first time. Right-click the app and choose **Open**, then confirm.

## Linux

Install from [Flathub](https://flathub.org/apps/io.github.bolvis.fake_person_generator.FakePersonGenerator):

```sh
flatpak install flathub io.github.bolvis.fake_person_generator.FakePersonGenerator
```

## Web (self-hosted)

The `-web.zip` contains the web app, built for WebAssembly with a JavaScript fallback. Unzip it and serve the folder over HTTP, for example:

```sh
python -m http.server
```

Browsers will not load it straight from a `file://` path.

## Where your settings are kept

Saved presets and the choice of visible fields are kept across restarts:

- **Desktop:** `presets.json` and `settings.json` in the app's Application Support folder. On Linux (Flatpak) that is `~/.var/app/io.github.bolvis.fake_person_generator.FakePersonGenerator/data/io.github.bolvis.fake_person_generator.FakePersonGenerator/`.
- **Web:** the browser's `localStorage`, for the site you opened the app on.
