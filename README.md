# DisplayLid

[English](README.en.md) · 中文 · [GPL-3.0-only](LICENSE)

MacBook 接上外接显示器后，即使用电池供电，也可以合盖继续工作。拔掉最后一台外接显示器，DisplayLid 会恢复系统睡眠。如果这时盖子仍然合着，它还会在确认断开后请求 Mac 睡眠。

| 当前状态 | DisplayLid 的操作 |
| --- | --- |
| 电池供电、实体外接屏在线 | 提前暂停系统睡眠，合盖后继续使用外接屏 |
| 接入充电器或由显示器供电 | 交回 macOS 管理 |
| 拔掉外接屏、切换用户或退出登录 | 撤销自身设置的防睡眠开关 |
| 电量 ≤ 5%、系统报告严重过热或状态无法确认 | 停止阻止睡眠 |

> [!IMPORTANT]
> 服务通过 `pmset` 控制**整台 Mac** 的睡眠。只要满足条件，开盖时也会生效，手动睡眠可能暂时不可用。它保留原来的闲置熄屏和锁屏时间。收进包里前请拔掉显示器或扩展坞，确认 Mac 可以睡眠。

## 直接安装

**[下载 macOS 安装包](https://github.com/liobottle/DisplayLid/releases/download/v1.0.0/DisplayLid-1.0.0-arm64.pkg)** · [卸载包](https://github.com/liobottle/DisplayLid/releases/download/v1.0.0/DisplayLid-Uninstaller-1.0.0-arm64.pkg) · [版本说明和校验值](https://github.com/liobottle/DisplayLid/releases/tag/v1.0.0)

安装包面向 Apple 芯片 MacBook，最低系统版本为 macOS 13。先卸载旧版本，登录要使用的账户，双击安装包并按提示授权。安装器提供简体中文和英文。服务安装后自动在后台运行，无需 Xcode、终端或重启，也没有应用图标。

两个包均未经 Developer ID 签名或 Apple 公证，macOS 可能会拦截。请核对来源和校验值，参阅 [Apple 安全说明](https://support.apple.com/zh-cn/102445)。若无法确认来源，请勿安装。

接好外接屏和键鼠，拔掉充电器，合盖测试。需要移除时，请开盖运行 **DisplayLid-Uninstaller**，在系统安装器里点按“安装”即可执行卸载。下面的编译步骤仅供希望从源码安装或检查硬件状态的用户使用。

## 从源码检查兼容性

适用于配备 Apple 芯片的 MacBook。需要 Xcode 或 Command Line Tools。原型在 M4 MacBook Air、macOS 27.3 上实测过电池合盖和开盖拔屏。其他机型、系统版本和扩展坞的兼容性有待验证。

1. 下载并解压本仓库，在终端进入包含 `Makefile` 的目录。
2. 接上外接显示器，准备好外接键盘和鼠标或触控板。若显示器通过 USB-C 给电脑供电，系统会显示 `ac=1`。
3. 运行下面两条命令。此时只会编译、测试和读取状态，不需要管理员权限。

```sh
make test
make status
```

拔掉充电器后，理想结果如下。电量、盖子状态等数值以本机为准。

```text
external=1 ac=0 battery=80 lidClosed=0 hot=0 console=1 eligible=1 sleepDisabled=0 owned=0
```

- `external=1` 表示检测到实体外接屏。拔屏再检查一次，应该变为 `0`。若不变，先不要安装。
- `eligible=1` 表示当前用户满足启用条件。硬件读数为 `-1` 表示无法确认。
- `sleepDisabled` 是系统实际开关，`owned` 表示本服务是否记录了需要撤销的更改。若前者为 1、后者为 0，请检查其他防睡眠工具。

## 从源码安装与验证

重新接好外接屏，用当前桌面用户运行以下命令。安装脚本会自行调用 `sudo`，无需给 `make` 加上 `sudo`。授权前可先阅读[安装脚本](scripts/service.sh)和[服务源码](src/main.m)。

```sh
make install
make status
```

在电池供电且符合条件时，确认 `sleepDisabled=1 owned=1`。合盖测试外接屏，再打开盖子，拔掉显示器，等几秒运行 `make status`。正常应看到 `external=0 sleepDisabled=0 owned=0`，各字段之间可能有其他读数。

服务随系统启动，仅为安装时的桌面用户启用。它不联网，不修改 sudoers。更新前请先用原版本卸载，避免多份服务同时控制同一个开关。

## 命令行卸载与故障恢复

```sh
make uninstall
```

卸载会停止服务，恢复它管理的睡眠开关，再移除程序和启动配置。删除源码目录无法停止已经安装的服务。

如果服务异常退出，系统睡眠开关可能仍然开启。先拔掉外接屏，运行卸载命令，然后检查 `pmset -g | grep SleepDisabled`。如果仍为 `1`，确认没有其他工具需要禁用睡眠后，可以手动恢复。

```sh
sudo pmset -a disablesleep 0
```

## 工作原理与限制

[检测代码](src/main.m)约每 0.75 秒读取一次 IOKit。它检查外接帧缓冲区、显示器身份信息和外部显示链路。AirPlay、Sidecar、虚拟屏和 DisplayLink 不属于已验证范围。部分扩展坞在关屏后可能仍报告显示器在线。macOS 更新也可能改变这些硬件属性。

[决策逻辑](src/policy.h)在合盖前就启用防睡眠。断开后先恢复开关，如果连续两次检测到盖子仍关闭且没有外接屏，执行前还会再次确认，然后请求 `pmset sleepnow`。如果另一个工具同时更改系统睡眠开关，服务无法可靠判断更改来自谁，请避免同时使用。

| 系统位置 | 用途 |
| --- | --- |
| `/Library/PrivilegedHelperTools/local.displaylid.agent` | 以 root 身份运行的本地程序 |
| `/Library/LaunchDaemons/local.displaylid.agent.plist` | launchd 启动配置和安装用户编号 |
| `/private/var/db/local.displaylid.agent.active` | 记录待恢复的更改，供重启或卸载时检查 |

[自动测试](tests/policy.c)覆盖 33,372 组输入和断开、重连、开盖、恢复等状态切换。测试不会更改电源设置，也无法代替真机合盖测试。

## 构建安装包

运行 `make package`，在 `build/packages/` 中获取安装包、卸载包和 SHA-256 校验文件。构建过程不会安装服务。[打包脚本](packaging/build.sh)会解包比对可执行文件、安装脚本和双语资源。

## 许可证

本项目采用 [GNU General Public License v3.0 only](LICENSE)。
