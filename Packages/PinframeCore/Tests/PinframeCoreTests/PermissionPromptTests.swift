import Testing
@testable import PinframeCore

@Test func firstTimeOnlyAsksTheSystem() {
    // 第一次：只让系统弹它自己的权限提示，不叠说明窗口。
    #expect(PermissionPrompt.steps(requestedBefore: false) == PermissionPrompt.Steps(requestSystem: true, showGuide: false))
}

@Test func laterStillAsksTheSystemAndShowsGuide() {
    // 之后：授权可能被 tccutil reset 或更新清掉，列表里已经没有定影；
    // 仍要请求系统授权，把定影重新加进列表，再弹说明窗口。
    #expect(PermissionPrompt.steps(requestedBefore: true) == PermissionPrompt.Steps(requestSystem: true, showGuide: true))
}
