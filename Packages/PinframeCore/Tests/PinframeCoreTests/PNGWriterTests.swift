import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import PinframeCore

private func sampleImage(width: Int, height: Int) -> CGImage {
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(CGColor(red: 1, green: 0.5, blue: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    return ctx.makeImage()!
}

@Test func writesPNGWithRetinaDPI() throws {
    let dir = FileManager.default.temporaryDirectory.appending(path: "PNGWriterTests-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appending(path: "a/b/x.png")   // 父目录还不存在

    try PNGWriter.write(sampleImage(width: 30, height: 20), scale: 2, to: url)

    let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
    #expect(CGImageSourceGetType(source) as String? == "public.png")
    let props = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    #expect(props[kCGImagePropertyPixelWidth] as? Int == 30)
    #expect(props[kCGImagePropertyPixelHeight] as? Int == 20)
    #expect(props[kCGImagePropertyDPIWidth] as? Double == 144)
    #expect(props[kCGImagePropertyDPIHeight] as? Double == 144)
}

@Test func writeFailsWithReadableError() {
    // 父路径是一个普通文件，建不了目录。
    let file = FileManager.default.temporaryDirectory.appending(path: "PNGWriterTests-\(UUID().uuidString)")
    FileManager.default.createFile(atPath: file.path, contents: Data())
    defer { try? FileManager.default.removeItem(at: file) }
    #expect(throws: (any Error).self) {
        try PNGWriter.write(sampleImage(width: 4, height: 4), scale: 1, to: file.appending(path: "x.png"))
    }
}

@Test func encodesPNGDataWithRetinaDPI() throws {
    let data = try PNGWriter.pngData(sampleImage(width: 30, height: 20), scale: 2)

    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    #expect(CGImageSourceGetType(source) as String? == "public.png")
    let props = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    #expect(props[kCGImagePropertyPixelWidth] as? Int == 30)
    #expect(props[kCGImagePropertyPixelHeight] as? Int == 20)
    #expect(props[kCGImagePropertyDPIWidth] as? Double == 144)
    #expect(props[kCGImagePropertyDPIHeight] as? Double == 144)
}
