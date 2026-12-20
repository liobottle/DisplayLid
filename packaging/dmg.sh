#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
name="DisplayLid-$1-arm64.dmg"
image="$PWD/build/dist/$name"
mkdir -p build/dist
"$2" -s packaging/layout.py DisplayLid "$image"
hdiutil verify "$image"
mount=$(mktemp -d)
trap 'rmdir "$mount"' EXIT
hdiutil attach "$image" -mountpoint "$mount" -nobrowse -readonly -noautoopen
trap 'hdiutil detach "$mount" && rmdir "$mount"' EXIT
test "$(readlink "$mount/Applications")" = /Applications
test -s "$mount/.DS_Store"
codesign --verify --strict --deep "$mount/DisplayLid.app"
cmp "$mount/DisplayLid.app/Contents/Helpers/DisplayLidAgent" build/DisplayLid-arm64
cd build/dist
shasum -a 256 "$name" > SHA256SUMS.txt
shasum -a 256 -c SHA256SUMS.txt
