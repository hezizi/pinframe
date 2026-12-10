import CoreGraphics
import Testing
@testable import PinframeCore

private let mainScreen = CGRect(x: 0, y: 0, width: 1512, height: 982)
private let leftUpperScreen = CGRect(x: -1920, y: 982, width: 1920, height: 1080)

@Test func displayLocalRectOnMainScreen() {
    let r = CaptureGeometry.displayLocalRect(fromGlobal: CGRect(x: 100, y: 682, width: 200, height: 100),
                                             screenFrame: mainScreen)
    #expect(r == CGRect(x: 100, y: 200, width: 200, height: 100))
}

@Test func displayLocalRectOnNegativeSecondaryScreen() {
    let r = CaptureGeometry.displayLocalRect(fromGlobal: CGRect(x: -1820, y: 1962, width: 300, height: 100),
                                             screenFrame: leftUpperScreen)
    #expect(r == CGRect(x: 100, y: 0, width: 300, height: 100))
}

@Test func globalRectRoundTrips() {
    #expect(CaptureGeometry.globalRect(fromDisplayLocal: CGRect(x: 100, y: 200, width: 200, height: 100),
                                       screenFrame: mainScreen) == CGRect(x: 100, y: 682, width: 200, height: 100))
    #expect(CaptureGeometry.globalRect(fromDisplayLocal: CGRect(x: 100, y: 0, width: 300, height: 100),
                                       screenFrame: leftUpperScreen) == CGRect(x: -1820, y: 1962, width: 300, height: 100))
}

@Test func pixelAlignedSnapsEdges() {
    // 四条边各自对齐到半点：minX 10.3→10.5，maxX 110.56→110.5，minY 20.8→21，maxY 71.54→71.5
    #expect(CaptureGeometry.pixelAligned(CGRect(x: 10.3, y: 20.8, width: 100.26, height: 50.74), scale: 2,
                                         within: CGRect(x: 0, y: 0, width: 1512, height: 982))
            == CGRect(x: 10.5, y: 21, width: 100, height: 50.5))
}

@Test func pixelAlignedStaysInsideDisplay() {
    // 触控板给出 x = 100.25、右边贴着屏幕边缘 1512：对齐后不能超出屏幕。
    let r = CaptureGeometry.pixelAligned(CGRect(x: 100.25, y: 0, width: 1411.75, height: 100), scale: 2,
                                         within: CGRect(x: 0, y: 0, width: 1512, height: 982))
    #expect(r.minX == 100.5)
    #expect(r.maxX == 1512)
}

@Test func tinySelectionIsRejected() {
    #expect(CaptureGeometry.isAcceptable(CGRect(x: 0, y: 0, width: 31, height: 200)) == false)
    #expect(CaptureGeometry.isAcceptable(CGRect(x: 0, y: 0, width: 32, height: 32)) == true)
}
