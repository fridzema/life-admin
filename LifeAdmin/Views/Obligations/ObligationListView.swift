import SwiftUI

struct ObligationListView: View {
    var body: some View {
        Text("Obligations")
            .navigationTitle("Obligations")
    }
}

#Preview {
    NavigationStack {
        ObligationListView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
}
