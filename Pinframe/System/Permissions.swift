import AppKit
import CoreGraphics
import PinframeCore

/// 屏幕录制权限：检查，以及没有权限时的说明窗口。
enum Permissions {
    static func hasScreenRecording() -> Bool {
        CGPreflightScreenCaptureAccess()
    }

    private static let requestedKey = "screenRecordingRequested"

    /// 启动时已经有权限，说明系统提示早就弹过了；记下来，以后没权限时直接显示说明窗口。
    static func noteIfAlreadyGranted() {
        if hasScreenRecording() { UserDefaults.standard.set(true, forKey: requestedKey) }
    }

    @MainActor
    static func presentScreenRecordingPrompt() {
        // 第一次只让系统弹它自己的权限提示，不再叠一个说明窗口；之后还要弹说明窗口引导去系统设置。
        // 每次都请求系统授权：授权被清掉后（tccutil reset、更新），这样才会把定影重新加进列表。
        let defaults = UserDefaults.standard
        let steps = PermissionPrompt.steps(requestedBefore: defaults.bool(forKey: requestedKey))
        defaults.set(true, forKey: requestedKey)
        if steps.requestSystem { CGRequestScreenCaptureAccess() }
        guard steps.showGuide else { return }
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = "定影需要屏幕录制权限"
        alert.informativeText = "截图需要这项权限。请在「系统设置 → 隐私与安全性 → 屏幕录制」里打开「定影」。打开后，可能需要退出并重新打开定影才会生效。\n\n如果「定影」已经是打开的（比如刚更新过），先把它关掉再打开。"
        alert.addButton(withTitle: "打开系统设置")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }
}
