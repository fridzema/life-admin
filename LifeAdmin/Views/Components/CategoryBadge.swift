import SwiftUI

struct CategoryBadge: View {
    let category: ObligationCategory

    var body: some View {
        Label(category.displayName, systemImage: category.systemImage)
            .font(.caption)
            .fontWeight(.medium)
            .foregroundStyle(category.color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(category.color.opacity(0.12), in: Capsule())
    }
}

#Preview {
    VStack(spacing: 8) {
        ForEach(ObligationCategory.allCases) { category in
            CategoryBadge(category: category)
        }
    }
    .padding()
}
