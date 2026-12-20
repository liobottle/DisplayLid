## 中文

**[下载 DisplayLid 1.2.1 · DMG](https://github.com/liobottle/DisplayLid/releases/download/v1.2.1/DisplayLid-1.2.1-arm64.dmg)** · [SHA-256 校验值](https://github.com/liobottle/DisplayLid/releases/download/v1.2.1/SHA256SUMS.txt) · [使用说明](https://github.com/liobottle/DisplayLid/blob/v1.2.1/README.md)

### 修复使用说明反复弹出的问题

启动、重新打开应用或完成服务授权后，不再自动显示使用说明。需要查看时，点菜单栏显示器图标 →「使用说明」。重复点击只会显示同一个窗口，可用「关闭」、左上角红色按钮或 Esc 关闭。

**从 1.2.0 升级**时，选择「仅退出菜单栏应用」，替换应用后重新打开即可。若旧说明框挡住操作，可在「活动监视器」中退出 `DisplayLid` 菜单栏进程。无需移除后台服务。合盖防睡眠和两种熄屏选项保持不变。

### 安装与升级

适用于搭载 Apple 芯片的 MacBook，要求 macOS 13 或更高版本。支持简体中文和英文。

本版未经 Developer ID 签名或 Apple 公证。请先核对来源和[校验值](https://github.com/liobottle/DisplayLid/releases/download/v1.2.1/SHA256SUMS.txt)，无法确认可信时请勿安装。可参阅 [Apple 安全说明](https://support.apple.com/zh-cn/102445)。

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

**[Download DisplayLid 1.2.1 · DMG](https://github.com/liobottle/DisplayLid/releases/download/v1.2.1/DisplayLid-1.2.1-arm64.dmg)** · [SHA-256 checksum](https://github.com/liobottle/DisplayLid/releases/download/v1.2.1/SHA256SUMS.txt) · [User guide](https://github.com/liobottle/DisplayLid/blob/v1.2.1/README.en.md)

### Fix for repeated help dialogs

DisplayLid no longer opens help automatically at launch, on reopen or after service authorization. Choose **How it works** from the display menu to open one reusable window. Dismiss it with **Close**, the red window button or Esc.

**Upgrading from 1.2.0** — Choose **Quit menu only**, replace the app and reopen it. If a stuck dialog blocks the menu, quit the `DisplayLid` menu process in Activity Monitor. Leave the background service installed. The lid policy and idle display settings are unchanged.

### Install or upgrade

For Apple Silicon MacBooks running macOS 13 or later. Available in English and Simplified Chinese.

This build has no Developer ID signature or Apple notarization. Check the source and [checksum](https://github.com/liobottle/DisplayLid/releases/download/v1.2.1/SHA256SUMS.txt) before installing. If you cannot verify the source, do not proceed. See [Apple’s safety guidance](https://support.apple.com/en-us/102445).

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
