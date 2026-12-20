// SPDX-License-Identifier: GPL-3.0-only
import AppKit

let chinese = Bundle.main.preferredLocalizations.first?.hasPrefix("zh") == true
func t(_ english: String, _ simplified: String) -> String { chinese ? simplified : english }

let contents = Bundle.main.bundleURL.appendingPathComponent("Contents")
let helper = contents.appendingPathComponent("Helpers/DisplayLidAgent")
let label = "local.displaylid.agent"
let plist = "/Library/LaunchDaemons/\(label).plist"
let tool = "/Library/PrivilegedHelperTools/\(label)"
let marker = "/private/var/db/\(label).active"
let modePath = "/private/var/db/\(label).mode"
let timerPath = "/private/var/db/\(label).timers"
func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: path) }
var installed: Bool { exists(plist) || exists(tool) || exists(marker) || exists(modePath) || exists(timerPath) }
var needsUpdate: Bool { exists(tool) && exists(plist) && !exists(modePath) }
var legacy: Bool {
    let files = try? FileManager.default.contentsOfDirectory(atPath: "/Library/LaunchDaemons")
    return files?.contains { $0.hasSuffix(".DisplayLid.plist") } == true
}

func readStatus(_ command: String = "--status") -> [String: Int] {
    let task = Process(), result = Pipe()
    task.executableURL = helper
    task.arguments = [command]
    task.standardOutput = result
    do { try task.run() } catch { return [:] }
    let data = result.fileHandleForReading.readDataToEndOfFile()
    task.waitUntilExit()
    guard task.terminationStatus == 0 else { return [:] }
    var fields = [String: Int]()
    for token in String(decoding: data, as: UTF8.self).split(whereSeparator: { $0.isWhitespace }) {
        let kv = token.split(separator: "=")
        if kv.count == 2 { fields[String(kv[0])] = Int(kv[1]) }
    }
    return fields
}

func message(_ s: [String: Int]) -> String {
    if !installed { return legacy ? t("Legacy service detected", "检测到早期服务") : t("Service off", "服务未启用") }
    if !exists(plist) || !exists(tool) { return t("Incomplete setup", "服务安装不完整") }
    if s["owned"] == 1 && s["sleepDisabled"] == 1 { return t("Keeping Mac awake", "正在阻止系统睡眠") }
    if s["sleepDisabled"] == 1 { return t("Sleep disabled by another tool", "其他工具已禁用睡眠") }
    if s["external"] == 0 { return t("Waiting for a monitor", "等待连接外接屏") }
    if s["ac"] == 1 { return t("On external power", "已接入电源") }
    if s["hot"] == 1 { return t("Paused for cooling", "过热保护中") }
    if let pct = s["battery"], (0...5).contains(pct) { return t("Low battery", "低电量保护中") }
    return t("System sleep available", "系统可正常睡眠")
}

// The privileged shell receives only a built-in script, fixed paths, a numeric UID
// and the digest of the exact helper bundled at build time. No input from the UI.
func command(_ enable: Bool, _ upgrade: Bool) -> String {
    let action = enable ? (upgrade ? "upgrade-app " : "install-app ") + expectedDigest + " \(getuid())" : "uninstall-root"
    let prefix = "cd /Applications/DisplayLid.app/Contents || exit 1\nset -- \(action)\n"
    return prefix + String(decoding: Data(base64Encoded: serviceSource)!, as: UTF8.self)
}

func adminScript(_ enable: Bool, _ upgrade: Bool = false) -> NSAppleScript? {
    let prompt = upgrade ? t("Update the DisplayLid background service.", "更新 DisplayLid 后台服务。") : enable
        ? t("Enable the DisplayLid background service.", "启用 DisplayLid 合盖后台服务。")
        : t("Remove the DisplayLid service and restore sleep.", "移除 DisplayLid 后台服务并恢复睡眠。")
    let escaped = command(enable, upgrade).replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
        .replacingOccurrences(of: "\n", with: "\\n")
    return NSAppleScript(source: "do shell script \"\(escaped)\" with administrator privileges with prompt \"\(prompt)\"")
}

// Help is a single, modeless window. Only the menu action presents it.
final class HelpPanel: NSPanel {
    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 440, height: 300),
                   styleMask: [.titled, .closable], backing: .buffered, defer: false)
        title = t("DisplayLid · How it works", "DisplayLid · 使用说明")
        isReleasedWhenClosed = false
        isRestorable = false
        hidesOnDeactivate = false
        let text = t(
            "On battery with a physical monitor connected, DisplayLid keeps the Mac awake even with the lid open. Unplug the monitor or dock before packing your Mac.\n\nChoose Never to keep displays on while a monitor is connected. Unplug it or select Keep original settings to restore both timers.\n\nQuitting the menu app leaves the service running. To uninstall, open the lid, choose Disable and remove service, then quit and delete the app.",
            "电池供电且连接实体外接屏时，开盖和合盖都会阻止系统睡眠。装包前请断开显示器或扩展坞，确认电脑已睡眠。\n\n选择“永不”会将电池和接电两项熄屏计时都设为永不。拔掉最后一台显示器或选择“保留原设置”后，两项分别恢复。\n\n退出菜单栏应用后，后台服务仍会运行。卸载前请开盖，选择“停用并移除服务”，再退出并删除应用。")
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = .systemFont(ofSize: 14)
        label.preferredMaxLayoutWidth = 392
        let height = ceil(label.intrinsicContentSize.height) + 8
        setContentSize(NSSize(width: 440, height: height + 94))
        label.frame = NSRect(x: 24, y: 70, width: 392, height: height)
        contentView?.addSubview(label)
        let dismiss = NSButton(title: t("Close", "关闭"), target: self, action: #selector(performClose(_:)))
        dismiss.bezelStyle = .rounded
        dismiss.frame = NSRect(x: 318, y: 16, width: 104, height: 34)
        dismiss.keyEquivalent = "\r"
        contentView?.addSubview(dismiss)
        center()
    }

    override func cancelOperation(_ sender: Any?) { close() }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { close() } else { super.keyDown(with: event) }
    }
}

class MenuController: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private lazy var helpPanel = HelpPanel()
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    let state = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let screen = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let displaySummary = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let keep = NSMenuItem(title: t("Keep original settings", "保留原设置"), action: #selector(selectMode(_:)), keyEquivalent: "")
    let never = NSMenuItem(title: t("Never on battery and power adapter", "电池和电源适配器均设为“永不”"), action: #selector(selectMode(_:)), keyEquivalent: "")
    let update = NSMenuItem(title: t("Update background service…", "更新后台服务…"), action: #selector(upgradeService), keyEquivalent: "")
    let toggle = NSMenuItem(title: "", action: #selector(change), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.button?.image = NSImage(systemSymbolName: "display", accessibilityDescription: "DisplayLid")
        if item.button?.image == nil { item.button?.title = "DL" }
        menu.delegate = self
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        menu.addItem(withTitle: "DisplayLid  \(version)", action: nil, keyEquivalent: "")
        menu.addItem(state)
        menu.addItem(screen)
        menu.addItem(.separator())
        menu.addItem(withTitle: t("Turn display off when idle · Monitor connected", "连接外接屏时 · 不活跃时关闭显示器"), action: nil, keyEquivalent: "")
        for option in [keep, never] {
            option.target = self
            menu.addItem(option)
        }
        menu.addItem(displaySummary)
        menu.addItem(.separator())
        update.target = self
        menu.addItem(update)
        toggle.target = self
        menu.addItem(toggle)
        menu.addItem(withTitle: t("How it works…", "使用说明…"), action: #selector(info), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: t("Quit menu only", "仅退出菜单栏应用"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        refresh()
        handleLaunch(inApplications: inApplications, installed: installed, needsUpdate: needsUpdate, legacy: legacy)
    }

    func handleLaunch(inApplications: Bool, installed: Bool, needsUpdate: Bool, legacy: Bool) {
        if !inApplications {
            alert(t("Drag DisplayLid to Applications", "请将 DisplayLid 拖入“应用程序”"),
                  t("Open DisplayLid from Applications to set up the service.", "请从“应用程序”打开 DisplayLid，再启用后台服务。"))
            NSApp.terminate(nil)
        } else if !installed {
            if legacy { warnLegacy() } else { change() }
        } else if needsUpdate {
            upgradeService()
        }
    }

    var inApplications: Bool { Bundle.main.bundleURL.path == "/Applications/DisplayLid.app" }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // A reopen event can arrive while a setup prompt is active.
        return false
    }
    func menuWillOpen(_ menu: NSMenu) { refresh() }
    func refresh() {
        let s = readStatus()
        state.title = message(s)
        item.button?.toolTip = "DisplayLid · " + state.title
        let monitor = s["external"] == 1 ? t("Monitor connected", "已连接外接屏") :
            (s["external"] == 0 ? t("No monitor", "未连接外接屏") : t("Unknown display", "显示状态未知"))
        let power = s["ac"] == 1 ? t("External power", "外接电源") :
            (s["ac"] == 0 ? t("Battery", "电池供电") : t("Unknown power", "供电状态未知"))
        screen.title = monitor + "  ·  " + power
        let mode = s["displayMode"] ?? -1
        keep.state = mode == 0 ? .on : .off
        never.state = mode == 1 ? .on : .off
        update.isHidden = !needsUpdate
        if needsUpdate {
            displaySummary.title = t("Update the service to use these options", "请先更新后台服务")
        } else if mode < 0 {
            displaySummary.title = installed ? t("Preference unavailable for this user", "当前用户无法设置") : t("Enable the service first", "请先启用服务")
        } else {
            let timers = readStatus("--timers")
            func duration(_ value: Int) -> String {
                value == 0 ? t("Never", "永不") : t("\(value) min", "\(value) 分钟")
            }
            if let b = timers["battery"], let a = timers["ac"] {
                displaySummary.title = t("Battery: ", "电池 ") + duration(b) + t("  ·  Adapter: ", "  ·  接电 ") + duration(a)
            } else {
                displaySummary.title = t("Timers unavailable", "无法读取显示器计时")
            }
            if mode == 1 && s["external"] == 0 && s["displayBackup"] == 0 {
                displaySummary.title = t("Applies when a monitor connects", "连接外接屏后生效")
            }
        }
        toggle.title = installed ? t("Disable and remove service…", "停用并移除服务…") : t("Enable service…", "启用服务…")
    }

    @objc func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item === keep || item === never { return keep.state == .on || never.state == .on }
        return true
    }

    @objc func selectMode(_ sender: NSMenuItem) {
        guard sender.state != .on else { return }
        let task = Process()
        task.executableURL = helper
        task.arguments = ["--display-mode", sender === never ? "never" : "keep"]
        do { try task.run(); task.waitUntilExit() } catch {
            alert("DisplayLid", error.localizedDescription)
            return
        }
        refresh()
        if task.terminationStatus != 0 {
            alert("DisplayLid", t("Could not save the display setting.", "无法保存显示器设置。"))
        }
    }

    @discardableResult func alert(_ title: String, _ body: String, action: String? = nil) -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = body
        a.addButton(withTitle: action ?? t("OK", "好"))
        if action != nil { a.addButton(withTitle: t("Cancel", "取消")).keyEquivalent = "\u{1b}" }
        return a.runModal() == .alertFirstButtonReturn
    }

    func warnLegacy() {
        alert(state.title, t("Remove the prototype using its original uninstaller before enabling this version.", "请先使用原来的卸载脚本移除早期服务，再启用此版本。"))
    }

    @objc func info() {
        NSApp.activate(ignoringOtherApps: true)
        helpPanel.makeKeyAndOrderFront(nil)
    }

    @objc func upgradeService() {
        guard inApplications && needsUpdate else { return }
        guard readStatus()["lidClosed"] == 0 else {
            alert(t("Open the lid first", "请先开盖"), t("Open the lid, then choose Update background service from the menu.", "开盖后，在菜单栏选择“更新后台服务”。"))
            return
        }
        guard alert(t("Update DisplayLid service?", "更新 DisplayLid 后台服务？"),
                    t("Keep the lid open. The service will restart to add display timer controls. Your existing timers will be kept.", "请保持开盖。后台服务将重启以支持显示器计时选项，默认保留原设置。"),
                    action: t("Update", "更新")) else { return }
        performChange(true, upgrade: true)
    }

    @objc func change() {
        guard inApplications else { return }
        let enable = !installed
        let s = readStatus()
        if enable && legacy { warnLegacy(); return }
        if enable && (s.isEmpty || s["sleepDisabled"] == 1) {
            alert(t("Cannot enable DisplayLid", "暂时无法启用"), t("Check the helper and quit other sleep managers first.", "请检查应用是否完整，并先退出其他防睡眠工具。"))
            return
        }
        if !enable && s["lidClosed"] == 1 {
            alert(t("Open the lid first", "请先打开屏幕盖"), t("Your Mac may sleep when the service stops.", "停用服务后 Mac 可能立即睡眠。"))
            return
        }
        let title = enable ? t("Enable DisplayLid?", "启用 DisplayLid？") : t("Remove the service?", "停用并移除后台服务？")
        let detail = enable ? t(
            "A root service starts at boot. On battery with an external monitor it blocks system sleep, even with the lid open. Unplugging the monitor restores sleep. Use the display menu to remove the service.",
            "将安装随系统启动的管理员级后台服务。使用电池并连接外接屏时，开盖和合盖都会暂停系统睡眠。拔屏后恢复。可在菜单栏的显示器图标中移除服务。") :
            t("Restore normal sleep and remove the startup service. You can enable it again from this menu.", "恢复正常睡眠并删除启动服务。以后可从菜单重新启用。")
        guard alert(title, detail, action: enable ? t("Enable", "启用") : t("Remove", "移除")) else { return }
        performChange(enable)
    }

    func performChange(_ enable: Bool, upgrade: Bool = false) {
        var error: NSDictionary?
        guard let script = adminScript(enable, upgrade) else { return }
        _ = script.executeAndReturnError(&error)
        refresh()
        if let e = error {
            if (e[NSAppleScript.errorNumber] as? Int) == -128 { return }
            alert(t("Service change failed", "服务操作失败"), e[NSAppleScript.errorMessage] as? String ?? "DisplayLid")
        } else if !enable { alert(t("Service removed", "服务已移除"), t("Quit the menu before moving DisplayLid to the Trash.", "若要卸载应用，请退出菜单栏应用后将 DisplayLid 移到废纸篓。")) }
    }
}

#if HELP_PANEL_TEST
runHelpPanelTests()
#else
if CommandLine.arguments.contains("--check") {
    guard !readStatus().isEmpty else { exit(1) }
    for (enable, upgrade) in [(true, false), (true, true), (false, false)] {
        var error: NSDictionary?
        guard adminScript(enable, upgrade)?.compileAndReturnError(&error) == true else {
            print(error ?? [:]); exit(2)
        }
    }
    print(t("Enable service", "启用服务"))
    exit(0)
}

let app = NSApplication.shared
let controller = MenuController()
app.delegate = controller
app.run()
#endif
