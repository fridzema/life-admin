import SwiftUI
import SwiftData

struct ObligationListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Obligation.dueDate) private var obligations: [Obligation]

    @State private var searchText = ""
    @State private var selectedCategory: ObligationCategory?
    @State private var showingEditor = false
    @State private var obligationToEdit: Obligation?
    @State private var obligationToDelete: Obligation?

    private var filtered: [Obligation] {
        obligations.filter { obligation in
            let matchesSearch = searchText.isEmpty ||
                obligation.title.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = selectedCategory == nil ||
                obligation.category == selectedCategory
            return matchesSearch && matchesCategory
        }
    }

    var body: some View {
        List {
            ForEach(filtered) { obligation in
                NavigationLink(value: obligation) {
                    ObligationRowView(obligation: obligation)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        obligationToDelete = obligation
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                    Button {
                        completeObligation(obligation)
                    } label: {
                        Label("Complete", systemImage: "checkmark.circle")
                    }
                    .tint(.green)
                }
            }
        }
        .navigationTitle("Obligations")
        .navigationDestination(for: Obligation.self) { obligation in
            ObligationDetailView(obligation: obligation)
        }
        .searchable(text: $searchText, prompt: "Search obligations")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button("All Categories") { selectedCategory = nil }
                    Divider()
                    ForEach(ObligationCategory.allCases) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            Label(category.displayName, systemImage: category.systemImage)
                        }
                    }
                } label: {
                    Label(
                        selectedCategory?.displayName ?? "Filter",
                        systemImage: selectedCategory != nil ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle"
                    )
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    obligationToEdit = nil
                    showingEditor = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingEditor) {
            ObligationEditorView(obligation: obligationToEdit)
        }
        .overlay {
            if filtered.isEmpty {
                ContentUnavailableView(
                    "No Obligations",
                    systemImage: "tray",
                    description: Text("Tap + to add your first obligation.")
                )
            }
        }
        .confirmationDialog(
            "Delete Obligation",
            isPresented: Binding(
                get: { obligationToDelete != nil },
                set: { if !$0 { obligationToDelete = nil } }
            ),
            presenting: obligationToDelete
        ) { obligation in
            Button("Delete \"\(obligation.title)\"", role: .destructive) {
                deleteObligation(obligation)
            }
        } message: { _ in
            Text("This cannot be undone.")
        }
    }

    private func deleteObligation(_ obligation: Obligation) {
        NotificationService.cancelNotifications(for: obligation)
        modelContext.delete(obligation)
    }

    private func completeObligation(_ obligation: Obligation) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        withAnimation {
            RecurrenceService.completeObligation(obligation)
        }
        NotificationService.scheduleNotifications(for: obligation)
    }
}

#Preview {
    NavigationStack {
        ObligationListView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
}
