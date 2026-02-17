import Foundation

enum RecurrenceService {

    /// Completes an obligation: creates a CompletionRecord, then either
    /// advances the due date (if recurring) or marks it completed (if one-time).
    static func completeObligation(_ obligation: Obligation, note: String? = nil) {
        let record = CompletionRecord(dueDate: obligation.dueDate, note: note)
        record.obligation = obligation
        if obligation.completionRecords != nil {
            obligation.completionRecords!.append(record)
        } else {
            obligation.completionRecords = [record]
        }

        if let rule = obligation.recurrenceRule {
            obligation.dueDate = rule.nextDate(after: obligation.dueDate)
            obligation.isCompleted = false
        } else {
            obligation.isCompleted = true
        }
    }
}
