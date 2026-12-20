## 中文

**[下载安装包 · Apple 芯片](https://github.com/liobottle/DisplayLid/releases/download/v1.0.0/DisplayLid-1.0.0-arm64.pkg)**　|　[卸载包](https://github.com/liobottle/DisplayLid/releases/download/v1.0.0/DisplayLid-Uninstaller-1.0.0-arm64.pkg)　|　[使用说明](https://github.com/liobottle/DisplayLid/blob/v1.0.0/README.md)

用电池供电的 MacBook 接上实体显示器后可以合盖工作。拔掉最后一台显示器、接入电源、电量降至 5% 或系统报告严重过热时，DisplayLid 会撤销防睡眠设置。

1. 适用于搭载 Apple 芯片的 MacBook，安装要求 macOS 13 或更高版本。原型在 M4 MacBook Air、macOS 27.3 上实测过。其他机型和扩展坞兼容性有待验证。
2. 请先卸载旧版。登录要使用的账户，双击 **DisplayLid-1.0.0-arm64.pkg**，按提示授权。安装器跟随系统语言，无需 Xcode 或重启。
3. 服务以 root 身份在后台运行，没有应用图标。生效时开盖也会暂停整机睡眠，原来的闲置熄屏和锁屏时间不变。放进包里前请拔掉扩展坞并确认能够睡眠。

> **签名说明**　两个包均未经 Developer ID 签名或 Apple 公证，macOS 可能阻止打开。请核对来源和 [SHA-256 校验值](https://github.com/liobottle/DisplayLid/releases/download/v1.0.0/SHA256SUMS.txt)，并参考 [Apple 安全说明](https://support.apple.com/zh-cn/102445)。若无法确认来源，请勿安装。

## English

**[Download for Apple Silicon](https://github.com/liobottle/DisplayLid/releases/download/v1.0.0/DisplayLid-1.0.0-arm64.pkg)** · [Uninstaller](https://github.com/liobottle/DisplayLid/releases/download/v1.0.0/DisplayLid-Uninstaller-1.0.0-arm64.pkg) · [User guide](https://github.com/liobottle/DisplayLid/blob/v1.0.0/README.en.md)

Use your MacBook with the lid closed on battery power while a physical monitor is connected. DisplayLid releases its sleep override when the last monitor disconnects, power is connected, battery reaches 5%, or macOS reports serious thermal pressure.

1. Requires an Apple Silicon MacBook running macOS 13 or later. The prototype was tested on an M4 MacBook Air running macOS 27.3. Other models and docks need testing.
2. Uninstall any previous version. Sign in as the intended user, open **DisplayLid-1.0.0-arm64.pkg** and approve installation. The installer follows your system language. No Xcode or restart required.
3. The service runs as root in the background without an app icon. Its system-wide override also affects sleep while the lid is open. Display and lock timers stay unchanged. Disconnect the dock and check that sleep is available before packing your Mac.

> **Signing**　Neither package has a Developer ID signature or Apple notarization. macOS may block them. Verify the source and [SHA-256 checksums](https://github.com/liobottle/DisplayLid/releases/download/v1.0.0/SHA256SUMS.txt) and review [Apple’s safety guidance](https://support.apple.com/en-us/102445). Do not install if you cannot establish trust.
