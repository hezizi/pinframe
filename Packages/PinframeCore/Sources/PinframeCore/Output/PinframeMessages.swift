import Foundation

/// 一条系统通知的内容；revealURL 不为空时，点通知在访达中选中它。
public struct OutcomeMessage: Equatable, Sendable {
    public var title: String
    public var body: String
    public var revealURL: URL?

    public init(title: String, body: String, revealURL: URL?) {
        self.title = title
        self.body = body
        self.revealURL = revealURL
    }
}

/// 定影的全部通知文案。
public enum PinframeMessages {
    public static func saved(_ url: URL) -> OutcomeMessage {
        OutcomeMessage(title: "定影 · 截图已保存", body: url.lastPathComponent, revealURL: url)
    }

    public static func saveFailed(_ detail: String) -> OutcomeMessage {
        OutcomeMessage(title: "定影 · 截图保存失败", body: detail, revealURL: nil)
    }

    public static func copyFailed(_ detail: String) -> OutcomeMessage {
        OutcomeMessage(title: "定影 · 截图复制失败", body: detail, revealURL: nil)
    }

    public static func captureFailed(_ detail: String) -> OutcomeMessage {
        OutcomeMessage(title: "定影 · 无法截图", body: detail, revealURL: nil)
    }

    public static func loginItemFailed(_ detail: String) -> OutcomeMessage {
        OutcomeMessage(title: "定影 · 无法设置登录时打开", body: detail, revealURL: nil)
    }

    public static let hotKeyUnavailable = OutcomeMessage(
        title: "定影 · 快捷键 ⌥⌘Z 被占用", body: "可以从菜单栏的「截图贴图…」开始截图。", revealURL: nil)

    public static let loginItemNeedsApproval = OutcomeMessage(
        title: "定影 · 需要允许登录时打开", body: "请在「系统设置 → 通用 → 登录项」里允许定影。", revealURL: nil)
}
