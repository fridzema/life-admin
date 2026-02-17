import SwiftUI
import SwiftData

struct DashboardView: View {
    @Query(sort: \Obligation.dueDate) private var obligations: [Obligation]

    var body: some View {
        VStack(spacing: 0) {
            AdminLoadCard(obligations: obligations)
                .padding()

            TimelineView(obligations: obligations)
        }
        .navigationTitle("Life Admin")
        .navigationDestination(for: Obligation.self) { obligation in
            ObligationDetailView(obligation: obligation)
        }
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
}
