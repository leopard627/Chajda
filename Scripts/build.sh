#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-release}"
case "$mode" in
  release|debug)
    make engine
    swift build -c "$mode"
    bin="$(swift build -c "$mode" --show-bin-path)"
    ;;
  universal) bin=".build" ;;
  *) exit 2 ;;
esac
app="dist/Chajda.app"
if [[ "$mode" == debug ]]; then app="dist/Debug/Chajda.app"; fi
mkdir -p "$app/Contents/"{Resources,MacOS} .build/AppIcon.iconset
swift Scripts/Icon.swift .build/AppIcon.iconset
iconutil --convert icns .build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"
cp "$bin/Chajda" "$app/Contents/MacOS/Chajda"
cp Scripts/Info.plist "$app/Contents/Info.plist"
cp Resources/Credits.rtf "$app/Contents/Resources/"
cp -R Resources/*.lproj "$app/Contents/Resources/"
if [[ "$mode" == debug ]]; then plutil -replace CFBundleIdentifier -string io.alpsoft.chajda.debug "$app/Contents/Info.plist"; fi
if [[ -f LICENSE ]]; then cp LICENSE "$app/Contents/Resources/LICENSE.txt";fi
if [[ -f THIRD-PARTY.txt ]]; then cp THIRD-PARTY.txt "$app/Contents/Resources/THIRD-PARTY.txt";fi
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
echo "$PWD/$app"
