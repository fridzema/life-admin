import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(NavigationCoordinator.self) private var coordinator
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
        .onChange(of: coordinator.deepLinkObligationID) { _, id in
            guard let id,
                  let obligation = obligations.first(where: { $0.id == id }) else { return }
            coordinator.dashboardPath.append(obligation)
            coordinator.deepLinkObligationID = nil
        }
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
    .environment(NavigationCoordinator())
}
