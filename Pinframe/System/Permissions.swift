import AppKit
import CoreGraphics
import PinframeCore

/// 屏幕录制权限：检查，以及没有权限时的说明窗口。
enum Permissions {
    static func hasScreenRecording() -> Bool {
        CGPreflightScreenCaptureAccess()
    }

    private static let requestedKey = "screenRecordingRequested"

    /// 这次启动后是否已经请求过系统授权。系统每次启动只受理一次请求，之后再调用什么也不会发生。
    @MainActor private static var requestedThisLaunch = false

    /// 启动时已经有权限，说明系统提示早就弹过了；记下来，以后没权限时直接显示说明窗口。
    static func noteIfAlreadyGranted() {
        if hasScreenRecording() { UserDefaults.standard.set(true, forKey: requestedKey) }
    }

    /// 从说明窗口的「重新打开定影」启动的：马上请求系统授权，把定影加回「屏幕录制」列表。
    @MainActor
    static func requestIfRelaunched() {
        guard CommandLine.arguments.contains(PermissionPrompt.relaunchArgument), !hasScreenRecording() else { return }
        requestSystem()
    }

    @MainActor
    static func presentScreenRecordingPrompt() {
        // 第一次只让系统弹它自己的权限提示，不再叠一个说明窗口；之后还要弹说明窗口引导去系统设置。
        // 每次启动后都请求一次系统授权：授权被清掉后（tccutil reset、更新），这样才会把定影重新加进列表。
        let steps = PermissionPrompt.steps(
            requestedBefore: UserDefaults.standard.bool(forKey: requestedKey),
            requestedThisLaunch: requestedThisLaunch
        )
        if steps.requestSystem { requestSystem() }
        guard steps.showGuide else { return }
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = "定影需要屏幕录制权限"
        alert.informativeText = "截图需要这项权限。请在「系统设置 → 隐私与安全性 → 屏幕录制」里打开「定影」。打开后，可能需要退出并重新打开定影才会生效。\n\n如果「定影」已经是打开的（比如刚更新过），先把它关掉再打开。"
        if steps.offerRelaunch {
            alert.informativeText += "\n\n如果列表里找不到「定影」，或者打开后还是不行（可以先选中它点「−」删掉），点「重新打开定影」，定影会重新打开并请求授权。"
        }
        alert.addButton(withTitle: "打开系统设置")
        if steps.offerRelaunch { alert.addButton(withTitle: "重新打开定影") }
        alert.addButton(withTitle: "取消")
        switch alert.runModal() {
        case .alertFirstButtonReturn:
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                NSWorkspace.shared.open(url)
            }
        case .alertSecondButtonReturn where steps.offerRelaunch:
            relaunch()
        default:
            break
        }
    }

    @MainActor
    private static func requestSystem() {
        UserDefaults.standard.set(true, forKey: requestedKey)
        requestedThisLaunch = true
        CGRequestScreenCaptureAccess()
    }

    /// 退出后重新打开定影，新进程带上 relaunchArgument，启动后马上请求系统授权。
    /// 等旧进程退出再打开，免得两个定影同时抢快捷键。
    @MainActor
    private static func relaunch() {
        let pid = ProcessInfo.processInfo.processIdentifier
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        // 路径作为 $0 传进去，不拼进命令里。
        task.arguments = [
            "-c",
            "while /bin/kill -0 \(pid) 2>/dev/null; do /bin/sleep 0.2; done; /usr/bin/open -n \"$0\" --args \(PermissionPrompt.relaunchArgument)",
            Bundle.main.bundlePath,
        ]
        do {
            try task.run()
        } catch {
            return
        }
        NSApp.terminate(nil)
    }
}
