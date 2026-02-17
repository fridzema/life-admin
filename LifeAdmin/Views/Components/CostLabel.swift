import SwiftUI

struct CostLabel: View {
    let amount: Decimal

    private var formatted: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "EUR"
        formatter.locale = Locale(identifier: "nl_NL")
        return formatter.string(from: amount as NSDecimalNumber) ?? "€\(amount)"
    }

    var body: some View {
        Text(formatted)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}

#Preview {
    VStack {
        CostLabel(amount: 12.99)
        CostLabel(amount: 1280.50)
    }
}
