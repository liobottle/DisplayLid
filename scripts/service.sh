#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH
label=local.displaylid.agent
target=/Library/PrivilegedHelperTools/$label
plist=/Library/LaunchDaemons/$label.plist
marker=/private/var/db/$label.active
mode=/private/var/db/$label.mode
timers=/private/var/db/$label.timers

fail() { echo "$*" >&2; exit 1; }
exists() { [ -e "$1" ] || [ -L "$1" ]; }
loaded() { launchctl print "system/$label" >/dev/null 2>&1; }

render() {
    cat <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$label</string>
    <key>ProgramArguments</key>
    <array>
        <string>$target</string>
        <string>--serve</string>
        <string>$1</string>
    </array>
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key><true/>
    <key>ThrottleInterval</key><integer>3</integer>
    <key>ExitTimeOut</key><integer>15</integer>
    <key>ProcessType</key><string>Background</string>
</dict>
</plist>
PLIST
}

preflight() {
    for file in "$target" "$plist" "$marker" "$mode" "$timers" /Library/LaunchDaemons/*.DisplayLid.plist; do
        if exists "$file"; then fail "Existing DisplayLid file: $file. Uninstall its version first."; fi
    done
    if loaded; then fail "DisplayLid is already loaded."; fi
    if pmset -g | grep -Eq 'SleepDisabled[[:space:]]+1'; then
        fail "Sleep is already disabled. Stop the other sleep manager first."
    fi
}

remove_service() {
    if loaded; then launchctl bootout "system/$label"; fi
    n=0
    while loaded; do
        [ "$n" -lt 16 ] || fail "The service is still running. Retry uninstall."
        sleep 1
        n=$((n + 1))
    done
    if exists "$marker"; then
        pmset -a disablesleep 0
        sleep 1
        pmset -g | grep -Eq 'SleepDisabled[[:space:]]+0' ||
            fail "Could not confirm sleep restoration. Marker retained. Retry uninstall."
        rm -f "$marker"
    fi
    if exists "$timers"; then
        "$target" --restore-display || fail "Could not restore display timers. Retry removal."
    fi
    rm -f "$mode" "$plist" "$target"
    echo "DisplayLid removed."
}

install_service() {
    uid=$2
    case "$uid" in ''|0|*[!0-9]*) fail "Run make install as your desktop user." ;; esac
    [ "$uid" = "$(stat -f %u /dev/console)" ] || fail "Install from the active desktop account."
    if [ "${4:-}" = upgrade ]; then
        [ -x "$target" ] && [ -f "$plist" ] && ! exists "$mode" &&
            [ "$(plutil -extract ProgramArguments.2 raw "$plist")" = "$uid" ] ||
            fail "Only the original desktop user can upgrade an older service."
    else
        preflight
    fi
    umask 077
    tmp=$(mktemp -d /private/var/root/DisplayLid.XXXXXXXX)
    trap 'rm -f "$tmp/tool" "$tmp/job" "$tmp/mode"; rmdir "$tmp"' EXIT
    install -m 755 -o root -g wheel "$3" "$tmp/tool"
    [ "$(shasum -a 256 "$tmp/tool" | cut -d' ' -f1)" = "$1" ] || fail "Build changed during install."
    render "$uid" > "$tmp/job"
    plutil -lint "$tmp/job"
    chmod 644 "$tmp/job"
    [ -d /Library/PrivilegedHelperTools ] || mkdir -m 755 /Library/PrivilegedHelperTools
    printf 0 > "$tmp/mode"
    chown "$uid" "$tmp/mode"
    if [ "${4:-}" = upgrade ]; then
        "$tmp/tool" --status | grep -q 'lidClosed=0 ' || fail "Open the lid before upgrading."
        remove_service
        preflight
    fi
    mv "$tmp/tool" "$target"
    if ! mv "$tmp/mode" "$mode"; then rm -f "$target"; fail "Could not install preference."; fi
    if ! mv "$tmp/job" "$plist"; then rm -f "$target" "$mode"; fail "Could not install job."; fi
    if ! launchctl bootstrap system "$plist"; then
        remove_service
        fail "Could not load the service."
    fi
    sleep 2
    if ! launchctl print "system/$label" | grep -Eq '^[[:space:]]*state = running'; then
        remove_service
        fail "Service did not start."
    fi
    echo "DisplayLid installed. Run make status to inspect the current state."
}

case "${1:-}" in
    check)
        render "$(id -u)" | plutil -lint -
        ;;
    install)
        [ "$(id -u)" != 0 ] || fail "Run make install without sudo."
        [ "$(uname -m)" = arm64 ] || fail "Run natively on an Apple Silicon MacBook."
        preflight
        reading=$(./build/DisplayLid --status)
        echo "$reading"
        case "${reading%%displayMode=*}" in *"=-1 "*) fail "Unknown hardware state. Check make status." ;; esac
        case "$reading" in external=1*) ;; *) fail "Connect a supported external display first." ;; esac
        digest=$(shasum -a 256 build/DisplayLid | cut -d' ' -f1)
        exec sudo /bin/sh "$0" install-root "$digest"
        ;;
    uninstall)
        if ! exists "$target" && ! exists "$plist" && ! exists "$marker" && ! exists "$mode" && ! exists "$timers" && ! loaded; then
            echo "This version of DisplayLid is not installed."
            exit 0
        fi
        exec sudo /bin/sh "$0" uninstall-root
        ;;
    install-app|upgrade-app)
        [ "$(id -u)" = 0 ] || fail "Administrator privileges required."
        install_service "$2" "$3" Helpers/DisplayLidAgent "${1%-app}"
        ;;
    install-root|uninstall-root)
        [ "$(id -u)" = 0 ] || fail "Administrator privileges required."
        if [ "$1" = install-root ]; then install_service "$2" "${SUDO_UID:-}" build/DisplayLid; else remove_service; fi
        ;;
    *) fail "Use make test, make status, make install or make uninstall." ;;
esac
