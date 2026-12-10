import AppKit
import PinframeCore

/// 一块屏幕上的框选界面。isFlipped = true，视图坐标就是显示器内坐标（原点左上）。
final class SelectionView: NSView {
    var scale: CGFloat = 2
    /// 拍下的定格画面，铺满整个视图，遮罩压暗的就是它。
    var backgroundImage: CGImage? { didSet { needsDisplay = true } }
    var onBeginDrag: (() -> Void)?
    var onConfirm: ((CGRect) -> Void)?
    var onCancel: (() -> Void)?

    private(set) var selection: CGRect?
    private enum Drag { case none, creating(CGPoint), resizing(SelectionHandle), moving(CGPoint) }
    private var drag = Drag.none
    private var mouseDownPoint = CGPoint.zero
    private var hadSelectionAtMouseDown = false

    private static let handleSize: CGFloat = 7
    private static let handleHitRadius: CGFloat = 8
    private static let buttonSize = CGSize(width: 88, height: 26)
    private static let buttonGap: CGFloat = 8

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func clearSelection() {
        selection = nil
        drag = .none
        needsDisplay = true
    }

    // MARK: - 绘制

    override func draw(_ dirtyRect: NSRect) {
        if let backgroundImage, let ctx = NSGraphicsContext.current?.cgContext {
            // 视图是翻转的（原点左上），CGImage 按左下原点绘制，先翻回来再画。
            ctx.saveGState()
            ctx.translateBy(x: 0, y: bounds.height)
            ctx.scaleBy(x: 1, y: -1)
            ctx.interpolationQuality = .none
            ctx.draw(backgroundImage, in: CGRect(origin: .zero, size: bounds.size))
            ctx.restoreGState()
        }
        let shade = NSBezierPath(rect: bounds)
        if let sel = selection {
            shade.append(NSBezierPath(rect: sel))
            shade.windingRule = .evenOdd
        }
        NSColor.black.withAlphaComponent(0.45).setFill()
        shade.fill()

        guard let sel = selection else { return }
        NSColor.white.setStroke()
        let border = NSBezierPath(rect: sel.insetBy(dx: -0.75, dy: -0.75))
        border.lineWidth = 1.5
        border.stroke()
        for corner in corners(of: sel).values {
            let r = CGRect(x: corner.x - Self.handleSize / 2, y: corner.y - Self.handleSize / 2,
                           width: Self.handleSize, height: Self.handleSize)
            NSColor.white.setFill()
            r.fill()
            NSColor(white: 0.33, alpha: 1).setStroke()
            NSBezierPath(rect: r).stroke()
        }
        drawSizeLabel(for: sel)
        let (cancel, start) = buttonRects(for: sel)
        drawButton(cancel, title: "取消 Esc", color: NSColor(white: 0.12, alpha: 0.88))
        drawButton(start, title: "贴图 ↩", color: .systemRed)
    }

    private func drawSizeLabel(for sel: CGRect) {
        // 与确认后裁图用同一个对齐后的选区，标签尺寸才和截图一致。
        let aligned = CaptureGeometry.pixelAligned(sel, scale: scale, within: bounds)
        let size = ScreenshotGeometry.pixelSize(for: aligned, scale: scale)
        let text = NSAttributedString(string: "\(size.width) × \(size.height)", attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium),
            .foregroundColor: NSColor.white,
        ])
        let textSize = text.size()
        var box = CGRect(x: sel.minX, y: sel.minY - textSize.height - 8, width: textSize.width + 10, height: textSize.height + 4)
        if box.minY < bounds.minY { box.origin.y = sel.minY + 4; box.origin.x += 4 }
        NSColor.black.withAlphaComponent(0.75).setFill()
        NSBezierPath(roundedRect: box, xRadius: 3, yRadius: 3).fill()
        text.draw(at: CGPoint(x: box.minX + 5, y: box.minY + 2))
    }

    private func drawButton(_ rect: CGRect, title: String, color: NSColor) {
        color.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).fill()
        let text = NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor.white,
        ])
        let s = text.size()
        text.draw(at: CGPoint(x: rect.midX - s.width / 2, y: rect.midY - s.height / 2))
    }

    /// 按钮放在选区下方居中；下方放不下时放到选区内底部。
    private func buttonRects(for sel: CGRect) -> (cancel: CGRect, start: CGRect) {
        let w = Self.buttonSize.width, h = Self.buttonSize.height, gap = Self.buttonGap
        let total = w * 2 + gap
        var y = sel.maxY + 10
        if y + h > bounds.maxY { y = sel.maxY - h - 10 }
        let x = min(max(sel.midX - total / 2, bounds.minX + 4), bounds.maxX - total - 4)
        return (CGRect(x: x, y: y, width: w, height: h), CGRect(x: x + w + gap, y: y, width: w, height: h))
    }

    private func corners(of r: CGRect) -> [SelectionHandle: CGPoint] {
        [.topLeft: CGPoint(x: r.minX, y: r.minY), .topRight: CGPoint(x: r.maxX, y: r.minY),
         .bottomLeft: CGPoint(x: r.minX, y: r.maxY), .bottomRight: CGPoint(x: r.maxX, y: r.maxY)]
    }

    // MARK: - 鼠标和键盘

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeKey()
        window?.makeFirstResponder(self)
        let p = convert(event.locationInWindow, from: nil)
        mouseDownPoint = p
        hadSelectionAtMouseDown = selection != nil

        if let sel = selection {
            let (cancel, start) = buttonRects(for: sel)
            if cancel.contains(p) { onCancel?(); return }
            if start.contains(p) { confirm(); return }
            if let handle = corners(of: sel).first(where: { hypot($0.value.x - p.x, $0.value.y - p.y) <= Self.handleHitRadius })?.key {
                drag = .resizing(handle)
                return
            }
            if sel.contains(p) {
                drag = .moving(p)
                return
            }
        }
        onBeginDrag?()
        selection = nil
        drag = .creating(p)
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        switch drag {
        case .none:
            return
        case .creating(let start):
            selection = SelectionEditing.rect(from: start, to: p, within: bounds)
        case .resizing(let handle):
            if let sel = selection {
                selection = SelectionEditing.resize(sel, handle: handle, to: p, within: bounds)
            }
        case .moving(let last):
            if let sel = selection {
                selection = SelectionEditing.move(sel, by: CGVector(dx: p.x - last.x, dy: p.y - last.y), within: bounds)
                drag = .moving(p)
            }
        }
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if case .creating = drag,
           hypot(p.x - mouseDownPoint.x, p.y - mouseDownPoint.y) <= SelectionEditing.clickTolerance,
           !hadSelectionAtMouseDown {
            selection = bounds   // 点一下不拖：选中整块屏幕
        } else if let sel = selection, !CaptureGeometry.isAcceptable(sel) {
            selection = nil      // 小于 32×32 视为误操作
        }
        drag = .none
        needsDisplay = true
    }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 53: onCancel?()                 // Esc
        case 36, 76: confirm()               // 回车、小键盘回车
        default: super.keyDown(with: event)
        }
    }

    private func confirm() {
        guard let sel = selection else { return }
        onConfirm?(sel)
    }
}
