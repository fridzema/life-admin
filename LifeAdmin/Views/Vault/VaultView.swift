import SwiftUI
import SwiftData
import QuickLook

struct VaultView: View {
    @Environment(BiometricService.self) private var biometricService
    @Query(sort: \Obligation.title) private var obligations: [Obligation]
    @State private var previewURL: URL?

    private var attachmentsByCategory: [(category: ObligationCategory, items: [(attachment: Attachment, title: String)])] {
        var result: [ObligationCategory: [(Attachment, String)]] = [:]

        for obligation in obligations {
            for attachment in obligation.attachments ?? [] {
                result[obligation.category, default: []].append((attachment, obligation.title))
            }
        }

        return result
            .sorted { $0.key.displayName < $1.key.displayName }
            .map { (category: $0.key, items: $0.value) }
    }

    private var hasAnyAttachments: Bool {
        obligations.contains { !($0.attachments ?? []).isEmpty }
    }

    var body: some View {
        Group {
            if biometricService.isLockEnabled && biometricService.isVaultLocked {
                lockedView
            } else if !hasAnyAttachments {
                ContentUnavailableView(
                    "No Documents",
                    systemImage: "doc",
                    description: Text("Attachments added to obligations will appear here.")
                )
            } else {
                scrollContent
            }
        }
        .navigationTitle("Vault")
        .quickLookPreview($previewURL)
    }

    private var lockedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.fill")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("Vault Locked")
                .font(.title2)
                .fontWeight(.semibold)

            Button("Unlock with Face ID") {
                Task { await biometricService.authenticate() }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var scrollContent: some View {
        let columns = [GridItem(.adaptive(minimum: 120), spacing: 12)]

        return ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(attachmentsByCategory, id: \.category) { group in
                    Section {
                        ForEach(group.items, id: \.attachment.id) { item in
                            Button {
                                previewURL = AttachmentService.fileURL(for: item.attachment.storedPath)
                            } label: {
                                AttachmentGridItem(
                                    attachment: item.attachment,
                                    obligationTitle: item.title,
                                    category: group.category
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        HStack {
                            CategoryBadge(category: group.category)
                            Spacer()
                        }
                        .padding(.top, 8)
                    }
                }
            }
            .padding()
        }
    }
}

#Preview {
    NavigationStack {
        VaultView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
    .environment(BiometricService())
}
