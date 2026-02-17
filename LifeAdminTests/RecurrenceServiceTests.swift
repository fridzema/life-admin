import XCTest
import SwiftData
@testable import LifeAdmin

final class RecurrenceServiceTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() {
        super.setUp()
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try! ModelContainer(for: Obligation.self, configurations: config)
        context = ModelContext(container)
    }

    override func tearDown() {
        container = nil
        context = nil
        super.tearDown()
    }

    func testCompleteMonthlyObligation() {
        let dueDate = makeDate(year: 2026, month: 3, day: 15)
        let obligation = Obligation(
            title: "Netflix",
            category: .subscription,
            dueDate: dueDate,
            recurrenceRule: .monthly,
            cost: 12.99
        )
        context.insert(obligation)

        RecurrenceService.completeObligation(obligation, note: "Paid")

        XCTAssertFalse(obligation.isCompleted)
        XCTAssertEqual(obligation.completionRecords?.count, 1)
        XCTAssertEqual(obligation.completionRecords?.first?.dueDate, dueDate)
        XCTAssertEqual(obligation.completionRecords?.first?.note, "Paid")

        let expectedNext = makeDate(year: 2026, month: 4, day: 15)
        XCTAssertEqual(
            Calendar.current.dateComponents([.year, .month, .day], from: obligation.dueDate),
            Calendar.current.dateComponents([.year, .month, .day], from: expectedNext)
        )
    }

    func testCompleteYearlyObligation() {
        let dueDate = makeDate(year: 2026, month: 6, day: 1)
        let obligation = Obligation(
            title: "Car Insurance",
            category: .car,
            dueDate: dueDate,
            recurrenceRule: .yearly
        )
        context.insert(obligation)

        RecurrenceService.completeObligation(obligation)

        let expectedNext = makeDate(year: 2027, month: 6, day: 1)
        XCTAssertEqual(
            Calendar.current.dateComponents([.year, .month, .day], from: obligation.dueDate),
            Calendar.current.dateComponents([.year, .month, .day], from: expectedNext)
        )
    }

    func testCompleteNonRecurringObligation() {
        let obligation = Obligation(
            title: "Passport Renewal",
            category: .legal,
            dueDate: Date()
        )
        context.insert(obligation)
        let originalDate = obligation.dueDate

        RecurrenceService.completeObligation(obligation)

        XCTAssertTrue(obligation.isCompleted)
        XCTAssertEqual(obligation.dueDate, originalDate)
        XCTAssertEqual(obligation.completionRecords?.count, 1)
    }

    func testCompleteCustomIntervalObligation() {
        let dueDate = makeDate(year: 2026, month: 1, day: 1)
        let obligation = Obligation(
            title: "Water Filter",
            category: .home,
            dueDate: dueDate,
            recurrenceRule: .custom(days: 90)
        )
        context.insert(obligation)

        RecurrenceService.completeObligation(obligation)

        let expectedNext = makeDate(year: 2026, month: 4, day: 1)
        XCTAssertEqual(
            Calendar.current.dateComponents([.year, .month, .day], from: obligation.dueDate),
            Calendar.current.dateComponents([.year, .month, .day], from: expectedNext)
        )
    }

    // MARK: - Helpers

    private func makeDate(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return Calendar.current.date(from: components)!
    }
}
