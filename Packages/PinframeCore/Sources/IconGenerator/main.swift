// 生成定影 App 图标：深色渐变圆角底板上画白色取景角，中间一张琥珀色线框图片（太阳和山）。
// 用法：IconGenerator <AppIcon.appiconset 目录>
import CoreGraphics
import PinframeCore
import Foundation
import ImageIO
import UniformTypeIdentifiers

func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

func renderIcon(pixels: Int) -> CGImage {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let size = CGFloat(pixels)
    let margin = size * 100 / 1024
    let plate = CGRect(x: margin, y: margin, width: size - 2 * margin, height: size - 2 * margin)
    let radius = plate.width * 0.225

    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: plate, cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.clip()
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [color(0x2B3245), color(0x161A24)] as CFArray, locations: [0, 1])!
    // CGContext 的 y 向上：maxY 是顶部。
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: plate.maxY), end: CGPoint(x: 0, y: plate.minY), options: [])
    ctx.restoreGState()

    let glyph = plate.width * 0.6
    let glyphRect = CGRect(x: plate.midX - glyph / 2, y: plate.midY - glyph / 2, width: glyph, height: glyph)
    PinframeIcon.draw(in: ctx, rect: glyphRect, yAxisDown: false,
                  frameColor: color(0xFFFFFF), accentColor: color(0xFFB020))
    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("写入失败：\(url.path)") }
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("用法：IconGenerator <AppIcon.appiconset 目录>\n".data(using: .utf8)!)
    exit(2)
}
let dir = URL(filePath: CommandLine.arguments[1], directoryHint: .isDirectory)
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        writePNG(renderIcon(pixels: points * scale), to: dir.appending(path: name))
        images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
let json = try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
try json.write(to: dir.appending(path: "Contents.json"))
print("已生成 \(images.count) 张图标到 \(dir.path)")
