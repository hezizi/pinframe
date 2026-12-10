import AppKit

/// 框选遮罩用的透明窗口：无边框、最高层级、出现在所有桌面空间（含全屏应用）。
final class OverlayWindow: NSPanel {
    private let acceptsMouse: Bool

    init(frame: CGRect, acceptsMouse: Bool) {
        self.acceptsMouse = acceptsMouse
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        ignoresMouseEvents = !acceptsMouse
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        setFrame(frame, display: false)
    }

    override var canBecomeKey: Bool { acceptsMouse }
    override var canBecomeMain: Bool { false }
}

extension NSScreen {
    var displayID: UInt32 {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
