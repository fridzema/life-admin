import SwiftUI

struct DashboardView: View {
    var body: some View {
        Text("Dashboard")
            .navigationTitle("Life Admin")
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
}
