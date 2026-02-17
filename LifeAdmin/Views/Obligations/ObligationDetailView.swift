import SwiftUI
import QuickLook

struct ObligationDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let obligation: Obligation

    @State private var showingEditor = false
    @State private var previewURL: URL?

    private var daysUntilDue: Int {
        Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: Date()),
            to: Calendar.current.startOfDay(for: obligation.dueDate)
        ).day ?? 0
    }

    var body: some View {
        List {
            Section {
                HStack {
                    CategoryBadge(category: obligation.category)
                    Spacer()
                    if obligation.isCompleted {
                        Text("Completed")
                            .font(.subheadline)
                            .foregroundStyle(.green)
                    } else if daysUntilDue < 0 {
                        Text("Overdue by \(abs(daysUntilDue)) days")
                            .font(.subheadline)
                            .foregroundStyle(.red)
                    } else if daysUntilDue == 0 {
                        Text("Due today")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                    } else {
                        Text("Due in \(daysUntilDue) days")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Details") {
                LabeledContent("Due Date") {
                    Text(obligation.dueDate, style: .date)
                }
                if let rule = obligation.recurrenceRule {
                    LabeledContent("Recurrence") {
                        Text(rule.displayName)
                    }
                }
                if let cost = obligation.cost {
                    LabeledContent("Cost") {
                        CostLabel(amount: cost)
                    }
                }
                LabeledContent("Reminders") {
                    Text(obligation.reminderOffsets.map { "\($0)d" }.joined(separator: ", "))
                        .foregroundStyle(.secondary)
                }
            }

            if let notes = obligation.notes, !notes.isEmpty {
                Section("Notes") {
                    Text(notes)
                }
            }

            if !(obligation.attachments ?? []).isEmpty {
                Section("Attachments") {
                    ForEach(obligation.attachments ?? []) { attachment in
                        Button {
                            previewURL = AttachmentService.fileURL(for: attachment.storedPath)
                        } label: {
                            Label(attachment.fileName, systemImage: attachment.fileType == "pdf" ? "doc.fill" : "photo.fill")
                        }
                    }
                }
            }

            if !(obligation.completionRecords ?? []).isEmpty {
                Section("History") {
                    ForEach((obligation.completionRecords ?? []).sorted(by: { $0.completedAt > $1.completedAt })) { record in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("Completed")
                                    .font(.subheadline)
                                Spacer()
                                Text(record.completedAt, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text("Due: \(record.dueDate, style: .date)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let note = record.note {
                                Text(note)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            if !obligation.isCompleted {
                Section {
                    Button {
                        let generator = UINotificationFeedbackGenerator()
                        generator.notificationOccurred(.success)
                        withAnimation {
                            RecurrenceService.completeObligation(obligation)
                        }
                        NotificationService.scheduleNotifications(for: obligation)
                    } label: {
                        Label("Mark as Complete", systemImage: "checkmark.circle")
                    }
                    .tint(.green)
                }
            }
        }
        .navigationTitle(obligation.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { showingEditor = true }
            }
        }
        .sheet(isPresented: $showingEditor) {
            ObligationEditorView(obligation: obligation)
        }
        .quickLookPreview($previewURL)
    }
}
