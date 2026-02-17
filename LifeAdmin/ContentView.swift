import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(NavigationCoordinator.self) private var coordinator
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Query private var obligations: [Obligation]

    private var overdueCount: Int {
        let now = Date()
        return obligations.filter { !$0.isCompleted && $0.dueDate < now }.count
    }

    var body: some View {
        @Bindable var coordinator = coordinator

        TabView(selection: $coordinator.selectedTab) {
            NavigationStack(path: $coordinator.dashboardPath) {
                DashboardView()
            }
            .tag(AppTab.dashboard)
            .tabItem {
                Label("Dashboard", systemImage: "square.grid.2x2")
            }
            .badge(overdueCount)

            NavigationStack {
                ObligationListView()
            }
            .tag(AppTab.obligations)
            .tabItem {
                Label("Obligations", systemImage: "list.bullet")
            }

            NavigationStack {
                VaultView()
            }
            .tag(AppTab.vault)
            .tabItem {
                Label("Vault", systemImage: "lock.doc")
            }

            NavigationStack {
                SettingsView()
            }
            .tag(AppTab.settings)
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { !hasCompletedOnboarding },
            set: { if !$0 { hasCompletedOnboarding = true } }
        )) {
            OnboardingView()
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Obligation.self, inMemory: true)
        .environment(BiometricService())
        .environment(NavigationCoordinator())
}
