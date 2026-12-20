## 中文

**[下载 DisplayLid 1.2.0 · DMG](https://github.com/liobottle/DisplayLid/releases/download/v1.2.0/DisplayLid-1.2.0-arm64.dmg)** · [SHA-256 校验值](https://github.com/liobottle/DisplayLid/releases/download/v1.2.0/SHA256SUMS.txt) · [使用说明](https://github.com/liobottle/DisplayLid/blob/v1.2.0/README.md)

### 新增外接屏常亮选项

点菜单栏的显示器图标，在「连接外接屏时 · 不活跃时关闭显示器」下选择。

| 选项 | 连接实体外接屏时 | 拔掉最后一台外接屏后 |
| --- | --- | --- |
| **保留原设置**（默认） | 沿用「系统设置 → 锁屏」中的电池和接电计时 | 保留原设置 |
| **电池和电源适配器均设为“永不”** | 分别保存两个原值，再把两项都设为「永不」 | 分别恢复两个原值，下次连接时再次设为「永不」 |

例如，电池原设 2 分钟、接电原设 1 小时。选「永不」后，两项在外接屏连接期间都显示「永不」。拔屏或切回「保留原设置」后，电池恢复为 2 分钟，接电恢复为 1 小时。

显示器通过 USB-C 供电时，常亮选项仍然生效，系统睡眠由 macOS 管理。切换用户、退出登录或停用服务也会恢复计时。菜单会显示当前值。

这两项闲置熄屏计时也影响开盖时的内置屏。它们不改变合盖策略、屏保或密码等待时间。常亮会增加耗电，也可能推迟由熄屏触发的锁定。离开电脑时请主动锁屏。

### 安装与升级

适用于搭载 Apple 芯片的 MacBook，要求 macOS 13 或更高版本。支持简体中文和英文。

本版未经 Developer ID 签名或 Apple 公证。请先核对来源和[校验值](https://github.com/liobottle/DisplayLid/releases/download/v1.2.0/SHA256SUMS.txt)，无法确认可信时请勿安装。可参阅 [Apple 安全说明](https://support.apple.com/zh-cn/102445)。

1. 打开 DMG，把 **DisplayLid** 拖到右侧的「应用程序」，保留原文件名。升级时请先开盖，退出旧版菜单栏应用，再替换。
2. 推出磁盘映像，从「应用程序」打开 DisplayLid。

> [!IMPORTANT]
> **首次打开被拦截时，请手动允许一次。** 如果 macOS 提示无法验证开发者，请先核对下载来源和校验值。
>
> **系统设置 → 隐私与安全性 → 安全性 → 找到 DisplayLid → 点按「仍要打开」**
>
> 按提示确认。同一版本通常只需操作一次。

3. 首次安装请选择「启用」。从 1.0 或 1.1 升级时，请保持开盖并点「更新」。若之前取消，可在菜单栏选择「更新后台服务」。按系统提示完成管理员授权。
4. 接好实体外接屏和键鼠，用电池供电。点菜单栏的显示器图标，看到「正在阻止系统睡眠」后即可合盖。重新登录后如需显示图标，再次打开应用即可。

后台服务以 root 身份随系统启动。使用电池并连接外接屏时，开盖也可能阻止整机睡眠。退出菜单栏应用不会停止服务。**卸载时请先开盖，选择「停用并移除服务」，再退出并删除应用。**

## English

**[Download DisplayLid 1.2.0 · DMG](https://github.com/liobottle/DisplayLid/releases/download/v1.2.0/DisplayLid-1.2.0-arm64.dmg)** · [SHA-256 checksum](https://github.com/liobottle/DisplayLid/releases/download/v1.2.0/SHA256SUMS.txt) · [User guide](https://github.com/liobottle/DisplayLid/blob/v1.2.0/README.en.md)

### New idle display options

Click the display icon in the menu bar and look under **Turn display off when idle · Monitor connected**.

| Option | Physical monitor connected | Last monitor disconnected |
| --- | --- | --- |
| **Keep original settings** (default) | Use the battery and power adapter timers from System Settings → Lock Screen | No change |
| **Never on battery and power adapter** | Save each timer and set both to Never | Restore each timer and reapply Never at the next connection |

For example, if the Mac normally turns off its display after 2 minutes on battery and 1 hour on power, both timers show Never while connected. Disconnect the last monitor or select **Keep original settings** to restore 2 minutes and 1 hour respectively.

If a USB-C monitor powers the Mac, the Never option still applies and macOS manages system sleep. Switching users, logging out or disabling the service also restores both timers. The menu shows the current values.

The timers also affect the built-in display when the lid is open. They do not change the lid policy, screen saver or password delay. Keeping displays on uses more power and may delay a lock triggered by display sleep. Lock the Mac manually when stepping away.

### Install or upgrade

For Apple Silicon MacBooks running macOS 13 or later. Available in English and Simplified Chinese.

This build has no Developer ID signature or Apple notarization. Check the source and [checksum](https://github.com/liobottle/DisplayLid/releases/download/v1.2.0/SHA256SUMS.txt) before installing. If you cannot verify the source, do not proceed. See [Apple’s safety guidance](https://support.apple.com/en-us/102445).

1. Open the DMG and drag **DisplayLid** into **Applications** without renaming it. If upgrading, open the lid and quit the previous menu app before replacing it.
2. Eject the disk image and open DisplayLid from Applications.

> [!IMPORTANT]
> **If macOS blocks the first launch, allow DisplayLid once.** If macOS cannot verify the developer, check the download source and checksum first.
>
> **System Settings → Privacy & Security → Security → Find DisplayLid → Click Open Anyway**
>
> Confirm when prompted. You normally only need to do this once per version.

3. Choose **Enable** for a new installation. If upgrading from 1.0 or 1.1, keep the lid open and click **Update**. If you dismissed the prompt, choose **Update background service** from the menu. Approve the administrator prompt.
4. Connect a physical monitor, keyboard and pointing device, then disconnect the charger. Click the display icon in the menu bar. Once it shows **Keeping Mac awake**, you can close the lid. Reopen the app after logging in if the icon is missing.

The root service starts at boot and can inhibit system sleep even with the lid open. Quitting the menu app leaves the service running. **To uninstall, open the lid, choose Disable and remove service, quit the app and move it to the Trash.**
