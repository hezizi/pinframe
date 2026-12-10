import CoreGraphics
import Testing
@testable import PinframeCore

private let original = CGSize(width: 200, height: 100)

@Test func zoomKeepsAnchorFixed() {
    let f = PinZoom.zoomedFrame(current: CGRect(x: 100, y: 100, width: 200, height: 100), originalSize: original,
                                anchor: CGPoint(x: 150, y: 125), factor: 2)
    #expect(f == CGRect(x: 50, y: 75, width: 400, height: 200))
}

@Test func zoomStopsAtMax() {
    let f = PinZoom.zoomedFrame(current: CGRect(x: 0, y: 0, width: 800, height: 400), originalSize: original,
                                anchor: .zero, factor: 10)
    #expect(f.size == CGSize(width: 1000, height: 500))
}

@Test func zoomStopsAtTenPercent() {
    let big = CGSize(width: 2000, height: 1000)
    let f = PinZoom.zoomedFrame(current: CGRect(origin: .zero, size: big), originalSize: big, anchor: .zero, factor: 0.001)
    #expect(f.size == CGSize(width: 200, height: 100))
}

@Test func zoomStopsAtMinimumSide() {
    // 32×64 的贴图：10% 会小于 16 点，最小只能到 50%。
    let small = CGSize(width: 32, height: 64)
    let f = PinZoom.zoomedFrame(current: CGRect(origin: .zero, size: small), originalSize: small, anchor: .zero, factor: 0.01)
    #expect(f.size == CGSize(width: 16, height: 32))
}

@Test func scrollFactorDirectionAndPrecision() {
    #expect(PinZoom.scrollFactor(deltaY: 1, precise: false) > 1)
    #expect(PinZoom.scrollFactor(deltaY: -1, precise: false) < 1)
    #expect(abs(PinZoom.scrollFactor(deltaY: 10, precise: true) - 1.1) < 1e-9)
}

@Test func zoomPercentText() {
    #expect(PinZoom.percentText(scale: 1.5) == "150%")
    #expect(PinZoom.percentText(scale: 0.104) == "10%")
}

@Test func zoomOfLargePinStopsAtMaxSide() {
    // 整屏贴图（3440×1440 点）放到 500% 会超过窗口尺寸上限，长边停在 maxSide。
    let screen = CGSize(width: 3440, height: 1440)
    let f = PinZoom.zoomedFrame(current: CGRect(origin: .zero, size: screen), originalSize: screen,
                                anchor: .zero, factor: 10)
    #expect(f.width == PinZoom.maxSide)
    #expect(abs(f.height - 1440 * PinZoom.maxSide / 3440) < 1e-9)
}
