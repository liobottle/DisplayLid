#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
app=build/DisplayLid.app
contents="$app/Contents"
rm -rf "$app"
mkdir -p "$contents"/{MacOS,Helpers,Resources}
cp app/Info.plist "$contents/"
test "$(plutil -extract CFBundleShortVersionString raw "$contents/Info.plist")" = "$1"
cp LICENSE "$contents/Resources/"
install -m 755 build/DisplayLid-arm64 "$contents/Helpers/DisplayLidAgent"
digest=$(shasum -a 256 build/DisplayLid-arm64 | cut -d' ' -f1)
{
    echo "let expectedDigest = \"$digest\""
    printf 'let serviceSource = "'
    base64 < scripts/service.sh | tr -d '\n'
    echo '"'
} > build/Embedded.swift
export CLANG_MODULE_CACHE_PATH="$PWD/build/modules"
swiftc -swift-version 5 -target arm64-apple-macosx13.0 -O app/main.swift build/Embedded.swift -o "$contents/MacOS/DisplayLid"
swiftc packaging/Artwork.swift -o build/artwork
build/artwork
iconutil -c icns build/DisplayLid.iconset -o "$contents/Resources/DisplayLid.icns"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict "$app"
