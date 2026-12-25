#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to a Developer ID Application identity}"

sparkle_version="2.11.1"
sparkle_dir="build/sparkle"
if [ ! -d "$sparkle_dir/Sparkle.framework" ]; then
    mkdir -p "$sparkle_dir"
    curl -fSL "https://github.com/sparkle-project/Sparkle/releases/download/${sparkle_version}/Sparkle-${sparkle_version}.tar.xz" \
        -o "$sparkle_dir/Sparkle-${sparkle_version}.tar.xz"
    tar -xf "$sparkle_dir/Sparkle-${sparkle_version}.tar.xz" -C "$sparkle_dir"
fi

app=build/HUD.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"
sdk=$(xcrun --sdk macosx --show-sdk-path)
for arch in arm64 x86_64; do
    xcrun swiftc -sdk "$sdk" -target "$arch-apple-macos14.0" -swift-version 6 \
        -F "$sparkle_dir" -framework Sparkle \
        -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
        -O -warnings-as-errors HUD/*.swift -o "build/$arch"
done
lipo -create build/arm64 build/x86_64 -output "$app/Contents/MacOS/HUD"
cp HUD/HUD.icns HUD/vendors.tsv "$app/Contents/Resources/"
ditto "$sparkle_dir/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
ruby -ryaml -e '
  settings = YAML.load_file("project.yml").fetch("targets").fetch("HUD").fetch("settings").fetch("base")
  settings["EXECUTABLE_NAME"] = "HUD"
  puts File.read("HUD/Info.plist").gsub(/\$\((\w+)\)/) { settings.fetch($1) }
' > "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"

sign_flags=(--force --options runtime --timestamp --sign "$SIGN_IDENTITY")
sparkle_fw="$app/Contents/Frameworks/Sparkle.framework"
codesign "${sign_flags[@]}" "$sparkle_fw/Versions/B/XPCServices/Downloader.xpc"
codesign "${sign_flags[@]}" "$sparkle_fw/Versions/B/XPCServices/Installer.xpc"
codesign "${sign_flags[@]}" "$sparkle_fw/Versions/B/Autoupdate"
codesign "${sign_flags[@]}" "$sparkle_fw/Versions/B/Updater.app"
codesign "${sign_flags[@]}" "$sparkle_fw"
codesign "${sign_flags[@]}" --entitlements HUD/HUD.entitlements "$app"
codesign --verify --deep --strict --all-architectures "$app"
for arch in arm64 x86_64; do
    codesign -d --arch "$arch" --entitlements - --xml "$app" > "build/$arch.plist"
    /usr/libexec/PlistBuddy -c 'Print :com.apple.security.personal-information.location' \
        "build/$arch.plist" | grep -qx true
done
