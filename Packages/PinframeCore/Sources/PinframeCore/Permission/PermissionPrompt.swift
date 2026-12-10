/// 没有屏幕录制权限时要做的事。
public enum PermissionPrompt {
    public struct Steps: Equatable, Sendable {
        /// 请求系统授权：系统没问过时弹它自己的提示，并把定影加进「屏幕录制」列表。
        public var requestSystem: Bool
        /// 弹定影的说明窗口，引导去系统设置。
        public var showGuide: Bool

        public init(requestSystem: Bool, showGuide: Bool) {
            self.requestSystem = requestSystem
            self.showGuide = showGuide
        }
    }

    /// 每次都请求系统授权：授权被 tccutil reset 或更新清掉后，列表里没有定影，
    /// 只有再请求一次才会重新加进去。第一次只让系统提示，之后再加上说明窗口。
    public static func steps(requestedBefore: Bool) -> Steps {
        Steps(requestSystem: true, showGuide: requestedBefore)
    }
}
