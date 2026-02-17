import Foundation
import UserNotifications

enum NotificationService {

    // MARK: - Permission

    static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    // MARK: - Schedule

    static func scheduleNotifications(for obligation: Obligation) {
        cancelNotifications(for: obligation)

        for offset in obligation.reminderOffsets {
            guard let trigger = makeTrigger(dueDate: obligation.dueDate, offsetDays: offset) else {
                continue
            }

            let content = makeContent(
                title: obligation.title,
                category: obligation.category,
                daysUntilDue: offset,
                obligationID: obligation.id
            )

            let id = notificationID(for: obligation.id, offset: offset)
            let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

            UNUserNotificationCenter.current().add(request)
        }
    }

    static func cancelNotifications(for obligation: Obligation) {
        let ids = obligation.reminderOffsets.map { offset in
            notificationID(for: obligation.id, offset: offset)
        }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    // MARK: - Helpers (internal for testing)

    static func notificationID(for obligationID: UUID, offset: Int) -> String {
        "\(obligationID.uuidString)-\(offset)"
    }

    static func makeContent(
        title: String,
        category: ObligationCategory,
        daysUntilDue: Int,
        obligationID: UUID? = nil
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        if daysUntilDue == 1 {
            content.body = "Due tomorrow — \(category.displayName)"
        } else {
            content.body = "Due in \(daysUntilDue) days — \(category.displayName)"
        }
        content.sound = .default
        if let obligationID {
            content.userInfo = ["obligationID": obligationID.uuidString]
        }
        return content
    }

    static func makeTrigger(dueDate: Date, offsetDays: Int) -> UNCalendarNotificationTrigger? {
        let calendar = Calendar.current
        guard let triggerDate = calendar.date(byAdding: .day, value: -offsetDays, to: dueDate) else {
            return nil
        }

        guard triggerDate > Date() else {
            return nil
        }

        var components = calendar.dateComponents([.year, .month, .day], from: triggerDate)
        components.hour = 9
        components.minute = 0

        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }
}
