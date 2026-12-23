#!/bin/zsh
# Builds dist/TrackEdge.app. Set SIGN_IDENTITY to a certificate name to keep the
# Accessibility grant between builds; the default is an ad-hoc signature.
set -euo pipefail
cd "${0:A:h}/.."

swift build -c release --product TrackEdge
binary="$(swift build -c release --show-bin-path)/TrackEdge"
app="dist/TrackEdge.app"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/TrackEdge"
cp Resources/Info.plist "$app/Contents/Info.plist"
swift scripts/make-icon.swift "$work/TrackEdge.iconset"
iconutil -c icns "$work/TrackEdge.iconset" -o "$app/Contents/Resources/TrackEdge.icns"
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
echo "Built $app"
