// 生成 DMG 安装窗口的背景图：深色渐变底，定影图标外套取景角，琥珀色虚线箭头指向「应用程序」。
// 布局坐标（点，原点左上）要和 scripts/dmg-settings.py 里的图标位置一致。
// 用法：DMGBackgroundGenerator <输出目录>，写出 background.png 和 background@2x.png。
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum Layout {
    /// 窗口可视区约 640×500，画面都排在这里面。图标连同名字的范围（Finder 会多留一些边）
    /// 超出可视区就会出现滚动条，说明文件的名字最长，离右边和下边都要留够距离。
    static let window = CGSize(width: 640, height: 500)
    /// 整张背景画得比窗口大很多：用户拉大窗口或 Finder 能滚动时，露出来的也是深色而不是白底。
    static let canvas = CGSize(width: 1200, height: 900)
    static let app = CGPoint(x: 170, y: 200)
    static let applications = CGPoint(x: 470, y: 200)
    static let readme = CGPoint(x: 515, y: 360)
    /// Finder 画的图标名字，中线在图标中心下方约 80 点（120 点图标，13 号字，按实际截图量的）。
    static let labelOffset: CGFloat = 80
}

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let white = color(0xFFFFFF)
let amber = color(0xFFB020)

func font(_ size: CGFloat, weight: CGFloat) -> CTFont {
    let traits = [kCTFontWeightTrait: weight] as CFDictionary
    let attrs = [kCTFontFamilyNameAttribute: "PingFang SC", kCTFontTraitsAttribute: traits] as CFDictionary
    return CTFontCreateWithFontDescriptor(CTFontDescriptorCreateWithAttributes(attrs), size, nil)
}

func line(_ text: String, _ font: CTFont, _ color: CGColor, kern: CGFloat = 0) -> CTLine {
    let attrs: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        NSAttributedString.Key(kCTKernAttributeName as String): kern,
    ]
    return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attrs))
}

func width(of l: CTLine) -> CGFloat { CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil)) }

/// 在 y 向下的上下文里画一行字，baseline 是基线的 y。
func draw(_ l: CTLine, x: CGFloat, baseline: CGFloat, in ctx: CGContext) {
    ctx.saveGState()
    ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: x, y: baseline)
    CTLineDraw(l, ctx)
    ctx.restoreGState()
}

/// 四个圆角取景角，和图标里的取景角同一画法。
func viewfinder(around rect: CGRect, arm: CGFloat, radius r: CGFloat) -> CGPath {
    let p = CGMutablePath()
    for (sx, sy) in [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)] {
        let corner = CGPoint(x: rect.midX + sx * rect.width / 2, y: rect.midY + sy * rect.height / 2)
        p.move(to: CGPoint(x: corner.x, y: corner.y - sy * arm))
        p.addLine(to: CGPoint(x: corner.x, y: corner.y - sy * r))
        p.addQuadCurve(to: CGPoint(x: corner.x - sx * r, y: corner.y), control: corner)
        p.addLine(to: CGPoint(x: corner.x - sx * arm, y: corner.y))
    }
    return p
}

/// 名字光带：Finder 的名字浅色模式是黑字、深色模式是白字，改不了颜色。
/// 光带中间是中灰蓝，黑字白字对比度都在 4.5 左右；上下和左右两头淡进背景。
/// - Parameters:
///   - centerY: 光带中线，和名字中线对齐。
///   - xs: 左端透明、左端开始实心、右端结束实心、右端透明的四个 x。
func drawLabelBand(in ctx: CGContext, scale: CGFloat, centerY: CGFloat, xs: [CGFloat]) {
    let core: CGFloat = 22, fade: CGFloat = 16
    let rect = CGRect(x: xs[0], y: centerY - core / 2 - fade, width: xs[3] - xs[0], height: core + 2 * fade)
    let w = Int(rect.width * scale), h = Int(rect.height * scale)
    func smooth(_ t: CGFloat) -> CGFloat { let t = min(max(t, 0), 1); return t * t * (3 - 2 * t) }
    var pixels = [UInt8](repeating: 0, count: w * h)
    for row in 0..<h {
        let y = rect.minY + (CGFloat(row) + 0.5) / scale
        let dy = abs(y - centerY) - core / 2
        let vy = dy <= 0 ? 1 : smooth(1 - dy / fade)
        for col in 0..<w {
            let x = rect.minX + (CGFloat(col) + 0.5) / scale
            let vx = min(smooth((x - xs[0]) / (xs[1] - xs[0])), smooth((xs[3] - x) / (xs[3] - xs[2])))
            pixels[row * w + col] = UInt8((vx * vy * 255).rounded())
        }
    }
    let mask = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                         space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        .makeImage()!
    ctx.saveGState()
    ctx.clip(to: rect, mask: mask)
    ctx.setFillColor(color(0x6E7790))
    ctx.fill(rect)
    ctx.restoreGState()
}

/// 底：图标底板同款渐变（#2B3245 → #161A24，到 560 点为止，再往下保持最深色），上方中间叠一层亮光。
/// 逐像素算好直接写进位图，不用 CGGradient：它会加抖动噪点，背景图压缩不下来，DMG 会大出 1 MB。
func fillBackdrop(_ ctx: CGContext, scale: CGFloat) {
    let top: [CGFloat] = [0x2B, 0x32, 0x45], bottom: [CGFloat] = [0x16, 0x1A, 0x24], glow: [CGFloat] = [0x5A, 0x67, 0x88]
    let glowCenterX = Layout.window.width / 2, glowRadius: CGFloat = 360, glowAlpha: CGFloat = 0.35
    let pixels = ctx.data!.assumingMemoryBound(to: UInt8.self)
    for row in 0..<ctx.height {
        let y = (CGFloat(row) + 0.5) / scale
        let t = min(y / 560, 1)
        let base = (0..<3).map { top[$0] + (bottom[$0] - top[$0]) * t }
        for col in 0..<ctx.width {
            let x = (CGFloat(col) + 0.5) / scale
            let a = glowAlpha * max(0, 1 - hypot(x - glowCenterX, y) / glowRadius)
            let p = pixels + row * ctx.bytesPerRow + col * 4
            for c in 0..<3 { p[c] = UInt8((base[c] + (glow[c] - base[c]) * a).rounded()) }
            p[3] = 255
        }
    }
}

func render(scale: CGFloat) -> CGImage {
    let w = Int(Layout.canvas.width * scale), h = Int(Layout.canvas.height * scale)
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    fillBackdrop(ctx, scale: scale)
    // 之后都用点、原点左上来画。
    ctx.translateBy(x: 0, y: CGFloat(h))
    ctx.scaleBy(x: scale, y: -scale)
    let size = Layout.window

    // 两排名字下面的光带：上排横贯两个图标；下排只在右边，左边的快捷键提示留在深色上。
    drawLabelBand(in: ctx, scale: scale, centerY: Layout.app.y + Layout.labelOffset, xs: [0, 90, 550, 640])
    drawLabelBand(in: ctx, scale: scale, centerY: Layout.readme.y + Layout.labelOffset, xs: [355, 435, 640, 700])

    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // 取景角框住定影的图标和名字，像截图时框选的区域。
    let selection = CGRect(x: Layout.app.x - 82, y: Layout.app.y - 82, width: 164, height: 192)
    ctx.addPath(viewfinder(around: selection, arm: 24, radius: 9))
    ctx.setStrokeColor(white)
    ctx.setLineWidth(3)
    ctx.strokePath()

    // 琥珀色虚线箭头，从定影指向「应用程序」。
    let start = CGPoint(x: 268, y: Layout.app.y), tip = CGPoint(x: 392, y: Layout.app.y)
    let head: CGFloat = 18
    ctx.setStrokeColor(amber)
    ctx.setLineWidth(4)
    ctx.setLineDash(phase: 0, lengths: [10, 9])
    ctx.move(to: start)
    ctx.addLine(to: CGPoint(x: tip.x - head, y: tip.y))
    ctx.strokePath()
    ctx.setLineDash(phase: 0, lengths: [])
    ctx.setFillColor(amber)
    ctx.move(to: tip)
    ctx.addLine(to: CGPoint(x: tip.x - head, y: tip.y - 11))
    ctx.addLine(to: CGPoint(x: tip.x - head, y: tip.y + 11))
    ctx.closePath()
    ctx.fillPath()

    // 标题。
    let title = line("把「定影」拖进「应用程序」", font(22, weight: 0.3), white, kern: 1)
    draw(title, x: (size.width - width(of: title)) / 2, baseline: 66, in: ctx)

    // 底部提示，快捷键画成键帽。
    let hintFont = font(13, weight: 0)
    let muted = color(0xFFFFFF, 0.55)
    let before = line("装好后按", hintFont, muted)
    let key = line("PrtSc", font(12, weight: 0.2), color(0xFFFFFF, 0.9), kern: 1)
    let after = line("截图贴图", hintFont, muted)
    var x: CGFloat = 40
    let baseline: CGFloat = Layout.readme.y + Layout.labelOffset + 4  // 和说明文件的名字对齐
    draw(before, x: x, baseline: baseline, in: ctx)
    x += width(of: before) + 8
    let cap = CGRect(x: x, y: baseline - 15, width: width(of: key) + 14, height: 21)
    ctx.addPath(CGPath(roundedRect: cap, cornerWidth: 5, cornerHeight: 5, transform: nil))
    ctx.setFillColor(color(0xFFFFFF, 0.1))
    ctx.setStrokeColor(color(0xFFFFFF, 0.3))
    ctx.setLineWidth(1)
    ctx.drawPath(using: .fillStroke)
    draw(key, x: x + 7, baseline: baseline - 0.5, in: ctx)
    x = cap.maxX + 8
    draw(after, x: x, baseline: baseline, in: ctx)

    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, dpi: CGFloat, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    let props = [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi] as CFDictionary
    CGImageDestinationAddImage(dest, image, props)
    guard CGImageDestinationFinalize(dest) else { fatalError("写入失败：\(url.path)") }
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("用法：DMGBackgroundGenerator <输出目录>\n".data(using: .utf8)!)
    exit(2)
}
let dir = URL(filePath: CommandLine.arguments[1], directoryHint: .isDirectory)
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
writePNG(render(scale: 1), dpi: 72, to: dir.appending(path: "background.png"))
writePNG(render(scale: 2), dpi: 144, to: dir.appending(path: "background@2x.png"))
print("已生成 background.png 和 background@2x.png 到 \(dir.path)")
