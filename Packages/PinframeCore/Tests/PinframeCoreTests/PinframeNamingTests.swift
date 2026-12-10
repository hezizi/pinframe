import Foundation
import Testing
@testable import PinframeCore

private let shanghai = TimeZone(identifier: "Asia/Shanghai")!
private let date = ISO8601DateFormatter().date(from: "2026-12-10T07:30:12Z")!

@Test func outputDirectoryIsPicturesPinframe() {
    #expect(PinframeNaming.outputDirectory(picturesDirectory: URL(filePath: "/Users/u/Pictures")).path
            == "/Users/u/Pictures/定影")
}

@Test func screenshotNameUsesLocalTime() {
    let url = PinframeNaming.screenshotURL(in: URL(filePath: "/p"), date: date, timeZone: shanghai) { _ in false }
    #expect(url.path == "/p/Pinframe-20261210-153012.png")
}

@Test func screenshotNameAddsSuffixWhenTaken() {
    let taken: Set = ["Pinframe-20261210-153012.png", "Pinframe-20261210-153012-2.png"]
    let url = PinframeNaming.screenshotURL(in: URL(filePath: "/p"), date: date, timeZone: shanghai) {
        taken.contains($0.lastPathComponent)
    }
    #expect(url.lastPathComponent == "Pinframe-20261210-153012-3.png")
}
