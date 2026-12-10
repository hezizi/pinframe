import CoreGraphics
import Testing
@testable import PinframeCore

/// 把图标画进 72×72 位图（4 倍），frame 绿、accent 红，返回读取设计坐标处像素的函数。
private func render() -> (CGFloat, CGFloat) -> (r: UInt8, g: UInt8, b: UInt8, a: UInt8) {
    let size = 72
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    PinframeIcon.draw(in: ctx, rect: CGRect(x: 0, y: 0, width: 72, height: 72), yAxisDown: false,
                      frameColor: CGColor(srgbRed: 0, green: 1, blue: 0, alpha: 1),
                      accentColor: CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
    return { x, y in
        let data = ctx.data!.assumingMemoryBound(to: UInt8.self)  // 闭包持有 ctx，位图内存才不会被释放
        // 位图内存第 0 行是图像顶部，正好对应设计稿 y 向下。
        let i = Int(y * 4) * size * 4 + Int(x * 4) * 4
        return (data[i], data[i + 1], data[i + 2], data[i + 3])
    }
}

@Test func cornerUsesFrameColor() {
    let p = render()(2, 4)
    #expect(p.g > 200 && p.r < 50 && p.a > 200)
}

@Test func pictureBorderUsesAccent() {
    let p = render()(5, 9)
    #expect(p.r > 200 && p.g < 50 && p.a > 200)
}

@Test func sunUsesAccent() {
    let p = render()(7.3, 8)
    #expect(p.r > 200 && p.a > 200)
}

@Test func mountainUsesAccent() {
    let p = render()(8.4, 11)
    #expect(p.r > 200 && p.a > 200)
}

@Test func skyInsidePictureIsEmpty() {
    #expect(render()(11, 7).a == 0)
}

@Test func gapBetweenFrameAndPictureIsEmpty() {
    #expect(render()(3.5, 9).a == 0)
}

@Test func designSizeIs18() {
    #expect(PinframeIcon.designSize == 18)
}
