import CoreGraphics

/// 从整屏截图裁出选区。
public enum ImageCrop {
    /// 把选区画进一块只有选区大小的新位图。不能直接用 cropping(to:)：它的结果引用着整张原图，
    /// 每张贴图都会把整块屏幕的像素（Retina 屏几十 MB）一直留在内存里。
    /// rect 是像素坐标，原点左上（和 cropping(to:) 一致）。
    public static func copy(of image: CGImage, in rect: CGRect) -> CGImage? {
        let width = Int(rect.width), height = Int(rect.height)
        guard width > 0, height > 0 else { return nil }
        let space = image.colorSpace.flatMap { $0.model == .rgb ? $0 : nil }
            ?? CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                                      | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        ctx.interpolationQuality = .none
        // 位图原点在左下：把原图整体平移，让选区正好落在 (0, 0, width, height)。
        ctx.draw(image, in: CGRect(x: -rect.minX, y: rect.maxY - CGFloat(image.height),
                                   width: CGFloat(image.width), height: CGFloat(image.height)))
        return ctx.makeImage()
    }
}
