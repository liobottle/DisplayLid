#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Install only on a disposable GitHub-hosted Mac. Never run this on a user's Mac.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
[[ "$(uname -m)" == arm64 ]]
app=/Applications/DisplayLid.app
label=local.displaylid.agent
tool=/Library/PrivilegedHelperTools/$label
job=/Library/LaunchDaemons/$label.plist
marker=/private/var/db/$label.active
mode=/private/var/db/$label.mode
timers=/private/var/db/$label.timers
[[ ! -e "$app" && ! -e "$tool" && ! -e "$job" && ! -e "$marker" && ! -e "$mode" && ! -e "$timers" ]]
owner=$(stat -f %u /dev/console)
[[ "$owner" -ge 500 && "$owner" = "$(id -u)" ]]
mount=$(mktemp -d)
hdiutil attach "build/dist/DisplayLid-$1-arm64.dmg" -mountpoint "$mount" -nobrowse -readonly -noautoopen
trap 'hdiutil detach "$mount" && rmdir "$mount"' EXIT
sudo ditto "$mount/DisplayLid.app" "$app"
hdiutil detach "$mount"
trap - EXIT
rmdir "$mount"
codesign --verify --deep --strict "$app"
bin="$app/Contents/MacOS/DisplayLid"
"$bin" --check -AppleLanguages '(zh-Hans)' | grep '启用服务'
"$bin" --check -AppleLanguages '(en)' | grep 'Enable service'
script="$PWD/scripts/service.sh"
cd "$app/Contents"
digest=$(shasum -a 256 Helpers/DisplayLidAgent | cut -d' ' -f1)
remove() { sudo /bin/sh "$script" uninstall-root; }
trap remove EXIT
sudo /bin/sh "$script" install-app "$digest" "$owner"
[[ "$(stat -f %u "$tool")" == 0 && "$(stat -f %u "$job")" == 0 ]]
[[ "$(plutil -extract ProgramArguments.2 raw "$job")" == "$owner" ]]
cmp "$tool" Helpers/DisplayLidAgent
sudo launchctl print "system/$label" | grep 'state = running'
[[ "$(stat -f %u "$mode")" == "$owner" ]]
"$tool" --status | grep 'displayMode=0 displayBackup=0'
"$tool" --display-mode keep
remove
trap - EXIT
[[ ! -e "$tool" && ! -e "$job" && ! -e "$marker" && ! -e "$mode" && ! -e "$timers" ]]
if sudo launchctl print "system/$label" >/dev/null 2>&1; then exit 1; fi
echo "Verified copy, both languages, installation, launch and removal."
