import AppKit
import PinframeCore
import UserNotifications

/// 发系统通知；点通知时在访达中选中保存的截图。没给通知权限时静默。
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()
    private var hasRequestedAuthorization = false

    override init() {
        super.init()
        center.delegate = self
    }

    func post(_ message: OutcomeMessage) {
        let content = UNMutableNotificationContent()
        content.title = message.title
        content.body = message.body
        content.sound = .default
        if let url = message.revealURL {
            content.userInfo = ["revealPath": url.path]
        }
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        let add = { [center] in center.add(request) }
        if hasRequestedAuthorization {
            add()
        } else {
            hasRequestedAuthorization = true
            center.requestAuthorization(options: [.alert, .sound]) { _, _ in add() }
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping () -> Void) {
        if let path = response.notification.request.content.userInfo["revealPath"] as? String {
            DispatchQueue.main.async {
                NSWorkspace.shared.activateFileViewerSelecting([URL(filePath: path)])
            }
        }
        completionHandler()
    }
}
