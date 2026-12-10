import AppKit
import PinframeCore

/// 菜单栏图标和菜单。
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let loginItem = NSMenuItem(title: "登录时打开", action: nil, keyEquivalent: "")
    private let onScreenshot: () -> Void
    private let onQuit: () -> Void
    private let onMessage: (OutcomeMessage) -> Void

    init(onScreenshot: @escaping () -> Void, onQuit: @escaping () -> Void,
         onMessage: @escaping (OutcomeMessage) -> Void) {
        self.onScreenshot = onScreenshot
        self.onQuit = onQuit
        self.onMessage = onMessage
        super.init()
        buildMenu()
        statusItem.button?.image = StatusIconImage.template()
    }

    private func buildMenu() {
        menu.autoenablesItems = false
        menu.delegate = self

        let screenshotItem = NSMenuItem(title: "截图贴图…", action: #selector(screenshotChosen), keyEquivalent: "")
        // PrtSc 在 Mac 上就是 F13，不带修饰键。
        screenshotItem.keyEquivalent = String(Character(UnicodeScalar(NSF13FunctionKey)!))
        screenshotItem.keyEquivalentModifierMask = []
        screenshotItem.target = self
        loginItem.target = self
        loginItem.action = #selector(loginChosen)
        let folderItem = NSMenuItem(title: "打开「图片/定影」文件夹", action: #selector(folderChosen), keyEquivalent: "")
        folderItem.target = self
        let quitItem = NSMenuItem(title: "退出定影", action: #selector(quitChosen), keyEquivalent: "q")
        quitItem.target = self

        menu.addItem(screenshotItem)
        menu.addItem(.separator())
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(folderItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)
        statusItem.menu = menu
    }

    func menuWillOpen(_ menu: NSMenu) {
        loginItem.state = LoginItem.isEnabled ? .on : .off
    }

    @objc private func screenshotChosen() { onScreenshot() }

    @objc private func loginChosen() {
        do {
            try LoginItem.setEnabled(!LoginItem.isEnabled)
        } catch {
            onMessage(PinframeMessages.loginItemFailed(error.localizedDescription))
            return
        }
        if LoginItem.needsApproval {
            onMessage(PinframeMessages.loginItemNeedsApproval)
            LoginItem.openSystemSettings()
        }
    }

    @objc private func folderChosen() {
        let pictures = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
        let dir = PinframeNaming.outputDirectory(picturesDirectory: pictures)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dir)
    }

    @objc private func quitChosen() { onQuit() }
}
