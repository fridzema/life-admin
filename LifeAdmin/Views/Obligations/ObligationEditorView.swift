import SwiftUI
import SwiftData

struct ObligationEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let obligation: Obligation?

    @State private var title = ""
    @State private var category: ObligationCategory = .subscription
    @State private var dueDate = Date()
    @State private var hasRecurrence = false
    @State private var recurrenceRule: RecurrenceRule = .monthly
    @State private var customDays = 30
    @State private var hasCost = false
    @State private var costString = ""
    @State private var notes = ""
    @State private var reminderOffsets: Set<Int> = [30, 7, 1]

    private var isEditing: Bool { obligation != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Title", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(ObligationCategory.allCases) { cat in
                            Label(cat.displayName, systemImage: cat.systemImage)
                                .tag(cat)
                        }
                    }
                    DatePicker("Due Date", selection: $dueDate, displayedComponents: .date)
                }

                Section("Recurrence") {
                    Toggle("Recurring", isOn: $hasRecurrence)
                    if hasRecurrence {
                        Picker("Frequency", selection: $recurrenceRule) {
                            Text("Monthly").tag(RecurrenceRule.monthly)
                            Text("Quarterly").tag(RecurrenceRule.quarterly)
                            Text("Yearly").tag(RecurrenceRule.yearly)
                            Text("Custom").tag(RecurrenceRule.custom(days: customDays))
                        }
                        if case .custom = recurrenceRule {
                            Stepper("Every \(customDays) days", value: $customDays, in: 1...365)
                        }
                    }
                }

                Section("Cost") {
                    Toggle("Has Cost", isOn: $hasCost)
                    if hasCost {
                        HStack {
                            Text("€")
                            TextField("0.00", text: $costString)
                                .keyboardType(.decimalPad)
                        }
                    }
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 60)
                }

                Section("Reminders") {
                    Toggle("30 days before", isOn: toggleBinding(for: 30))
                    Toggle("7 days before", isOn: toggleBinding(for: 7))
                    Toggle("1 day before", isOn: toggleBinding(for: 1))
                }
            }
            .navigationTitle(isEditing ? "Edit Obligation" : "New Obligation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { loadExisting() }
        }
    }

    private func toggleBinding(for offset: Int) -> Binding<Bool> {
        Binding(
            get: { reminderOffsets.contains(offset) },
            set: { isOn in
                if isOn { reminderOffsets.insert(offset) }
                else { reminderOffsets.remove(offset) }
            }
        )
    }

    private func loadExisting() {
        guard let obligation else { return }
        title = obligation.title
        category = obligation.category
        dueDate = obligation.dueDate
        hasRecurrence = obligation.recurrenceRule != nil
        if let rule = obligation.recurrenceRule {
            recurrenceRule = rule
            if case .custom(let days) = rule { customDays = days }
        }
        hasCost = obligation.cost != nil
        if let cost = obligation.cost { costString = "\(cost)" }
        notes = obligation.notes ?? ""
        reminderOffsets = Set(obligation.reminderOffsets)
    }

    private func save() {
        let target = obligation ?? Obligation(title: title, category: category, dueDate: dueDate)

        target.title = title.trimmingCharacters(in: .whitespaces)
        target.category = category
        target.dueDate = dueDate
        target.recurrenceRule = hasRecurrence ? recurrenceRule : nil
        target.cost = hasCost ? Decimal(string: costString) : nil
        target.notes = notes.isEmpty ? nil : notes
        target.reminderOffsets = Array(reminderOffsets).sorted(by: >)

        if obligation == nil {
            modelContext.insert(target)
        }

        NotificationService.scheduleNotifications(for: target)
        dismiss()
    }
}

#Preview("Create") {
    ObligationEditorView(obligation: nil)
        .modelContainer(for: Obligation.self, inMemory: true)
}
