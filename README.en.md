# DisplayLid

English · [中文](README.md) · [GPL-3.0-only](LICENSE)

Use a MacBook with the lid closed and an external monitor on battery power. DisplayLid restores normal sleep when the last external monitor disconnects. If the lid stays closed, it also requests sleep after confirming the disconnection.

| Condition | Behavior |
| --- | --- |
| Physical monitor connected, running on battery | Inhibit system sleep before the lid closes |
| Charger or USB-C monitor provides power | Leave sleep to macOS |
| Monitor unplugged, user switched or logged out | Release the override |
| Battery at 5% or below, serious thermal pressure or unknown input | Release the override |

> [!IMPORTANT]
> The `pmset` override affects the entire Mac, including while the lid is open. Manual sleep may be temporarily unavailable. Idle display and lock timers remain unchanged. Disconnect the monitor or dock and check that sleep is available before packing the Mac away.

## Drag to install

**[Download DisplayLid 1.1.0 · DMG](https://github.com/liobottle/DisplayLid/releases/download/v1.1.0/DisplayLid-1.1.0-arm64.dmg)** · [Release notes and SHA-256 checksum](https://github.com/liobottle/DisplayLid/releases/tag/v1.1.0)

For Apple Silicon MacBooks running macOS 13 or later. Available in English and Simplified Chinese. No Xcode or Terminal required.

1. Open the DMG, drag **DisplayLid** to **Applications** without renaming it, then eject the disk image.
2. Open DisplayLid from Applications, choose **Enable** and approve the administrator prompt. The service runs as root at startup. If you installed v1.0.0, the app can manage the existing service directly.
3. Click the display icon in the menu bar to check your monitor, power source and sleep status. Connect your monitor, keyboard and pointing device, unplug the charger and test with the lid closed. Reopen the app after logging in to show the menu icon again.

This build has no Developer ID signature or Apple notarization. macOS may block it. Check the source and checksum and review [Apple’s safety guidance](https://support.apple.com/en-us/102445). Do not install if you cannot establish trust.

### Uninstall

Quitting the menu leaves the service running. Open the lid, click the display icon, choose **Disable and remove service** and approve the prompt. After removal, quit the app and move DisplayLid to the Trash. If you deleted the app first, copy it back to remove the service.

## Check compatibility from source

Designed for Apple Silicon MacBooks with Xcode or Command Line Tools. The prototype was tested on an M4 MacBook Air running macOS 27.3, including closing the lid on battery and unplugging the monitor with the lid open. Other hardware, docks and macOS versions need testing.

Open a terminal in the directory containing `Makefile`. Connect a physical monitor and an external keyboard and pointing device. These checks build the tool and read the hardware without installing a service or changing power settings.

```sh
make test
make status
```

A typical reading on battery power before installation looks like this.

```text
external=1 ac=0 battery=80 lidClosed=0 hot=0 console=1 eligible=1 sleepDisabled=0 owned=0
```

- Verify that `external` changes from `1` to `0` when you unplug the monitor. Stop here if it does not.
- A USB-C display that powers the Mac can produce `ac=1`. A value of `-1` means a reading is unavailable.
- `eligible` reports whether the calling desktop user meets the activation criteria. `sleepDisabled` reports the kernel flag. `owned` indicates a pending restoration recorded by this service. If sleep is already disabled by another tool, stop that tool first.

## Install from source and verify

Reconnect the monitor. Review the [installer](scripts/service.sh) and [daemon](src/main.m). Run these commands as the current desktop user. The installer requests administrator privileges through `sudo` when needed.

```sh
make install
make status
```

On battery, look for `eligible=1 sleepDisabled=1 owned=1`. Close the lid and check the external display. Open the lid, unplug the monitor, wait a few seconds and run `make status` again. Check that `external`, `sleepDisabled` and `owned` are all zero.

The daemon starts at boot and activates only for the installing desktop user. It uses no network services and makes no sudoers changes. Avoid running multiple sleep managers at once.

## Command-line uninstall and recovery

```sh
make uninstall
```

This stops the daemon, restores its override and removes the executable and launchd job. Deleting the source directory leaves the service installed.

A crash can leave the system sleep override enabled. Disconnect the monitor, uninstall and check `pmset -g | grep SleepDisabled`. If the value is still `1` and no other tool needs the override, restore sleep manually.

```sh
sudo pmset -a disablesleep 0
```

## Implementation and limits

The [daemon](src/main.m) polls IOKit roughly every 750 ms for an external framebuffer with a monitor identity and a live external display link. These properties can change with macOS updates. AirPlay, Sidecar, virtual displays and DisplayLink are unverified. Some docks still report a monitor after it is switched off.

The [policy](src/policy.h) first releases its override on disconnect. If two consecutive readings show a closed lid with no monitor, it checks once more before requesting `pmset sleepnow`. Avoid running other sleep managers concurrently because the system flag is shared.

| Path | Purpose |
| --- | --- |
| `/Library/PrivilegedHelperTools/local.displaylid.agent` | Executable running as root |
| `/Library/LaunchDaemons/local.displaylid.agent.plist` | Launch configuration and installer UID |
| `/private/var/db/local.displaylid.agent.active` | Pending restoration marker for restart and uninstall |

[Tests](tests/policy.c) cover 33,372 input combinations and transitions including unplug, reconnect, lid opening and recovery. They do not change power settings. Verify closed-lid behavior on real hardware before relying on it.

## Build the DMG

Run on an Apple Silicon Mac with Xcode. The image and checksum are written to `build/dist/`.

```sh
python3 -m venv build/tools
build/tools/bin/pip install -r packaging/requirements.txt
make dmg DMGBUILD=build/tools/bin/dmgbuild
```

## License

[GNU General Public License v3.0 only](LICENSE).
