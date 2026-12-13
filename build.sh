#!/bin/sh
set -eu
cd "$(dirname "$0")"
app="iPerf3 GUI.app/Contents"
mkdir -p "$app/MacOS"
cat > "$app/Info.plist" <<'PLIST'
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>IperfGUI</string>
<key>CFBundleIdentifier</key><string>local.iperf3.gui</string>
<key>CFBundleShortVersionString</key><string>1.2.0</string>
<key>CFBundleVersion</key><string>3</string>
<key>CFBundleName</key><string>iPerf3 GUI</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
</dict></plist>
PLIST
if [ -f AppIcon.png ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  icons="$tmp/AppIcon.iconset"
  mkdir -p "$icons" "$app/Resources"
  for size in 16 32 128 256 512; do
    base="$icons/icon_${size}x${size}"
    sips -z "$size" "$size" AppIcon.png --out "$base.png" >/dev/null
    double=$((size * 2))
    sips -z "$double" "$double" AppIcon.png --out "$base@2x.png" >/dev/null
  done
  swift -module-cache-path "$TMPDIR/iperf-swift-cache" PackIcon.swift "$icons" "$tmp/AppIcon.icns"
  cp "$tmp/AppIcon.icns" "$app/Resources/AppIcon.icns"

fi
if [ -f "$app/Resources/AppIcon.icns" ]; then
  plutil -insert CFBundleIconFile -string AppIcon.icns "$app/Info.plist"
fi
swiftc -module-cache-path "$TMPDIR/iperf-swift-cache" -parse-as-library GUI.swift -o "$app/MacOS/IperfGUI"
codesign --force --sign - "iPerf3 GUI.app"
