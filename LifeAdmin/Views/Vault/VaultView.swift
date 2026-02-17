import SwiftUI

struct VaultView: View {
    var body: some View {
        Text("Vault")
            .navigationTitle("Vault")
    }
}

#Preview {
    NavigationStack {
        VaultView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
    .environment(BiometricService())
}
