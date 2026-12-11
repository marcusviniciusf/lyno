#!/usr/bin/env bash
# Builds the local Entrelinha.app bundle, signed with ENTRELINHA_SIGN_IDENTITY, "Entrelinha Self-Signed", or ad hoc.
# Does not launch the app and does not grant permissions.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
configuration="${1:-release}"
version="${VERSION:-0.0.0-dev}"
build="${BUILD_NUMBER:-1}"
app="$root/work/Entrelinha.app"
contents="$app/Contents"
iconset="$root/work/Entrelinha.iconset"

cd "$root"
build_args=(-c "$configuration" --product Entrelinha)
if [[ -n "${ARCHS:-}" ]]; then
    for arch in $ARCHS; do build_args+=(--arch "$arch"); done
fi
swift build "${build_args[@]}"
binary="$(swift build "${build_args[@]}" --show-bin-path)/Entrelinha"

rm -rf "$app" "$iconset"
mkdir -p "$contents/MacOS" "$contents/Resources" "$iconset"

swift scripts/generate-icon.swift "$iconset"
iconutil -c icns "$iconset" -o "$contents/Resources/Entrelinha.icns"
cp "$binary" "$contents/MacOS/Entrelinha"
# SwiftPM resource bundles (KeyboardShortcuts' recorder strings) must ship inside the app, or the
# generated accessor crashes the first time a recorder is shown.
for resources in "$(dirname "$binary")"/*.bundle; do
    [[ -e "$resources" ]] && cp -R "$resources" "$contents/Resources/"
done

cat > "$contents/Info.plist" <<PLIST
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
	<string>${version}</string>
	<key>CFBundleVersion</key>
	<string>${build}</string>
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
identity="${ENTRELINHA_SIGN_IDENTITY:-}"
if [[ -z "$identity" ]] && security find-certificate -c "Entrelinha Self-Signed" >/dev/null 2>&1; then
    identity="Entrelinha Self-Signed"
fi
identity="${identity:--}"
codesign --force --sign "$identity" "$app"
echo "signed with $identity"
codesign --verify --strict "$app"
printf '%s\n' "$app"
