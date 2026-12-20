# DisplayLid

[English](README.en.md) · 中文 · [GPL-3.0-only](LICENSE)

MacBook 不插电也能合盖使用外接屏。**连接外接屏时，可保留原来的熄屏时间，也可让电池和接电两种模式都永不自动熄屏。** 拔掉最后一台外接显示器，DisplayLid 会恢复系统睡眠。如果这时盖子仍然合着，它还会在确认断开后请求 Mac 睡眠。

**[下载 DisplayLid 1.2.1 · DMG](https://github.com/liobottle/DisplayLid/releases/download/v1.2.1/DisplayLid-1.2.1-arm64.dmg)** · [SHA-256 校验值](https://github.com/liobottle/DisplayLid/releases/download/v1.2.1/SHA256SUMS.txt)

| 当前状态 | 系统睡眠策略 |
| --- | --- |
| 电池供电、实体外接屏在线 | 提前暂停系统睡眠，合盖后继续使用外接屏 |
| 接入充电器或由显示器供电 | 交回 macOS 管理 |
| 拔掉外接屏、切换用户或退出登录 | 撤销自身设置的防睡眠开关 |
| 电量 ≤ 5%、系统报告严重过热或状态无法确认 | 停止阻止睡眠 |

> [!NOTE]
> 后台服务以 root 身份随系统启动，通过 `pmset` 控制**整台 Mac** 的睡眠。只要满足条件，开盖时也会生效，手动睡眠可能暂时不可用。默认保留闲置熄屏时间。收进包里前请拔掉显示器或扩展坞，确认 Mac 可以睡眠。

## 拖拽安装与升级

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

**使用说明与升级**　点菜单栏显示器图标 →「使用说明」即可查看，按 Esc 或点「关闭」即可退出。应用启动时不会自动弹出说明。从 1.2.0 升级只需退出菜单栏应用、替换并重新打开，保留原后台服务。

## 连接外接屏时的显示器计时

点菜单栏的显示器图标，在「连接外接屏时 · 不活跃时关闭显示器」下选择。

| 选项 | 连接实体外接屏时 | 拔掉最后一台外接屏后 |
| --- | --- | --- |
| **保留原设置**（默认） | 沿用「系统设置 → 锁屏」中的电池和接电计时 | 保留原设置 |
| **电池和电源适配器均设为“永不”** | 分别保存两个原值，再把两项都设为「永不」 | 分别恢复两个原值，下次连接时再次设为「永不」 |

例如，电池原设 2 分钟、接电原设 1 小时。选「永不」后，两项在外接屏连接期间都显示「永不」。拔屏或切回「保留原设置」后，电池恢复为 2 分钟，接电恢复为 1 小时。

显示器通过 USB-C 供电时，常亮选项仍然生效，系统睡眠由 macOS 管理。切换用户、退出登录或停用服务也会恢复计时。菜单会显示当前值。

这两项闲置熄屏计时也影响开盖时的内置屏。它们不改变合盖策略、屏保或密码等待时间。常亮会增加耗电，也可能推迟由熄屏触发的锁定。离开电脑时请主动锁屏。

### 卸载

退出菜单栏应用不会停止服务。先开盖，点菜单栏的显示器图标，选**「停用并移除服务」**并授权。确认服务已移除后，退出应用，将 DisplayLid 移到废纸篓。若已删除应用，可重新拖入应用后再移除服务。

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
external=1 ac=0 battery=80 lidClosed=0 hot=0 console=1 eligible=1 sleepDisabled=0 owned=0 displayMode=-1 displayBackup=0
```

- `external=1` 表示检测到实体外接屏。拔屏再检查一次，应该变为 `0`。若不变，先不要安装。
- `displayMode` 为 0 表示保留原设置，1 表示永不，-1 表示尚未安装服务或无法读取。`displayBackup=1` 表示已保存待恢复的两个计时。
- `eligible=1` 表示当前用户满足启用条件。硬件读数为 `-1` 表示无法确认。
- `sleepDisabled` 是系统实际开关，`owned` 表示本服务是否记录了需要撤销的更改。若前者为 1、后者为 0，请检查其他防睡眠工具。

## 从源码安装与验证

重新接好外接屏，用当前桌面用户运行以下命令。安装脚本会自行调用 `sudo`，无需给 `make` 加上 `sudo`。授权前可先阅读[安装脚本](scripts/service.sh)和[服务源码](src/main.m)。

```sh
make install
make status
```

在电池供电且符合条件时，确认 `sleepDisabled=1 owned=1`。合盖测试外接屏，再打开盖子，拔掉显示器，等几秒运行 `make status`。正常应看到 `external=0 sleepDisabled=0 owned=0`，各字段之间可能有其他读数。

服务随系统启动，仅为安装时的桌面用户启用。它不联网，不修改 sudoers。请避免同时运行多份防睡眠服务。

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
| `/private/var/db/local.displaylid.agent.mode` | 安装用户选择的显示器模式 |
| `/private/var/db/local.displaylid.agent.timers` | 待恢复的电池和接电计时，恢复后删除 |

[自动测试](tests/policy.c)覆盖 33,372 组输入和断开、重连、开盖、恢复等状态切换。测试不会更改电源设置，也无法代替真机合盖测试。

## 构建 DMG

在 Apple 芯片 Mac 上安装 Xcode 后运行以下命令。镜像和校验文件位于 `build/dist/`。

```sh
python3 -m venv build/tools
build/tools/bin/pip install -r packaging/requirements.txt
make dmg DMGBUILD=build/tools/bin/dmgbuild
```

## 许可证

本项目采用 [GNU General Public License v3.0 only](LICENSE)。
