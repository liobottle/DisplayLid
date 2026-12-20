#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Run from the repository root. No privileged operations during packaging.
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH
version=${1:-1.0.0}
echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || exit 64
out="$PWD/build/packages"
mkdir -p "$out"
work=$(mktemp -d "$PWD/build/pkg.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
export COPYFILE_DISABLE=1
for mode in install uninstall; do
    stage="$work/$mode"
    scripts="$stage/scripts"
    resources="$stage/resources"
    mkdir -p "$scripts" "$resources"
    cp scripts/service.sh "$scripts/"
    install -m 755 packaging/postinstall "$scripts/postinstall"
    if [ "$mode" = install ]; then
        title=DisplayLid
        mkdir "$scripts/build"
        install -m 755 build/DisplayLid-arm64 "$scripts/build/DisplayLid"
        shasum -a 256 "$scripts/build/DisplayLid" | cut -d' ' -f1 > "$scripts/binary.sha256"
    else
        title=DisplayLid-Uninstaller
        touch "$scripts/uninstall"
    fi
    for lang in en zh-Hans; do
        loc="$resources/$lang.lproj"
        mkdir "$loc"
        for page in welcome conclusion; do
            {
                echo '<!doctype html><html><head><meta charset="UTF-8"><style>'
                echo 'body {font: 13px -apple-system, sans-serif; line-height: 1.5} h2 {font-size: 19px} strong {font-weight: 600}'
                echo '</style></head><body>'
                cat "packaging/$lang/$mode-$page.html"
                echo '</body></html>'
            } > "$loc/$page.html"
        done
    done
    id="local.displaylid.$mode"
    pkgbuild --nopayload --scripts "$scripts" --identifier "$id" \
        --version "$version" --install-location / "$stage/component.pkg"
    cat > "$stage/distribution.xml" <<DIST
<?xml version="1.0" encoding="UTF-8"?>
<installer-gui-script minSpecVersion="2">
    <title>$title $version</title>
    <options customize="never" require-scripts="false" hostArchitectures="arm64" rootVolumeOnly="true"/>
    <domains enable_anywhere="false" enable_currentUserHome="false" enable_localSystem="true"/>
    <volume-check><allowed-os-versions><os-version min="13.0"/></allowed-os-versions></volume-check>
    <welcome file="welcome.html" mime-type="text/html"/>
    <conclusion file="conclusion.html" mime-type="text/html"/>
    <choices-outline><line choice="default"/></choices-outline>
    <choice id="default" visible="false" title="$title"><pkg-ref id="$id"/></choice>
    <pkg-ref id="$id" version="$version" auth="Root" onConclusion="none">#component.pkg</pkg-ref>
</installer-gui-script>
DIST
    pkg="$out/$title-$version-arm64.pkg"
    productbuild --distribution "$stage/distribution.xml" --package-path "$stage" \
        --resources "$resources" "$pkg"
    pkgutil --expand-full "$pkg" "$stage/expanded"
    unpacked="$stage/expanded/component.pkg/Scripts"
    test -x "$unpacked/postinstall"
    cmp "$scripts/postinstall" "$unpacked/postinstall"
    cmp "$scripts/service.sh" "$unpacked/service.sh"
    for lang in en zh-Hans; do
        for page in welcome conclusion; do
            file="$lang.lproj/$page.html"
            cmp "$resources/$file" "$stage/expanded/Resources/$file"
        done
    done
    if [ "$mode" = install ]; then
        cmp build/DisplayLid-arm64 "$unpacked/build/DisplayLid"
        codesign --verify --strict "$unpacked/build/DisplayLid"
        test "$(lipo -archs "$unpacked/build/DisplayLid")" = arm64
    else
        test -f "$unpacked/uninstall"
        test ! -e "$unpacked/build/DisplayLid"
    fi
done
cd "$out"
shasum -a 256 "DisplayLid-$version-arm64.pkg" "DisplayLid-Uninstaller-$version-arm64.pkg" > SHA256SUMS.txt
shasum -a 256 -c SHA256SUMS.txt
