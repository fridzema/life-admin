import XCTest
import UserNotifications
@testable import LifeAdmin

final class NotificationServiceTests: XCTestCase {

    func testNotificationIdentifiers() {
        let obligationID = UUID()
        let offsets = [30, 7, 1]

        let ids = offsets.map { offset in
            NotificationService.notificationID(for: obligationID, offset: offset)
        }

        XCTAssertEqual(ids.count, 3)
        XCTAssertTrue(ids[0].contains(obligationID.uuidString))
        XCTAssertTrue(ids[0].contains("30"))
        XCTAssertTrue(ids[1].contains("7"))
        XCTAssertTrue(ids[2].contains("1"))
    }

    func testNotificationContentGeneration() {
        let content = NotificationService.makeContent(
            title: "Car Insurance",
            category: .car,
            daysUntilDue: 7
        )

        XCTAssertEqual(content.title, "Car Insurance")
        XCTAssertTrue(content.body.contains("7 days"))
        XCTAssertEqual(content.sound, .default)
    }

    func testNotificationTriggerDate() {
        let dueDate = Calendar.current.date(byAdding: .day, value: 31, to: Date())!
        let trigger = NotificationService.makeTrigger(dueDate: dueDate, offsetDays: 30)

        XCTAssertNotNil(trigger)
    }

    func testNotificationTriggerInPastReturnsNil() {
        let pastDue = Calendar.current.date(byAdding: .day, value: -5, to: Date())!
        let trigger = NotificationService.makeTrigger(dueDate: pastDue, offsetDays: 30)

        XCTAssertNil(trigger)
    }

    func testNotificationContentIncludesObligationID() {
        let obligationID = UUID()
        let content = NotificationService.makeContent(
            title: "Test",
            category: .insurance,
            daysUntilDue: 7,
            obligationID: obligationID
        )

        XCTAssertEqual(content.userInfo["obligationID"] as? String, obligationID.uuidString)
    }
}
