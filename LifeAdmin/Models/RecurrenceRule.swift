import Foundation

enum RecurrenceRule: Codable, Hashable {
    case monthly
    case quarterly
    case yearly
    case custom(days: Int)

    var displayName: String {
        switch self {
        case .monthly: "Monthly"
        case .quarterly: "Quarterly"
        case .yearly: "Yearly"
        case .custom(let days): "Every \(days) days"
        }
    }

    func nextDate(after date: Date) -> Date {
        let calendar = Calendar.current
        switch self {
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: date)!
        case .quarterly:
            return calendar.date(byAdding: .month, value: 3, to: date)!
        case .yearly:
            return calendar.date(byAdding: .year, value: 1, to: date)!
        case .custom(let days):
            return calendar.date(byAdding: .day, value: days, to: date)!
        }
    }
}
