#!/usr/bin/env bash
# Builds the Linux release from one Flutter build: a .deb for Ubuntu 26.04
# LTS, an .rpm for Fedora 45, and a .tar.gz that the Flathub manifest
# repackages. Also writes that manifest, ready for the Flathub repository.
# Usage: tool/release_linux.sh
# Needs nfpm: go install github.com/goreleaser/nfpm/v2/cmd/nfpm@latest
# The packages need at least the build machine's glibc, so build on
# Ubuntu 26.04 (Fedora 45 is newer).
set -euo pipefail
cd "$(dirname "$0")/.."

nfpm=$(command -v nfpm || echo "${GOPATH:-$HOME/go}/bin/nfpm")
[[ -x $nfpm ]] || {
  echo 'nfpm not found: go install github.com/goreleaser/nfpm/v2/cmd/nfpm@latest' >&2
  exit 1
}

version=$(sed -nE 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/p' pubspec.yaml)
app_id=$(sed -nE 's/^set\(APPLICATION_ID "([^"]+)"\)/\1/p' linux/CMakeLists.txt)
out='build/release'

grep -q "<release version=\"$version\"" linux/packaging/app.metainfo.xml || {
  echo "Add a <release> entry for $version to linux/packaging/app.metainfo.xml" >&2
  exit 1
}

flutter build linux --release

maintainer=${MAINTAINER:-"$(git config user.name) <$(git config user.email)>"}
stage='build/linux/packaging'
mkdir -p "$stage"
fill() {
  sed -e "s|@VERSION@|$version|g" -e "s|@APP_ID@|$app_id|g" \
    -e "s|@MAINTAINER@|$maintainer|g" -e "s|@DATE@|$(date +%F)|g" "$1" >"$stage/$(basename "$1")"
}
fill linux/packaging/app.desktop
fill linux/packaging/app.metainfo.xml
fill linux/packaging/nfpm.yaml

mkdir -p "$out"
"$nfpm" package -f "$stage/nfpm.yaml" -p deb \
  -t "$out/fake-person-generator-v$version-ubuntu-amd64.deb"
"$nfpm" package -f "$stage/nfpm.yaml" -p rpm \
  -t "$out/fake-person-generator-v$version-fedora-x86_64.rpm"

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

ls -lh "$out"/*"v$version"-{ubuntu,fedora,linux}* "$out/$app_id.yml"
