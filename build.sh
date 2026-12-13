#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
stage=$(mktemp -d build/stage.XXXXXX)
app="$stage/Neo Play.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>NeoPlay</string>
<key>CFBundleName</key><string>Neo Play</string>
<key>CFBundleIdentifier</key><string>local.neoplay.launcher</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$app/Contents/Resources/"
else
  mkdir -p "$stage/AppIcon.iconset"
  (cd "$stage" && xcrun swift ../../Sources/Icon.swift && iconutil -c icns AppIcon.iconset)
  cp "$stage/AppIcon.icns" "$app/Contents/Resources/"
fi
plutil -insert CFBundleIconFile -string AppIcon.icns "$app/Contents/Info.plist"
xcrun swiftc -parse-as-library -target "$(uname -m)-apple-macos13.0" Sources/NeoPlay.swift Sources/Settings.swift -framework AppKit -o "$app/Contents/MacOS/NeoPlay"
codesign --force --sign - "$app"
codesign --verify --strict --deep "$app"
if [ -e "build/Neo Play.app" ]; then mv "build/Neo Play.app" "$stage/previous.app"; fi
mv "$app" "build/Neo Play.app"
