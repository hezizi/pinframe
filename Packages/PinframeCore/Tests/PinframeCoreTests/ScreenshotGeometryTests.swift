import CoreGraphics
import Testing
@testable import PinframeCore

@Test func screenshotPixelSizeIsNotEvenedOrCapped() {
    #expect(ScreenshotGeometry.pixelSize(for: CGRect(x: 0, y: 0, width: 100.5, height: 33), scale: 2) == (201, 66))
    #expect(ScreenshotGeometry.pixelSize(for: CGRect(x: 0, y: 0, width: 3000, height: 2000), scale: 2) == (6000, 4000))
}

@Test func cropRectOnRetina() {
    #expect(ScreenshotGeometry.cropRect(for: CGRect(x: 10.5, y: 20, width: 100, height: 50), scale: 2,
                                        imageSize: CGSize(width: 3024, height: 1964))
            == CGRect(x: 21, y: 40, width: 200, height: 100))
}

@Test func cropRectOnNonRetina() {
    #expect(ScreenshotGeometry.cropRect(for: CGRect(x: 10, y: 20, width: 100, height: 50), scale: 1,
                                        imageSize: CGSize(width: 1920, height: 1080))
            == CGRect(x: 10, y: 20, width: 100, height: 50))
}

@Test func cropRectClampedToImage() {
    // 选区贴着右下角，图片比点数×scale 小 1 像素时也不越界。
    #expect(ScreenshotGeometry.cropRect(for: CGRect(x: 1412, y: 882, width: 100, height: 100), scale: 2,
                                        imageSize: CGSize(width: 3023, height: 1963))
            == CGRect(x: 2824, y: 1764, width: 199, height: 199))
}

private let builtIn = CGRect(x: 0, y: 0, width: 1512, height: 982)

@Test func displayUnchangedWhenFrameAndScaleMatch() {
    #expect(ScreenshotGeometry.displayUnchanged(capturedFrame: builtIn, capturedScale: 2,
                                                currentFrame: builtIn, currentScale: 2))
}

@Test func displayChangedWhenUnplugged() {
    #expect(!ScreenshotGeometry.displayUnchanged(capturedFrame: builtIn, capturedScale: 2,
                                                 currentFrame: nil, currentScale: nil))
}

@Test func displayChangedWhenResolutionChanges() {
    #expect(!ScreenshotGeometry.displayUnchanged(capturedFrame: builtIn, capturedScale: 2,
                                                 currentFrame: CGRect(x: 0, y: 0, width: 1800, height: 1169),
                                                 currentScale: 2))
    #expect(!ScreenshotGeometry.displayUnchanged(capturedFrame: builtIn, capturedScale: 2,
                                                 currentFrame: builtIn, currentScale: 1))
}
