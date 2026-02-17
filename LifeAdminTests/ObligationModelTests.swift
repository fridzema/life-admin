import XCTest
import SwiftData
@testable import LifeAdmin

final class ObligationModelTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() {
        super.setUp()
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try! ModelContainer(
            for: Obligation.self,
            configurations: config
        )
        context = ModelContext(container)
    }

    override func tearDown() {
        container = nil
        context = nil
        super.tearDown()
    }

    func testCreateObligation() {
        let obligation = Obligation(
            title: "Car Insurance",
            category: .car,
            dueDate: Date()
        )
        context.insert(obligation)

        XCTAssertNotNil(obligation.id)
        XCTAssertEqual(obligation.title, "Car Insurance")
        XCTAssertEqual(obligation.category, .car)
        XCTAssertFalse(obligation.isCompleted)
        XCTAssertEqual(obligation.reminderOffsets, [30, 7, 1])
        XCTAssertTrue((obligation.attachments ?? []).isEmpty)
        XCTAssertTrue((obligation.completionRecords ?? []).isEmpty)
    }

    func testObligationWithOptionalFields() {
        let obligation = Obligation(
            title: "Netflix",
            category: .subscription,
            dueDate: Date(),
            recurrenceRule: .monthly,
            cost: 12.99,
            notes: "Family plan"
        )
        context.insert(obligation)

        XCTAssertEqual(obligation.recurrenceRule, .monthly)
        XCTAssertEqual(obligation.cost, 12.99)
        XCTAssertEqual(obligation.notes, "Family plan")
    }

    func testCompletionRecordRelationship() {
        let obligation = Obligation(
            title: "Rent",
            category: .home,
            dueDate: Date()
        )
        context.insert(obligation)

        let record = CompletionRecord(
            dueDate: obligation.dueDate,
            note: "Paid via bank transfer"
        )
        record.obligation = obligation
        if obligation.completionRecords != nil {
            obligation.completionRecords!.append(record)
        } else {
            obligation.completionRecords = [record]
        }
        context.insert(record)

        XCTAssertEqual(obligation.completionRecords?.count, 1)
        XCTAssertEqual(obligation.completionRecords?.first?.note, "Paid via bank transfer")
    }

    func testAttachmentRelationship() {
        let obligation = Obligation(
            title: "Home Insurance",
            category: .insurance,
            dueDate: Date()
        )
        context.insert(obligation)

        let attachment = Attachment(
            fileName: "policy.pdf",
            fileType: "pdf",
            storedPath: "attachments/\(obligation.id.uuidString)/policy.pdf"
        )
        attachment.obligation = obligation
        if obligation.attachments != nil {
            obligation.attachments!.append(attachment)
        } else {
            obligation.attachments = [attachment]
        }
        context.insert(attachment)

        XCTAssertEqual(obligation.attachments?.count, 1)
        XCTAssertEqual(obligation.attachments?.first?.fileName, "policy.pdf")
    }
}
