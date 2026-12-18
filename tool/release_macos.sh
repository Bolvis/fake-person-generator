#!/usr/bin/env bash
# Builds the macOS release: a .dmg whose Finder window shows the app, an
# arrow and an Applications link, so users install by dragging.
# Usage: tool/release_macos.sh
# Laying out the window drives Finder, so macOS may ask once to allow
# your terminal to control Finder.
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(sed -nE 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/p' pubspec.yaml)
name='Fake Person Generator'
app="build/macos/Build/Products/Release/$name.app"
out='build/release'
dmg="$out/fake-person-generator-v$version-macos.dmg"

flutter build macos --release

work=$(mktemp -d)
mount=''
cleanup() {
  [[ -n $mount ]] && hdiutil detach -quiet -force "$mount" || true
  rm -rf "$work"
}
trap cleanup EXIT

# Retina-ready background: 1x and 2x combined into one TIFF.
mkdir -p "$work/src/.background"
swift tool/dmg/background.swift "$work/bg.png" 1
swift tool/dmg/background.swift "$work/bg@2x.png" 2
tiffutil -cathidpicheck "$work/bg.png" "$work/bg@2x.png" \
  -out "$work/src/.background/background.tiff"

ditto "$app" "$work/src/$name.app"
ln -s /Applications "$work/src/Applications"

# Lay out a writable image, then compress it.
hdiutil create -quiet -volname "$name" -srcfolder "$work/src" \
  -fs HFS+ -format UDRW "$work/rw.dmg"
mount=$(hdiutil attach -readwrite -noverify -noautoopen "$work/rw.dmg" |
  grep -o '/Volumes/.*$')
volume=$(basename "$mount")

# Positions match the icon centers drawn in tool/dmg/background.swift.
# Finder only saves the window size after a status bar change, and keeps the
# last saved state, so a second pass hides the status bar again.
osascript <<EOF
tell application "Finder"
  tell disk "$volume"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set bounds of container window to {200, 120, 860, 520}
    set opts to icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 128
    set text size of opts to 13
    set background picture of opts to file ".background:background.tiff"
    set position of item "$name.app" of container window to {165, 180}
    set position of item "Applications" of container window to {495, 180}
    close
    open
    set statusbar visible of container window to true
    update without registering applications
    delay 2
    close
    open
    set statusbar visible of container window to false
    set bounds of container window to {200, 120, 860, 520}
    update without registering applications
    delay 2
    close
  end tell
end tell
EOF

# Finder deletes the volume icon while laying out, so add it afterwards.
cp "$app/Contents/Resources/AppIcon.icns" "$mount/.VolumeIcon.icns"
xcrun SetFile -a C "$mount"
rm -rf "$mount/.fseventsd"
sleep 2
sync
hdiutil detach -quiet "$mount"
mount=''

mkdir -p "$out"
rm -f "$dmg"
hdiutil convert -quiet "$work/rw.dmg" -format UDZO -imagekey zlib-level=9 \
  -o "$dmg"
hdiutil verify -quiet "$dmg"

ls -lh "$dmg"
