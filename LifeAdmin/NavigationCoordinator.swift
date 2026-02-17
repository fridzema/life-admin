import SwiftUI
import UserNotifications

enum AppTab: Int {
    case dashboard, obligations, vault, settings
}

@Observable
class NavigationCoordinator {
    var selectedTab: AppTab = .dashboard
    var deepLinkObligationID: UUID?
    var dashboardPath = NavigationPath()

    private var notificationDelegate: NotificationDelegate?

    func setupNotificationHandling() {
        let delegate = NotificationDelegate(coordinator: self)
        self.notificationDelegate = delegate
        UNUserNotificationCenter.current().delegate = delegate
    }
}

class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    private weak var coordinator: NavigationCoordinator?

    init(coordinator: NavigationCoordinator) {
        self.coordinator = coordinator
        super.init()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        guard let idString = userInfo["obligationID"] as? String,
              let id = UUID(uuidString: idString) else { return }

        await MainActor.run {
            coordinator?.selectedTab = .dashboard
            coordinator?.deepLinkObligationID = id
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
