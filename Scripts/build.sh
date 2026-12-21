#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="${BUILD_DIR:-$PWD/.build}"
out="${OUT_DIR:-$PWD/dist}"
app="$out/LidFade.app"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)
archive="LidFade-$version-$(uname -m).zip"

swift build -c release --scratch-path "$build"
bin=$(swift build -c release --scratch-path "$build" --show-bin-path)
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$build/AppIcon.iconset"
cp "$bin/LidFade" "$app/Contents/MacOS/LidFade"
cp Resources/Info.plist "$app/Contents/Info.plist"
swift Scripts/Icon.swift "$build/AppIcon.iconset"
iconutil --convert icns "$build/AppIcon.iconset" --output "$app/Contents/Resources/AppIcon.icns"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict --verbose=2 "$app"
cd "$out"
ditto -c -k --keepParent --norsrc LidFade.app "$archive"
shasum -a 256 "$archive" > "$archive.sha256"
cat "$archive.sha256"
