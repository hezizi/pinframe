import CoreGraphics
import Foundation

/// 定影图标：四个圆角取景角（和声影一样），中间一张线框图片，里面有太阳和山。
/// 设计稿 18×18，y 向下（与设计文档第 5 节一致）。
public enum PinframeIcon {
    public static let designSize: CGFloat = 18

    /// - Parameters:
    ///   - yAxisDown: 目标坐标系 y 是否向下（翻转的 NSImage 为 true，普通 CGContext 为 false）。
    ///   - frameColor: 取景角颜色。
    ///   - accentColor: 图片外框、太阳和山的颜色。
    public static func draw(in ctx: CGContext, rect: CGRect, yAxisDown: Bool,
                            frameColor: CGColor, accentColor: CGColor) {
        let s = rect.width / designSize
        ctx.saveGState()
        defer { ctx.restoreGState() }
        if yAxisDown {
            ctx.translateBy(x: rect.minX, y: rect.minY)
            ctx.scaleBy(x: s, y: s)
        } else {
            ctx.translateBy(x: rect.minX, y: rect.maxY)
            ctx.scaleBy(x: s, y: -s)
        }
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        ctx.addPath(cornersPath)
        ctx.setStrokeColor(frameColor)
        ctx.setLineWidth(1.5)
        ctx.strokePath()

        // rect x=5 y=5.7 w=8 h=6.6 rx=1
        ctx.addPath(CGPath(roundedRect: CGRect(x: 5, y: 5.7, width: 8, height: 6.6),
                           cornerWidth: 1, cornerHeight: 1, transform: nil))
        ctx.setStrokeColor(accentColor)
        ctx.setLineWidth(1.2)
        ctx.strokePath()

        ctx.setFillColor(accentColor)
        ctx.fillEllipse(in: CGRect(x: 7.3 - 0.85, y: 8 - 0.85, width: 1.7, height: 1.7))
        ctx.addPath(mountainPath)
        ctx.fillPath()
    }

    /// M2 6V3.2Q2 2 3.2 2H6 M12 2h2.8Q16 2 16 3.2V6 M16 12v2.8q0 1.2-1.2 1.2H12 M6 16H3.2Q2 16 2 14.8V12
    private static let cornersPath: CGPath = {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 2, y: 6)); p.addLine(to: CGPoint(x: 2, y: 3.2))
        p.addQuadCurve(to: CGPoint(x: 3.2, y: 2), control: CGPoint(x: 2, y: 2)); p.addLine(to: CGPoint(x: 6, y: 2))
        p.move(to: CGPoint(x: 12, y: 2)); p.addLine(to: CGPoint(x: 14.8, y: 2))
        p.addQuadCurve(to: CGPoint(x: 16, y: 3.2), control: CGPoint(x: 16, y: 2)); p.addLine(to: CGPoint(x: 16, y: 6))
        p.move(to: CGPoint(x: 16, y: 12)); p.addLine(to: CGPoint(x: 16, y: 14.8))
        p.addQuadCurve(to: CGPoint(x: 14.8, y: 16), control: CGPoint(x: 16, y: 16)); p.addLine(to: CGPoint(x: 12, y: 16))
        p.move(to: CGPoint(x: 6, y: 16)); p.addLine(to: CGPoint(x: 3.2, y: 16))
        p.addQuadCurve(to: CGPoint(x: 2, y: 14.8), control: CGPoint(x: 2, y: 16)); p.addLine(to: CGPoint(x: 2, y: 12))
        return p
    }()

    /// M5.6 11.8 L8.4 9.1 L10.1 10.7 L11.1 9.8 L12.4 11.2 V11.8 Z
    private static let mountainPath: CGPath = {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 5.6, y: 11.8))
        p.addLine(to: CGPoint(x: 8.4, y: 9.1))
        p.addLine(to: CGPoint(x: 10.1, y: 10.7))
        p.addLine(to: CGPoint(x: 11.1, y: 9.8))
        p.addLine(to: CGPoint(x: 12.4, y: 11.2))
        p.addLine(to: CGPoint(x: 12.4, y: 11.8))
        p.closeSubpath()
        return p
    }()
}
