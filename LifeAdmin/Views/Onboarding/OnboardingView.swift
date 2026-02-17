import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var currentPage = 0
    @State private var showingEditor = false

    var body: some View {
        VStack {
            TabView(selection: $currentPage) {
                OnboardingPageView(
                    systemImage: "checklist",
                    title: "Your Personal Operations Dashboard",
                    description: "Track renewals, subscriptions, and obligations in one calm place."
                )
                .tag(0)

                OnboardingPageView(
                    systemImage: "calendar.badge.clock",
                    title: "Never Miss a Deadline",
                    description: "Get reminded 30 days, 7 days, and 1 day before anything is due."
                )
                .tag(1)

                OnboardingPageView(
                    systemImage: "lock.doc.fill",
                    title: "Your Document Vault",
                    description: "Keep policies, receipts, and documents safe — protected with Face ID."
                )
                .tag(2)

                notificationPage
                    .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if currentPage < 3 {
                    withAnimation { currentPage += 1 }
                } else {
                    showingEditor = true
                }
            } label: {
                Text(currentPage < 3 ? "Continue" : "Add Your First Obligation")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 24)
            .padding(.bottom, 8)

            if currentPage == 3 {
                Button("Skip for Now") {
                    hasCompletedOnboarding = true
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 16)
            } else {
                Color.clear.frame(height: 20)
                    .padding(.bottom, 16)
            }
        }
        .sheet(isPresented: $showingEditor, onDismiss: {
            hasCompletedOnboarding = true
        }) {
            ObligationEditorView(obligation: nil)
        }
    }

    private var notificationPage: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "bell.badge.fill")
                .font(.system(size: 80))
                .foregroundStyle(.tint)
                .padding(.bottom, 8)

            Text("Stay on Top of Things")
                .font(.title)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            Text("Enable notifications to get timely reminders before your obligations are due.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                Task {
                    await NotificationService.requestPermission()
                }
            } label: {
                Label("Enable Notifications", systemImage: "bell")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.bordered)
            .padding(.horizontal, 40)

            Spacer()
            Spacer()
        }
    }
}

#Preview {
    OnboardingView()
        .modelContainer(for: Obligation.self, inMemory: true)
}
