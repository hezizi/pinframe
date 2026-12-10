/// 没有屏幕录制权限时要做的事。
public enum PermissionPrompt {
    public struct Steps: Equatable, Sendable {
        /// 请求系统授权：系统没问过时弹它自己的提示，并把定影加进「屏幕录制」列表。
        public var requestSystem: Bool
        /// 弹定影的说明窗口，引导去系统设置。
        public var showGuide: Bool
        /// 说明窗口里提供「重新打开定影」：新进程才能再次请求系统授权。
        public var offerRelaunch: Bool

        public init(requestSystem: Bool, showGuide: Bool, offerRelaunch: Bool) {
            self.requestSystem = requestSystem
            self.showGuide = showGuide
            self.offerRelaunch = offerRelaunch
        }
    }

    /// 授权被 tccutil reset 或更新清掉后，列表里没有定影，只有再请求一次才会重新加进去，
    /// 所以每次启动后第一次没权限时都请求系统授权。第一次只让系统提示，之后再加上说明窗口。
    /// 系统每次启动只受理一次请求：这次启动已经请求过，再请求什么也不会发生，
    /// 只能提供「重新打开定影」，让新进程去请求。
    public static func steps(requestedBefore: Bool, requestedThisLaunch: Bool) -> Steps {
        if requestedThisLaunch {
            return Steps(requestSystem: false, showGuide: true, offerRelaunch: true)
        }
        return Steps(requestSystem: true, showGuide: requestedBefore, offerRelaunch: false)
    }

    /// 「重新打开定影」时带给新进程的启动参数：新进程启动后马上请求系统授权。
    public static let relaunchArgument = "--request-screen-capture"
}
