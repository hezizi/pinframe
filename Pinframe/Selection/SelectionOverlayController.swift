import AppKit
import PinframeCore

/// 每块屏幕盖一层框选遮罩；在一块屏幕上开始拖时清掉其他屏幕上的选区。
@MainActor
final class SelectionOverlayController {
    private let onConfirm: (Selection) -> Void
    private let onCancel: () -> Void
    private var overlays: [(screen: NSScreen, window: OverlayWindow, view: SelectionView)] = []
    /// 框选前在前台的应用，框选结束后把焦点还给它。
    private var previousApp: NSRunningApplication?

    init(onConfirm: @escaping (Selection) -> Void, onCancel: @escaping () -> Void) {
        self.onConfirm = onConfirm
        self.onCancel = onCancel
    }

    /// backgrounds：每块屏幕的定格画面，key 是 displayID。
    func show(backgrounds: [UInt32: CGImage]) {
        hide()
        let front = NSWorkspace.shared.frontmostApplication
        previousApp = front == .current ? nil : front
        for screen in NSScreen.screens {
            let window = OverlayWindow(frame: screen.frame, acceptsMouse: true)
            let view = SelectionView(frame: CGRect(origin: .zero, size: screen.frame.size))
            view.scale = screen.backingScaleFactor
            view.backgroundImage = backgrounds[screen.displayID]
            view.onBeginDrag = { [weak self, weak view] in self?.clearSelections(except: view) }
            view.onCancel = { [weak self] in self?.onCancel() }
            view.onConfirm = { [weak self, weak view, weak window] rect in
                guard let view, let window else { return }
                self?.confirm(rect, in: view, window: window, on: screen)
            }
            window.contentView = view
            window.orderFrontRegardless()
            overlays.append((screen, window, view))
        }
        NSApp.activate()
        let mouse = NSEvent.mouseLocation
        let target = overlays.first { $0.screen.frame.contains(mouse) } ?? overlays.first
        target?.window.makeKey()
        target?.window.makeFirstResponder(target?.view)
    }

    func hide() {
        overlays.forEach { $0.window.close() }
        overlays.removeAll()
        previousApp?.activate()
        previousApp = nil
    }

    private func clearSelections(except keep: SelectionView?) {
        for overlay in overlays where overlay.view !== keep {
            overlay.view.clearSelection()
        }
    }

    /// 视图坐标 → 窗口 → 全局屏幕坐标 → 显示器内坐标，用 CaptureGeometry 里有测试的换算，
    /// 不依赖"遮罩窗口正好盖满屏幕"这个假设。
    private func confirm(_ rect: CGRect, in view: SelectionView, window: NSWindow, on screen: NSScreen) {
        let scale = screen.backingScaleFactor
        let global = window.convertToScreen(view.convert(rect, to: nil))
        let local = CaptureGeometry.displayLocalRect(fromGlobal: global, screenFrame: screen.frame)
        onConfirm(Selection(displayID: screen.displayID,
                            rectInDisplay: CaptureGeometry.pixelAligned(
                                local, scale: scale, within: CGRect(origin: .zero, size: screen.frame.size)),
                            screenFrame: screen.frame,
                            scale: scale))
    }
}
