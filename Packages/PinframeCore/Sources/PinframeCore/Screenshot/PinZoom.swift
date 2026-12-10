import CoreGraphics
import Foundation

/// 贴图缩放：以鼠标所在点为中心，倍数相对截图原始大小（点）计算。
public enum PinZoom {
    public static let minScale: CGFloat = 0.1
    public static let maxScale: CGFloat = 5
    /// 缩小时宽、高都不小于这个点数，免得贴图小到找不到、点不中。
    public static let minSide: CGFloat = 16
    /// 放大时长边不超过这个点数。窗口尺寸上限是 10000 点，超过后窗口会被系统截断、图片变形；
    /// 整屏贴图放到 500% 也没有用处，还会占几百 MB 内存。
    public static let maxSide: CGFloat = 6000

    /// 缩放后的窗口 frame（全局坐标）。anchor 在窗口里的相对位置保持不变。
    public static func zoomedFrame(current: CGRect, originalSize: CGSize, anchor: CGPoint, factor: CGFloat) -> CGRect {
        let lowest = max(minScale, minSide / min(originalSize.width, originalSize.height))
        let highest = max(lowest, min(maxScale, maxSide / max(originalSize.width, originalSize.height)))
        let scale = min(max(current.width / originalSize.width * factor, lowest), highest)
        let size = CGSize(width: originalSize.width * scale, height: originalSize.height * scale)
        let rx = (anchor.x - current.minX) / current.width
        let ry = (anchor.y - current.minY) / current.height
        return CGRect(x: anchor.x - rx * size.width, y: anchor.y - ry * size.height,
                      width: size.width, height: size.height)
    }

    /// 滚轮一格约 10%；触控板的精细滚动按 1/10 折算。向上（deltaY > 0）放大。
    public static func scrollFactor(deltaY: CGFloat, precise: Bool) -> CGFloat {
        pow(1.1, precise ? deltaY / 10 : deltaY)
    }

    public static func percentText(scale: CGFloat) -> String {
        "\(Int((scale * 100).rounded()))%"
    }
}
