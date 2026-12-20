#!/usr/bin/env bash
# Builds the Linux release: a .deb for Ubuntu 26.04 LTS and an .rpm for
# Fedora 45, from one Flutter build.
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

ls -lh "$out"/*"v$version"-{ubuntu,fedora}*
