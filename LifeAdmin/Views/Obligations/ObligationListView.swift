import SwiftUI
import SwiftData

struct ObligationListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Obligation.dueDate) private var obligations: [Obligation]

    @State private var searchText = ""
    @State private var selectedCategory: ObligationCategory?
    @State private var showingEditor = false
    @State private var obligationToEdit: Obligation?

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
                        deleteObligation(obligation)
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
    }

    private func deleteObligation(_ obligation: Obligation) {
        NotificationService.cancelNotifications(for: obligation)
        modelContext.delete(obligation)
    }

    private func completeObligation(_ obligation: Obligation) {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        RecurrenceService.completeObligation(obligation)
        NotificationService.scheduleNotifications(for: obligation)
    }
}

#Preview {
    NavigationStack {
        ObligationListView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
}
