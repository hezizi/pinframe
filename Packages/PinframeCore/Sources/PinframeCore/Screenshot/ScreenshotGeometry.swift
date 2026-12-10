import CoreGraphics

/// 截图的像素换算。和录像不同：不取偶数，也没有 H.264 的尺寸上限。
public enum ScreenshotGeometry {
    /// 选区（点）对应的截图像素尺寸，用在框选时的尺寸标签上。
    public static func pixelSize(for rect: CGRect, scale: CGFloat) -> (width: Int, height: Int) {
        (Int((rect.width * scale).rounded()), Int((rect.height * scale).rounded()))
    }

    /// 从整屏图里裁选区用的像素矩形（原点左上）。四条边各自取整，并限制在图片范围内。
    public static func cropRect(for rectInDisplay: CGRect, scale: CGFloat, imageSize: CGSize) -> CGRect {
        func px(_ v: CGFloat, _ limit: CGFloat) -> CGFloat { min(max((v * scale).rounded(), 0), limit) }
        let minX = px(rectInDisplay.minX, imageSize.width), maxX = px(rectInDisplay.maxX, imageSize.width)
        let minY = px(rectInDisplay.minY, imageSize.height), maxY = px(rectInDisplay.maxY, imageSize.height)
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// 拍屏后这块屏幕有没有变：被拔掉（current 为 nil）、改了分辨率或缩放倍数，定格图就对不上了。
    public static func displayUnchanged(capturedFrame: CGRect, capturedScale: CGFloat,
                                        currentFrame: CGRect?, currentScale: CGFloat?) -> Bool {
        currentFrame == capturedFrame && currentScale == capturedScale
    }
}
