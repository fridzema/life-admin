import Foundation
import SwiftData

@Model
final class CompletionRecord {
    var id: UUID
    var completedAt: Date
    var dueDate: Date
    var note: String?
    var obligation: Obligation?

    init(dueDate: Date, note: String? = nil) {
        self.id = UUID()
        self.completedAt = Date()
        self.dueDate = dueDate
        self.note = note
    }
}
