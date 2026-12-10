import CoreGraphics
import Testing
@testable import PinframeCore

/// 4×4：左半红、右半蓝。
private func halves() -> CGImage {
    let ctx = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: 2, height: 4))
    ctx.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
    ctx.fill(CGRect(x: 2, y: 0, width: 2, height: 4))
    return ctx.makeImage()!
}

private func rgba(_ image: CGImage) -> [UInt8] {
    var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
    let ctx = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                        bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return bytes
}

@Test func cropCopyHasTheSelectedPixels() throws {
    let crop = try #require(ImageCrop.copy(of: halves(), in: CGRect(x: 2, y: 0, width: 2, height: 4)))
    #expect(crop.width == 2 && crop.height == 4)
    let px = rgba(crop)
    for i in stride(from: 0, to: px.count, by: 4) {
        #expect(Array(px[i..<i + 4]) == [0, 0, 255, 255])
    }
}

nonisolated(unsafe) private var sourcePixelsReleased = false

/// 像素放在自带释放回调的 data provider 里，原图被释放时回调会把标记置为 true。
private func trackedSource(width: Int, height: Int) -> CGImage {
    let size = width * height * 4
    let buffer = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16)
    buffer.initializeMemory(as: UInt8.self, repeating: 200, count: size)
    let provider = CGDataProvider(dataInfo: nil, data: buffer, size: size) { _, data, _ in
        data.deallocate()
        sourcePixelsReleased = true
    }!
    return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                   space: CGColorSpace(name: CGColorSpace.sRGB)!,
                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                   provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
}

@Test func cropCopyDoesNotKeepTheWholeImage() throws {
    // 贴图只应持有选区的像素：只剩裁剪结果时，整张全屏截图要能被释放。
    sourcePixelsReleased = false
    var crop: CGImage?
    do {
        let source = trackedSource(width: 64, height: 64)
        crop = ImageCrop.copy(of: source, in: CGRect(x: 0, y: 0, width: 8, height: 8))
    }
    #expect(crop?.width == 8)
    #expect(sourcePixelsReleased)
}

@Test func cropCopyUsesTopLeftOrigin() throws {
    // 4×4：上半绿、下半红（CGContext 原点在左下，上半是 y 2..4）。裁 (0,0,4,2) 应该拿到上半。
    let ctx = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: 4, height: 2))
    ctx.setFillColor(CGColor(srgbRed: 0, green: 1, blue: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 2, width: 4, height: 2))
    let crop = try #require(ImageCrop.copy(of: ctx.makeImage()!, in: CGRect(x: 0, y: 0, width: 4, height: 2)))
    #expect(crop.height == 2)
    let px = rgba(crop)
    for i in stride(from: 0, to: px.count, by: 4) {
        #expect(Array(px[i..<i + 4]) == [0, 255, 0, 255])
    }
}
