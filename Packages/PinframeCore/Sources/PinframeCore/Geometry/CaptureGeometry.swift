import CoreGraphics

/// 选区坐标换算。
///
/// 两种坐标：
/// - 全局坐标：AppKit 屏幕坐标，原点在主屏左下角，y 向上，副屏可能为负。
/// - 显示器内坐标：某块显示器内，原点在左上角，y 向下，单位为点（ScreenCaptureKit 的 sourceRect 用这种）。
public enum CaptureGeometry {
    public static let minimumSelectionPoints: CGFloat = 32

    public static func displayLocalRect(fromGlobal rect: CGRect, screenFrame: CGRect) -> CGRect {
        CGRect(x: rect.minX - screenFrame.minX,
               y: screenFrame.maxY - rect.maxY,
               width: rect.width, height: rect.height)
    }

    public static func globalRect(fromDisplayLocal rect: CGRect, screenFrame: CGRect) -> CGRect {
        CGRect(x: rect.minX + screenFrame.minX,
               y: screenFrame.maxY - rect.maxY,
               width: rect.width, height: rect.height)
    }

    /// 四条边各自四舍五入到 1/scale 点，并限制在 bounds（该显示器）内。
    public static func pixelAligned(_ rect: CGRect, scale: CGFloat, within bounds: CGRect) -> CGRect {
        func snap(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat { min(max((v * scale).rounded() / scale, lo), hi) }
        let minX = snap(rect.minX, bounds.minX, bounds.maxX), maxX = snap(rect.maxX, bounds.minX, bounds.maxX)
        let minY = snap(rect.minY, bounds.minY, bounds.maxY), maxY = snap(rect.maxY, bounds.minY, bounds.maxY)
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    public static func isAcceptable(_ rect: CGRect) -> Bool {
        rect.width >= minimumSelectionPoints && rect.height >= minimumSelectionPoints
    }
}
