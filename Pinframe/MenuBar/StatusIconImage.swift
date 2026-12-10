import AppKit
import PinframeCore

/// 菜单栏图标：单色模板图，跟随菜单栏颜色。
enum StatusIconImage {
    static func template() -> NSImage {
        let size = NSSize(width: PinframeIcon.designSize, height: PinframeIcon.designSize)
        let image = NSImage(size: size, flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            PinframeIcon.draw(in: ctx, rect: rect, yAxisDown: true,
                              frameColor: NSColor.black.cgColor, accentColor: NSColor.black.cgColor)
            return true
        }
        image.isTemplate = true
        return image
    }
}
