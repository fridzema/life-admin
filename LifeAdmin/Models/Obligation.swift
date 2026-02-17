import Foundation
import SwiftData

@Model
final class Obligation {
    var id: UUID = UUID()
    var title: String = ""
    var category: ObligationCategory = ObligationCategory.subscription
    var dueDate: Date = Date()
    var recurrenceRule: RecurrenceRule?
    var cost: Decimal?
    var notes: String?
    var reminderOffsets: [Int] = [30, 7, 1]
    var isCompleted: Bool = false
    var createdAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \Attachment.obligation)
    var attachments: [Attachment]?

    @Relationship(deleteRule: .cascade, inverse: \CompletionRecord.obligation)
    var completionRecords: [CompletionRecord]?

    init(
        title: String,
        category: ObligationCategory,
        dueDate: Date,
        recurrenceRule: RecurrenceRule? = nil,
        cost: Decimal? = nil,
        notes: String? = nil,
        reminderOffsets: [Int] = [30, 7, 1]
    ) {
        self.id = UUID()
        self.title = title
        self.category = category
        self.dueDate = dueDate
        self.recurrenceRule = recurrenceRule
        self.cost = cost
        self.notes = notes
        self.reminderOffsets = reminderOffsets
        self.isCompleted = false
        self.createdAt = Date()
        self.attachments = []
        self.completionRecords = []
    }
}
