import ServiceManagement

/// 「登录时打开」：把定影登记为登录项。状态以系统为准，不另存。
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    /// 已登记，但系统要求用户在「登录项」里手动允许。
    static var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    static func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    static func setEnabled(_ on: Bool) throws {
        if on {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
