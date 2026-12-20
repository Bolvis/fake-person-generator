#!/usr/bin/env bash
# Builds the Linux release: a .tar.gz of the app for this machine's CPU,
# which the Flatpak repackages, and the Flatpak manifests.
# Usage: tool/release_linux.sh             build the tarball and manifests
#        tool/release_linux.sh --manifest  only write the manifests, from
#                                          the tarballs in build/release
# The Linux release workflow builds the x86_64 and aarch64 tarballs on
# separate runners, then runs --manifest with both.
# The tarball runs on the org.freedesktop.Platform runtime, so the build
# machine's glibc must not be newer than the runtime's.
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(sed -nE 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/p' pubspec.yaml)
app_id=$(sed -nE 's/^set\(APPLICATION_ID "([^"]+)"\)/\1/p' linux/CMakeLists.txt)
out='build/release'
repo='https://github.com/Bolvis/fake-person-generator'
arches=(x86_64 aarch64)
tarball() { echo "fake-person-generator-v$version-linux-$1"; }

grep -q "<release version=\"$version\"" linux/packaging/app.metainfo.xml || {
  echo "Add a <release> entry for $version to linux/packaging/app.metainfo.xml" >&2
  exit 1
}

if [[ ${1:-} != --manifest ]]; then
  case $(uname -m) in
    x86_64) arch=x86_64 flutter_arch=x64 ;;
    aarch64) arch=aarch64 flutter_arch=arm64 ;;
    *) echo "Unsupported CPU: $(uname -m)" >&2 && exit 1 ;;
  esac

  flutter build linux --release

  stage='build/linux/packaging'
  mkdir -p "$stage" "$out"
  fill() {
    sed -e "s|@VERSION@|$version|g" -e "s|@APP_ID@|$app_id|g" \
      "$1" >"$stage/$(basename "$1")"
  }
  fill linux/packaging/app.desktop
  fill linux/packaging/app.metainfo.xml

  # Tarball laid out like the Flatpak's /app prefix.
  name=$(tarball "$arch")
  tree="build/linux/tarball/$name"
  icons="$tree/share/icons/hicolor"
  rm -rf "$tree"
  mkdir -p "$tree/lib" "$tree/share/applications" "$tree/share/metainfo" \
    "$icons/256x256/apps" "$icons/scalable/apps" "$tree/share/licenses/$app_id"
  cp -a "build/linux/$flutter_arch/release/bundle" \
    "$tree/lib/fake-person-generator"
  cp "$stage/app.desktop" "$tree/share/applications/$app_id.desktop"
  cp "$stage/app.metainfo.xml" "$tree/share/metainfo/$app_id.metainfo.xml"
  cp assets/icon/app_icon.png "$icons/256x256/apps/$app_id.png"
  cp assets/icon/app_icon.svg "$icons/scalable/apps/$app_id.svg"
  cp LICENSE "$tree/share/licenses/$app_id/"
  tar -C "$(dirname "$tree")" --sort=name --owner=0 --group=0 --numeric-owner \
    -czf "$out/$name.tar.gz" "$name"
fi

# One archive source per tarball found, each limited to its CPU.
# $1 is "url" (download from the GitHub release) or "path" (local file).
sources() {
  local a file src
  for a in "${arches[@]}"; do
    file="$out/$(tarball "$a").tar.gz"
    [[ -f $file ]] || continue
    if [[ $1 == url ]]; then
      src="url: $repo/releases/download/v$version/$(basename "$file")"
    else
      src="path: ../release/$(basename "$file")"
    fi
    printf '      - type: archive\n        only-arches: [%s]\n' "$a"
    printf '        %s\n        sha256: %s\n' "$src" \
      "$(sha256sum "$file" | cut -d' ' -f1)"
  done
}

manifest() {
  awk -v id="$app_id" -v src="$(sources "$1")" \
    '/@SOURCES@/ { print src; next } { gsub(/@APP_ID@/, id); print }' \
    linux/packaging/flatpak.yml >"$2"
}

missing=()
for a in "${arches[@]}"; do
  [[ -f "$out/$(tarball "$a").tar.gz" ]] || missing+=("$a")
done
if ((${#missing[@]} == ${#arches[@]})); then
  echo "No tarballs for $version in $out" >&2
  exit 1
fi

# Two manifests: one for Flathub that downloads the tarballs from the
# GitHub release, and one for testing locally before they are uploaded.
manifest url "$out/$app_id.yml"
mkdir -p build/flatpak
manifest path "build/flatpak/$app_id.yml"

ls -lh "$out"/*"v$version"-linux-*.tar.gz "$out/$app_id.yml"
if ((${#missing[@]})); then
  echo "Warning: no tarball for ${missing[*]}; Flathub needs one per CPU." >&2
fi
