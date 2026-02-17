import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                DashboardView()
            }
            .tabItem {
                Label("Dashboard", systemImage: "square.grid.2x2")
            }

            NavigationStack {
                ObligationListView()
            }
            .tabItem {
                Label("Obligations", systemImage: "list.bullet")
            }

            NavigationStack {
                VaultView()
            }
            .tabItem {
                Label("Vault", systemImage: "lock.doc")
            }

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Obligation.self, inMemory: true)
        .environment(BiometricService())
}
