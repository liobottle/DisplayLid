// SPDX-License-Identifier: GPL-3.0-only
import AppKit

private final class Probe: MenuController {
    var helpRequests = 0
    var setupRequests = 0
    var upgradeRequests = 0
    override func info() { helpRequests += 1 }
    override func change() { setupRequests += 1 }
    override func upgradeService() { upgradeRequests += 1 }
}

func runHelpPanelTests() {
    let app = NSApplication.shared
    let controller = Probe()
    controller.handleLaunch(inApplications: true, installed: true, needsUpdate: false, legacy: false)
    for visible in [true, false, false] {
        precondition(!controller.applicationShouldHandleReopen(app, hasVisibleWindows: visible))
    }
    precondition(controller.helpRequests == 0)
    precondition(controller.setupRequests == 0 && controller.upgradeRequests == 0)
    controller.handleLaunch(inApplications: true, installed: false, needsUpdate: false, legacy: false)
    controller.handleLaunch(inApplications: true, installed: true, needsUpdate: true, legacy: false)
    precondition(controller.setupRequests == 1 && controller.upgradeRequests == 1)
    precondition(controller.helpRequests == 0)

    let panel = HelpPanel()
    let views = panel.contentView!.subviews
    let closeButton = views.compactMap { $0 as? NSButton }.first!
    let text = views.compactMap { $0 as? NSTextField }.first!
    precondition(text.frame.height >= 80 && text.frame.height < 650)
    precondition(!panel.isRestorable && !panel.isReleasedWhenClosed)
    panel.setFrameOrigin(NSPoint(x: -30000, y: -30000))
    for _ in 0..<2 {
        panel.orderFront(nil)
        precondition(panel.isVisible && app.modalWindow == nil)
        closeButton.performClick(nil)
        precondition(!panel.isVisible)
        panel.orderFront(nil)
        panel.standardWindowButton(.closeButton)!.performClick(nil)
        precondition(!panel.isVisible)
        panel.orderFront(nil)
        let escape = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
            timestamp: 0, windowNumber: panel.windowNumber, context: nil, characters: "\u{1b}",
            charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53)!
        panel.keyDown(with: escape)
        precondition(!panel.isVisible)
    }
    print("Passed launch, reopen, setup, upgrade, modeless help and repeated dismissal tests.")
}
