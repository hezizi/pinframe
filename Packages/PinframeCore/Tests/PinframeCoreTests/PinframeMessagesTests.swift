import Foundation
import Testing
@testable import PinframeCore

@Test func savedMessageRevealsFile() {
    let file = URL(filePath: "/p/Pinframe-20261210-153012.png")
    #expect(PinframeMessages.saved(file)
            == OutcomeMessage(title: "定影 · 截图已保存", body: "Pinframe-20261210-153012.png", revealURL: file))
}

@Test func failureMessages() {
    #expect(PinframeMessages.saveFailed("x") == OutcomeMessage(title: "定影 · 截图保存失败", body: "x", revealURL: nil))
    #expect(PinframeMessages.copyFailed("x") == OutcomeMessage(title: "定影 · 截图复制失败", body: "x", revealURL: nil))
    #expect(PinframeMessages.captureFailed("x") == OutcomeMessage(title: "定影 · 无法截图", body: "x", revealURL: nil))
    #expect(PinframeMessages.loginItemFailed("x")
            == OutcomeMessage(title: "定影 · 无法设置登录时打开", body: "x", revealURL: nil))
}

@Test func fixedMessages() {
    #expect(PinframeMessages.hotKeyUnavailable
            == OutcomeMessage(title: "定影 · 快捷键 ⌥⌘Z 被占用",
                              body: "可以从菜单栏的「截图贴图…」开始截图。", revealURL: nil))
    #expect(PinframeMessages.loginItemNeedsApproval
            == OutcomeMessage(title: "定影 · 需要允许登录时打开",
                              body: "请在「系统设置 → 通用 → 登录项」里允许定影。", revealURL: nil))
}
