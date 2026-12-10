import CoreGraphics
import Testing
@testable import PinframeCore

private let bounds = CGRect(x: 0, y: 0, width: 1000, height: 800)

@Test func dragRectIsNormalized() {
    #expect(SelectionEditing.rect(from: CGPoint(x: 300, y: 400), to: CGPoint(x: 100, y: 100), within: bounds)
            == CGRect(x: 100, y: 100, width: 200, height: 300))
}

@Test func dragRectIsClampedToScreen() {
    #expect(SelectionEditing.rect(from: CGPoint(x: 900, y: 700), to: CGPoint(x: 1200, y: 900), within: bounds)
            == CGRect(x: 900, y: 700, width: 100, height: 100))
}

@Test func resizeKeepsOppositeCorner() {
    let r = SelectionEditing.resize(CGRect(x: 100, y: 100, width: 200, height: 200), handle: .bottomRight,
                                    to: CGPoint(x: 500, y: 350), within: bounds)
    #expect(r == CGRect(x: 100, y: 100, width: 400, height: 250))
}

@Test func resizePastOppositeCornerFlips() {
    let r = SelectionEditing.resize(CGRect(x: 100, y: 100, width: 200, height: 200), handle: .topLeft,
                                    to: CGPoint(x: 400, y: 50), within: bounds)
    #expect(r == CGRect(x: 300, y: 50, width: 100, height: 250))
}

@Test func moveStopsAtEdges() {
    let r = SelectionEditing.move(CGRect(x: 800, y: 600, width: 150, height: 150), by: CGVector(dx: 200, dy: -700),
                                  within: bounds)
    #expect(r == CGRect(x: 850, y: 0, width: 150, height: 150))
}

@Test func clickToleranceIsThreePoints() {
    #expect(SelectionEditing.clickTolerance == 3)
}

/// 拖角把选区缩小时停在 32×32，不会小到被当成误操作而整个消失。
@Test func resizeStopsAtMinimumSize() {
    let r = SelectionEditing.resize(CGRect(x: 100, y: 100, width: 200, height: 200), handle: .bottomRight,
                                    to: CGPoint(x: 110, y: 120), within: bounds)
    #expect(r == CGRect(x: 100, y: 100, width: 32, height: 32))
}

@Test func resizeTopLeftStopsAtMinimumSize() {
    let r = SelectionEditing.resize(CGRect(x: 100, y: 100, width: 200, height: 200), handle: .topLeft,
                                    to: CGPoint(x: 300, y: 290), within: bounds)
    #expect(r == CGRect(x: 268, y: 268, width: 32, height: 32))
}

/// 固定的那个角贴着屏幕边、往屏幕外没有 32 pt 的空间时，选区留在屏幕内。
@Test func resizeMinimumStaysOnScreen() {
    let r = SelectionEditing.resize(CGRect(x: 900, y: 700, width: 100, height: 100), handle: .bottomRight,
                                    to: CGPoint(x: 1000, y: 800), within: bounds)
    #expect(r == CGRect(x: 900, y: 700, width: 100, height: 100))
    let s = SelectionEditing.resize(CGRect(x: 0, y: 0, width: 100, height: 100), handle: .topLeft,
                                    to: CGPoint(x: 100, y: 100), within: bounds)
    #expect(s == CGRect(x: 68, y: 68, width: 32, height: 32))
}
