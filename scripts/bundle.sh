#!/usr/bin/env bash
# Builds the local Entrelinha.app bundle with ad-hoc signing.
# Does not launch the app and does not grant permissions.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
configuration="${1:-release}"
app="$root/work/Entrelinha.app"
contents="$app/Contents"
iconset="$root/work/Entrelinha.iconset"

cd "$root"
swift build -c "$configuration" --product Entrelinha
binary="$(swift build -c "$configuration" --show-bin-path)/Entrelinha"

rm -rf "$app" "$iconset"
mkdir -p "$contents/MacOS" "$contents/Resources" "$iconset"

swift scripts/generate-icon.swift "$iconset"
iconutil -c icns "$iconset" -o "$contents/Resources/Entrelinha.icns"
cp "$binary" "$contents/MacOS/Entrelinha"

cat > "$contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleDisplayName</key>
	<string>Entrelinha</string>
	<key>CFBundleExecutable</key>
	<string>Entrelinha</string>
	<key>CFBundleIconFile</key>
	<string>Entrelinha.icns</string>
	<key>CFBundleIdentifier</key>
	<string>dev.entrelinha.app</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleLocalizations</key>
	<array>
		<string>en</string>
		<string>pt</string>
	</array>
	<key>CFBundleName</key>
	<string>Entrelinha</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>0.1.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>LSMinimumSystemVersion</key>
	<string>14.0</string>
	<key>NSHighResolutionCapable</key>
	<true/>
	<key>NSHumanReadableCopyright</key>
	<string>MIT licensed</string>
</dict>
</plist>
PLIST

# A stable identity keeps the Accessibility grant across rebuilds; ad hoc signatures change with every build.
# Override with ENTRELINHA_SIGN_IDENTITY ("-" forces ad hoc).
identity="${ENTRELINHA_SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development/ { print $2; exit }')}"
identity="${identity:--}"
codesign --force --sign "$identity" "$app"
codesign --verify --strict "$app"
printf '%s\n' "$app"
