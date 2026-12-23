#!/bin/zsh
# Builds dist/Hem.app. Set SIGN_IDENTITY to a certificate name to keep the
# Accessibility grant between builds; the default is an ad-hoc signature.
set -euo pipefail
cd "${0:A:h}/.."

swift build -c release --product Hem
binary="$(swift build -c release --show-bin-path)/Hem"
app="dist/Hem.app"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/Hem"
cp Resources/Info.plist "$app/Contents/Info.plist"
swift scripts/make-icon.swift "$work/Hem.iconset"
iconutil -c icns "$work/Hem.iconset" -o "$app/Contents/Resources/Hem.icns"
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
echo "Built $app"
