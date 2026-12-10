import AppKit
import Carbon.HIToolbox
import PinframeCore

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: StatusItemController!
    private var screenshot: ScreenshotController!
    private var hotKey: HotKey?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Permissions.noteIfAlreadyGranted()
        Permissions.requestIfRelaunched()
        let notifier = Notifier()
        screenshot = ScreenshotController(notifier: notifier)
        statusItem = StatusItemController(
            onScreenshot: { [weak self] in self?.screenshot.toggle() },
            onQuit: { NSApp.terminate(nil) },
            onMessage: { notifier.post($0) }
        )
        // ⌥⌘Z：和声影的 ⌥⌘R 用同一组修饰键。
        hotKey = HotKey(keyCode: UInt32(kVK_ANSI_Z), modifiers: UInt32(cmdKey | optionKey), id: 1) { [weak self] in
            self?.screenshot.toggle()
        }
        if hotKey == nil {
            notifier.post(PinframeMessages.hotKeyUnavailable)
        }
    }
}
