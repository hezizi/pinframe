import AppKit
import PinframeCore

/// 一张贴图：浮在普通窗口之上，可拖动、可缩放，右键复制、保存或删除。
@MainActor
final class PinWindow: NSPanel {
    let image: CGImage
    /// 截图所在屏幕的缩放倍数，保存 PNG 时写进 DPI。
    let scale: CGFloat
    /// 截图原始大小（点），缩放倍数相对它计算。
    private let originalSize: CGSize
    private let onCopy: (PinWindow) -> Void
    private let onSave: (PinWindow) -> Void
    private let onClose: (PinWindow) -> Void
    private let pinView: PinView

    init(image: CGImage, scale: CGFloat, frame: CGRect,
         onCopy: @escaping (PinWindow) -> Void, onSave: @escaping (PinWindow) -> Void,
         onClose: @escaping (PinWindow) -> Void) {
        self.image = image
        self.scale = scale
        self.originalSize = frame.size
        self.onCopy = onCopy
        self.onSave = onSave
        self.onClose = onClose
        self.pinView = PinView(image: image)
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        contentView = pinView
        pinView.menuProvider = { [weak self] in self?.contextMenu() }
        pinView.onZoom = { [weak self] factor in self?.zoom(by: factor) }
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    private func zoom(by factor: CGFloat) {
        let next = PinZoom.zoomedFrame(current: frame, originalSize: originalSize,
                                       anchor: NSEvent.mouseLocation, factor: factor)
        setFrame(next, display: true)
        invalidateShadow()
        pinView.showPercent(PinZoom.percentText(scale: next.width / originalSize.width))
    }

    private func contextMenu() -> NSMenu {
        let menu = NSMenu()
        let copy = NSMenuItem(title: "复制", action: #selector(copyChosen), keyEquivalent: "")
        copy.target = self
        let save = NSMenuItem(title: "保存", action: #selector(saveChosen), keyEquivalent: "")
        save.target = self
        let delete = NSMenuItem(title: "删除", action: #selector(deleteChosen), keyEquivalent: "")
        delete.target = self
        menu.addItem(copy)
        menu.addItem(save)
        menu.addItem(delete)
        return menu
    }

    @objc private func copyChosen() { onCopy(self) }
    @objc private func saveChosen() { onSave(self) }
    @objc private func deleteChosen() { onClose(self) }
}

/// 贴图内容：铺满窗口画截图，处理滚轮、捏合和右键，缩放时在中央显示百分比。
private final class PinView: NSView {
    var menuProvider: (() -> NSMenu?)?
    var onZoom: ((CGFloat) -> Void)?
    private let image: CGImage
    private let badge = NSTextField(labelWithString: "")
    private var hideBadge: DispatchWorkItem?

    init(image: CGImage) {
        self.image = image
        super.init(frame: .zero)
        badge.font = .monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
        badge.textColor = .white
        badge.alignment = .center
        badge.wantsLayer = true
        badge.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.7).cgColor
        badge.layer?.cornerRadius = 6
        badge.alphaValue = 0
        addSubview(badge)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var mouseDownCanMoveWindow: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: bounds)
    }

    override func layout() {
        super.layout()
        centerBadge()
    }

    override func scrollWheel(with event: NSEvent) {
        guard event.scrollingDeltaY != 0 else { return }
        onZoom?(PinZoom.scrollFactor(deltaY: event.scrollingDeltaY, precise: event.hasPreciseScrollingDeltas))
    }

    override func magnify(with event: NSEvent) {
        onZoom?(1 + event.magnification)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        menuProvider?()
    }

    func showPercent(_ text: String) {
        badge.stringValue = "  \(text)  "
        badge.sizeToFit()
        centerBadge()
        badge.alphaValue = 1
        hideBadge?.cancel()
        let work = DispatchWorkItem { [weak self] in
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.25
                self?.badge.animator().alphaValue = 0
            }
        }
        hideBadge = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    private func centerBadge() {
        let size = badge.fittingSize
        badge.frame = CGRect(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2,
                             width: size.width, height: size.height)
    }
}
