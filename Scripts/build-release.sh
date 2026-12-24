#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to a Developer ID Application identity}"
app=build/HUD.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
sdk=$(xcrun --sdk macosx --show-sdk-path)
for arch in arm64 x86_64; do
    xcrun swiftc -sdk "$sdk" -target "$arch-apple-macos14.0" -swift-version 6 \
        -O -warnings-as-errors HUD/*.swift -o "build/$arch"
done
lipo -create build/arm64 build/x86_64 -output "$app/Contents/MacOS/HUD"
cp HUD/HUD.icns HUD/vendors.tsv "$app/Contents/Resources/"
ruby -ryaml -e '
  settings = YAML.load_file("project.yml").fetch("targets").fetch("HUD").fetch("settings").fetch("base")
  settings["EXECUTABLE_NAME"] = "HUD"
  puts File.read("HUD/Info.plist").gsub(/\$\((\w+)\)/) { settings.fetch($1) }
' > "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
codesign --force --options runtime --timestamp --entitlements HUD/HUD.entitlements \
    --sign "$SIGN_IDENTITY" "$app"
codesign --verify --strict --all-architectures "$app"
for arch in arm64 x86_64; do
    codesign -d --arch "$arch" --entitlements - --xml "$app" > "build/$arch.plist"
    /usr/libexec/PlistBuddy -c 'Print :com.apple.security.personal-information.location' \
        "build/$arch.plist" | grep -qx true
done
