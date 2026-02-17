import SwiftUI

struct MonthGroupHeader: View {
    let monthLabel: String
    let totalCost: Decimal?

    var body: some View {
        HStack {
            Text(monthLabel)
                .font(.subheadline)
                .fontWeight(.semibold)

            Spacer()

            if let cost = totalCost {
                CostLabel(amount: cost)
            }
        }
    }
}
