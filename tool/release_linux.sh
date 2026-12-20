#!/usr/bin/env bash
# Builds the Linux release: a .tar.gz that the Flatpak repackages, and the
# Flatpak manifest for it, ready for the Flathub repository.
# Usage: tool/release_linux.sh
# The tarball runs on the org.freedesktop.Platform runtime, so the build
# machine's glibc must not be newer than the runtime's.
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(sed -nE 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/p' pubspec.yaml)
app_id=$(sed -nE 's/^set\(APPLICATION_ID "([^"]+)"\)/\1/p' linux/CMakeLists.txt)
out='build/release'

grep -q "<release version=\"$version\"" linux/packaging/app.metainfo.xml || {
  echo "Add a <release> entry for $version to linux/packaging/app.metainfo.xml" >&2
  exit 1
}

flutter build linux --release

stage='build/linux/packaging'
mkdir -p "$stage"
fill() {
  sed -e "s|@VERSION@|$version|g" -e "s|@APP_ID@|$app_id|g" \
    "$1" >"$stage/$(basename "$1")"
}
fill linux/packaging/app.desktop
fill linux/packaging/app.metainfo.xml
mkdir -p "$out"

# Tarball laid out like the Flatpak's /app prefix.
name="fake-person-generator-v$version-linux-x86_64"
tree="build/linux/tarball/$name"
icons="$tree/share/icons/hicolor"
rm -rf "$tree"
mkdir -p "$tree/lib" "$tree/share/applications" "$tree/share/metainfo" \
  "$icons/256x256/apps" "$icons/scalable/apps" "$tree/share/licenses/$app_id"
cp -a build/linux/x64/release/bundle "$tree/lib/fake-person-generator"
cp "$stage/app.desktop" "$tree/share/applications/$app_id.desktop"
cp "$stage/app.metainfo.xml" "$tree/share/metainfo/$app_id.metainfo.xml"
cp assets/icon/app_icon.png "$icons/256x256/apps/$app_id.png"
cp assets/icon/app_icon.svg "$icons/scalable/apps/$app_id.svg"
cp LICENSE "$tree/share/licenses/$app_id/"
tar -C "$(dirname "$tree")" --sort=name --owner=0 --group=0 --numeric-owner \
  -czf "$out/$name.tar.gz" "$name"
sha256=$(sha256sum "$out/$name.tar.gz" | cut -d' ' -f1)

# Two manifests: one for Flathub that downloads the tarball from the GitHub
# release, and one for testing locally before it is uploaded.
manifest() {
  sed -e "s|@APP_ID@|$app_id|g" -e "s|@SHA256@|$sha256|" -e "s|@SOURCE@|$1|" \
    linux/packaging/flatpak.yml >"$2"
}
repo='https://github.com/Bolvis/fake-person-generator'
manifest "url: $repo/releases/download/v$version/$name.tar.gz" \
  "$out/$app_id.yml"
cp linux/packaging/flathub.json "$out/"
mkdir -p build/flatpak
manifest "path: ../release/$name.tar.gz" "build/flatpak/$app_id.yml"

ls -lh "$out/$name.tar.gz" "$out/$app_id.yml"
