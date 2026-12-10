import Testing
@testable import PinframeCore

@Test func excludesOwnProcessAndEchoframe() {
    #expect(CaptureExclusion.excludes(bundleID: "io.github.hezizi.pinframe", processID: 42, ownProcessID: 42))
    #expect(CaptureExclusion.excludes(bundleID: "io.github.hezizi.echoframe", processID: 7, ownProcessID: 42))
}

@Test func keepsOtherApps() {
    #expect(!CaptureExclusion.excludes(bundleID: "com.apple.Safari", processID: 7, ownProcessID: 42))
    #expect(!CaptureExclusion.excludes(bundleID: nil, processID: 7, ownProcessID: 42))
}
