import SwiftUI

struct ObligationRowView: View {
    let obligation: Obligation

    private var daysUntilDue: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: obligation.dueDate)).day ?? 0
    }

    private var isUrgent: Bool { daysUntilDue <= 7 && daysUntilDue >= 0 }
    private var isOverdue: Bool { daysUntilDue < 0 }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(obligation.category.color)
                .frame(width: 6)

            VStack(alignment: .leading, spacing: 4) {
                Text(obligation.title)
                    .font(.headline)
                    .strikethrough(obligation.isCompleted)

                HStack(spacing: 8) {
                    CategoryBadge(category: obligation.category)

                    if let cost = obligation.cost {
                        CostLabel(amount: cost)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                if obligation.isCompleted {
                    Text("Completed")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                } else {
                    Text(obligation.dueDate, style: .date)
                        .font(.subheadline)
                        .foregroundStyle(isOverdue ? .red : isUrgent ? .orange : .secondary)

                    if isOverdue {
                        Text("Overdue")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.red)
                    } else if daysUntilDue == 0 {
                        Text("Today")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.orange)
                    } else {
                        Text("\(daysUntilDue)d")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    if obligation.recurrenceRule != nil {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .opacity(obligation.isCompleted ? 0.5 : 1.0)
    }
}
