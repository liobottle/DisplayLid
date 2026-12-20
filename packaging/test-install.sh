#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Only for disposable GitHub-hosted Apple Silicon runners.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
[[ "$(uname -m)" == arm64 ]]
cd build/packages
shasum -a 256 -c SHA256SUMS.txt
label=local.displaylid.agent
tool=/Library/PrivilegedHelperTools/$label
job=/Library/LaunchDaemons/$label.plist
marker=/private/var/db/$label.active
[[ ! -e "$tool" && ! -e "$job" && ! -e "$marker" ]]
installer_pkg="DisplayLid-$1-arm64.pkg"
removal_pkg="DisplayLid-Uninstaller-$1-arm64.pkg"
for pkg in "$installer_pkg" "$removal_pkg"; do
    /usr/sbin/installer -showChoicesXML -pkg "$pkg" -target / | plutil -lint -
done
owner=$(stat -f %u /dev/console)
if (( owner < 500 )); then
    echo "::warning::No desktop user. Only structural checks are possible on this runner."
    exit 0
fi
remove() { sudo /usr/sbin/installer -pkg "$removal_pkg" -target /; }
trap remove EXIT
sudo /usr/sbin/installer -pkg "$installer_pkg" -target /
[[ -x "$tool" && -f "$job" ]]
[[ "$(stat -f %u "$tool")" == 0 && "$(stat -f %u "$job")" == 0 ]]
[[ "$(plutil -extract ProgramArguments.2 raw "$job")" == "$owner" ]]
cmp "$tool" ../DisplayLid-arm64
sudo launchctl print "system/$label" | grep 'state = running'
"$tool" --status
remove
trap - EXIT
[[ ! -e "$tool" && ! -e "$job" && ! -e "$marker" ]]
if sudo launchctl print "system/$label" >/dev/null 2>&1; then exit 1; fi
echo "Verified installation, launch and removal."
