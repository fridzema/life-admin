import SwiftUI

struct ObligationTimelineCard: View {
    let obligation: Obligation

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(obligation.category.color)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(obligation.title)
                    .font(.headline)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    CategoryBadge(category: obligation.category)
                    if let cost = obligation.cost {
                        CostLabel(amount: cost)
                    }
                }
            }

            Spacer()

            Text(obligation.dueDate, style: .date)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}
