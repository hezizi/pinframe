import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// 把截图按原始像素存成 PNG。DPI 写成 72 × scale，用「预览」打开时大小和屏幕上一致。
public enum PNGWriter {
    public struct WriteError: LocalizedError {
        public let message: String
        public var errorDescription: String? { message }
    }

    public static func write(_ image: CGImage, scale: CGFloat, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw WriteError(message: "无法创建文件 \(url.lastPathComponent)")
        }
        let dpi = 72 * scale
        CGImageDestinationAddImage(dest, image, [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            throw WriteError(message: "写入 \(url.lastPathComponent) 失败")
        }
    }
}
