import SwiftUI
import SwiftData

struct AdminLoadCard: View {
    let obligations: [Obligation]

    private var thisWeek: [Obligation] {
        let calendar = Calendar.current
        let endOfWeek = calendar.date(byAdding: .day, value: 7, to: Date())!
        return obligations.filter {
            !$0.isCompleted && $0.dueDate >= Date() && $0.dueDate <= endOfWeek
        }
    }

    private var thisMonth: [Obligation] {
        let calendar = Calendar.current
        let endOfMonth = calendar.date(byAdding: .month, value: 1, to: Date())!
        return obligations.filter {
            !$0.isCompleted && $0.dueDate >= Date() && $0.dueDate <= endOfMonth
        }
    }

    private var thisQuarter: [Obligation] {
        let calendar = Calendar.current
        let endOfQuarter = calendar.date(byAdding: .month, value: 3, to: Date())!
        return obligations.filter {
            !$0.isCompleted && $0.dueDate >= Date() && $0.dueDate <= endOfQuarter
        }
    }

    private func totalCost(_ items: [Obligation]) -> Decimal? {
        let costs = items.compactMap(\.cost)
        return costs.isEmpty ? nil : costs.reduce(0, +)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Admin Load")
                .font(.headline)

            loadRow(label: "This week", items: thisWeek, urgent: true)
            loadRow(label: "This month", items: thisMonth, urgent: false)
            loadRow(label: "This quarter", items: thisQuarter, urgent: false)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func loadRow(label: String, items: [Obligation], urgent: Bool) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Text("\(items.count) items")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(urgent && !items.isEmpty ? .orange : .primary)

            if let total = totalCost(items) {
                Text("·")
                    .foregroundStyle(.secondary)
                CostLabel(amount: total)
            }
        }
    }
}
