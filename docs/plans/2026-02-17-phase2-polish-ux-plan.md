# Phase 2: Polish & UX Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Make the Life Admin MVP feel complete with onboarding, notification deep-linking, and visual polish.

**Architecture:** New onboarding flow presented as `.fullScreenCover` on first launch. `NavigationCoordinator` @Observable class manages tab selection and deep-link state. NotificationDelegate handles notification taps. Visual polish touches existing views with minimal structural changes.

**Tech Stack:** SwiftUI (iOS 17+), SwiftData, UserNotifications, xcodegen

---

### Task 1: Create Onboarding Views

**Files:**
- Create: `LifeAdmin/Views/Onboarding/OnboardingPageView.swift`
- Create: `LifeAdmin/Views/Onboarding/OnboardingView.swift`

**Step 1: Create OnboardingPageView**

Create `LifeAdmin/Views/Onboarding/OnboardingPageView.swift`:

```swift
import SwiftUI

struct OnboardingPageView: View {
    let systemImage: String
    let title: String
    let description: String

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: systemImage)
                .font(.system(size: 80))
                .foregroundStyle(.tint)
                .padding(.bottom, 8)

            Text(title)
                .font(.title)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            Text(description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()
            Spacer()
        }
    }
}

#Preview {
    OnboardingPageView(
        systemImage: "checklist",
        title: "Your Personal Operations Dashboard",
        description: "Track renewals, subscriptions, and obligations in one calm place."
    )
}
```

**Step 2: Create OnboardingView**

Create `LifeAdmin/Views/Onboarding/OnboardingView.swift`:

```swift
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
```

**Step 3: Build to verify compilation**

Run: `xcodegen generate && xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 4: Commit**

```bash
git add LifeAdmin/Views/Onboarding/OnboardingPageView.swift LifeAdmin/Views/Onboarding/OnboardingView.swift LifeAdmin.xcodeproj/project.pbxproj
git commit -m "feat: add onboarding walkthrough views"
```

---

### Task 2: Create NavigationCoordinator

**Files:**
- Create: `LifeAdmin/NavigationCoordinator.swift`

**Step 1: Create NavigationCoordinator with AppTab enum**

Create `LifeAdmin/NavigationCoordinator.swift`:

```swift
import SwiftUI

enum AppTab: Int {
    case dashboard, obligations, vault, settings
}

@Observable
class NavigationCoordinator {
    var selectedTab: AppTab = .dashboard
    var deepLinkObligationID: UUID?
    var dashboardPath = NavigationPath()

    private var notificationDelegate: NotificationDelegate?

    func setupNotificationHandling() {
        let delegate = NotificationDelegate(coordinator: self)
        self.notificationDelegate = delegate
        UNUserNotificationCenter.current().delegate = delegate
    }
}
```

**Step 2: Create NotificationDelegate in the same file**

Append to `LifeAdmin/NavigationCoordinator.swift`:

```swift
import UserNotifications

class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    private weak var coordinator: NavigationCoordinator?

    init(coordinator: NavigationCoordinator) {
        self.coordinator = coordinator
        super.init()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        guard let idString = userInfo["obligationID"] as? String,
              let id = UUID(uuidString: idString) else { return }

        await MainActor.run {
            coordinator?.selectedTab = .dashboard
            coordinator?.deepLinkObligationID = id
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
```

The full file should be:

```swift
import SwiftUI
import UserNotifications

enum AppTab: Int {
    case dashboard, obligations, vault, settings
}

@Observable
class NavigationCoordinator {
    var selectedTab: AppTab = .dashboard
    var deepLinkObligationID: UUID?
    var dashboardPath = NavigationPath()

    private var notificationDelegate: NotificationDelegate?

    func setupNotificationHandling() {
        let delegate = NotificationDelegate(coordinator: self)
        self.notificationDelegate = delegate
        UNUserNotificationCenter.current().delegate = delegate
    }
}

class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    private weak var coordinator: NavigationCoordinator?

    init(coordinator: NavigationCoordinator) {
        self.coordinator = coordinator
        super.init()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        guard let idString = userInfo["obligationID"] as? String,
              let id = UUID(uuidString: idString) else { return }

        await MainActor.run {
            coordinator?.selectedTab = .dashboard
            coordinator?.deepLinkObligationID = id
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
```

**Step 3: Build to verify compilation**

Run: `xcodegen generate && xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 4: Commit**

```bash
git add LifeAdmin/NavigationCoordinator.swift LifeAdmin.xcodeproj/project.pbxproj
git commit -m "feat: add NavigationCoordinator with notification delegate"
```

---

### Task 3: Wire Onboarding + Coordinator into App

**Files:**
- Modify: `LifeAdmin/LifeAdminApp.swift`
- Modify: `LifeAdmin/ContentView.swift`

**Step 1: Update LifeAdminApp to inject NavigationCoordinator**

Replace the full contents of `LifeAdmin/LifeAdminApp.swift` with:

```swift
import SwiftUI
import SwiftData

@main
struct LifeAdminApp: App {
    @State private var biometricService = BiometricService()
    @State private var navigationCoordinator = NavigationCoordinator()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(biometricService)
                .environment(navigationCoordinator)
                .onAppear {
                    navigationCoordinator.setupNotificationHandling()
                    Task {
                        await NotificationService.requestPermission()
                    }
                }
        }
        .modelContainer(for: [
            Obligation.self,
            Attachment.self,
            CompletionRecord.self
        ])
    }
}
```

**Step 2: Update ContentView with onboarding, tabs, and overdue badge**

Replace the full contents of `LifeAdmin/ContentView.swift` with:

```swift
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
```

**Step 3: Build to verify compilation**

Run: `xcodegen generate && xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 4: Commit**

```bash
git add LifeAdmin/LifeAdminApp.swift LifeAdmin/ContentView.swift LifeAdmin.xcodeproj/project.pbxproj
git commit -m "feat: wire onboarding and NavigationCoordinator into app"
```

---

### Task 4: Add Obligation ID to Notification UserInfo

**Files:**
- Modify: `LifeAdmin/Services/NotificationService.swift:27-34`
- Modify: `LifeAdminTests/NotificationServiceTests.swift`

**Step 1: Write failing test for userInfo**

Add to `LifeAdminTests/NotificationServiceTests.swift`, before the closing `}`:

```swift
    func testNotificationContentIncludesObligationID() {
        let obligationID = UUID()
        let content = NotificationService.makeContent(
            title: "Test",
            category: .insurance,
            daysUntilDue: 7,
            obligationID: obligationID
        )

        XCTAssertEqual(content.userInfo["obligationID"] as? String, obligationID.uuidString)
    }
```

**Step 2: Run test to verify it fails**

Run: `xcodegen generate && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | grep -E "(error:|passed|failed)"`

Expected: Compilation error — `makeContent` doesn't accept `obligationID` parameter.

**Step 3: Update makeContent to accept obligationID**

In `LifeAdmin/Services/NotificationService.swift`, replace the `makeContent` method (lines 53-67) with:

```swift
    static func makeContent(
        title: String,
        category: ObligationCategory,
        daysUntilDue: Int,
        obligationID: UUID? = nil
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        if daysUntilDue == 1 {
            content.body = "Due tomorrow — \(category.displayName)"
        } else {
            content.body = "Due in \(daysUntilDue) days — \(category.displayName)"
        }
        content.sound = .default
        if let obligationID {
            content.userInfo = ["obligationID": obligationID.uuidString]
        }
        return content
    }
```

**Step 4: Update scheduleNotifications to pass obligationID**

In `LifeAdmin/Services/NotificationService.swift`, replace the content creation in `scheduleNotifications` (lines 27-31) with:

```swift
            let content = makeContent(
                title: obligation.title,
                category: obligation.category,
                daysUntilDue: offset,
                obligationID: obligation.id
            )
```

**Step 5: Run tests to verify they pass**

Run: `xcodegen generate && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -quiet`

Expected: All tests pass.

**Step 6: Commit**

```bash
git add LifeAdmin/Services/NotificationService.swift LifeAdminTests/NotificationServiceTests.swift LifeAdmin.xcodeproj/project.pbxproj
git commit -m "feat: include obligation ID in notification userInfo for deep-linking"
```

---

### Task 5: Wire Deep-Link Navigation in DashboardView

**Files:**
- Modify: `LifeAdmin/Views/Dashboard/DashboardView.swift`

**Step 1: Add deep-link handling to DashboardView**

Replace the full contents of `LifeAdmin/Views/Dashboard/DashboardView.swift` with:

```swift
import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(NavigationCoordinator.self) private var coordinator
    @Query(sort: \Obligation.dueDate) private var obligations: [Obligation]

    var body: some View {
        VStack(spacing: 0) {
            AdminLoadCard(obligations: obligations)
                .padding()

            TimelineView(obligations: obligations)
        }
        .navigationTitle("Life Admin")
        .navigationDestination(for: Obligation.self) { obligation in
            ObligationDetailView(obligation: obligation)
        }
        .onChange(of: coordinator.deepLinkObligationID) { _, id in
            guard let id,
                  let obligation = obligations.first(where: { $0.id == id }) else { return }
            coordinator.dashboardPath.append(obligation)
            coordinator.deepLinkObligationID = nil
        }
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
    .environment(NavigationCoordinator())
}
```

**Step 2: Build to verify compilation**

Run: `xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Dashboard/DashboardView.swift
git commit -m "feat: handle notification deep-link navigation in DashboardView"
```

---

### Task 6: Dashboard Empty State

**Files:**
- Modify: `LifeAdmin/Views/Dashboard/DashboardView.swift`

**Step 1: Add empty state to DashboardView**

In `LifeAdmin/Views/Dashboard/DashboardView.swift`, replace the body content (the `VStack` inside `var body`) with:

```swift
        Group {
            if obligations.isEmpty {
                VStack(spacing: 20) {
                    Spacer()

                    Image(systemName: "checklist")
                        .font(.system(size: 64))
                        .foregroundStyle(.secondary)

                    Text("Your Personal Operations Dashboard")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)

                    Text("Add your first obligation to get started.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    Spacer()
                }
                .padding()
            } else {
                VStack(spacing: 0) {
                    AdminLoadCard(obligations: obligations)
                        .padding()

                    TimelineView(obligations: obligations)
                }
            }
        }
        .navigationTitle("Life Admin")
        .navigationDestination(for: Obligation.self) { obligation in
            ObligationDetailView(obligation: obligation)
        }
        .onChange(of: coordinator.deepLinkObligationID) { _, id in
            guard let id,
                  let obligation = obligations.first(where: { $0.id == id }) else { return }
            coordinator.dashboardPath.append(obligation)
            coordinator.deepLinkObligationID = nil
        }
```

**Step 2: Build to verify**

Run: `xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Dashboard/DashboardView.swift
git commit -m "feat: add welcoming empty state to Dashboard"
```

---

### Task 7: Delete Confirmation

**Files:**
- Modify: `LifeAdmin/Views/Obligations/ObligationListView.swift`

**Step 1: Add delete confirmation state and dialog**

In `LifeAdmin/Views/Obligations/ObligationListView.swift`:

1. Add a new `@State` property after `obligationToEdit`:

```swift
    @State private var obligationToDelete: Obligation?
```

2. Replace the `.swipeActions(edge: .trailing)` block (lines 29-35) with:

```swift
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        obligationToDelete = obligation
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
```

3. Add a `.confirmationDialog` modifier after the `.overlay` block (after line 90), before the closing `}` of `body`:

```swift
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
```

**Step 2: Build to verify**

Run: `xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Obligations/ObligationListView.swift
git commit -m "feat: add delete confirmation dialog"
```

---

### Task 8: Completion Animation & Haptic

**Files:**
- Modify: `LifeAdmin/Views/Obligations/ObligationListView.swift:98-103`
- Modify: `LifeAdmin/Views/Obligations/ObligationDetailView.swift:111-115`

**Step 1: Update haptic in ObligationListView**

In `LifeAdmin/Views/Obligations/ObligationListView.swift`, replace the `completeObligation` method with:

```swift
    private func completeObligation(_ obligation: Obligation) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        withAnimation {
            RecurrenceService.completeObligation(obligation)
        }
        NotificationService.scheduleNotifications(for: obligation)
    }
```

**Step 2: Update haptic in ObligationDetailView**

In `LifeAdmin/Views/Obligations/ObligationDetailView.swift`, replace the "Mark as Complete" Button action (lines 111-115) with:

```swift
                    Button {
                        let generator = UINotificationFeedbackGenerator()
                        generator.notificationOccurred(.success)
                        withAnimation {
                            RecurrenceService.completeObligation(obligation)
                        }
                        NotificationService.scheduleNotifications(for: obligation)
                    } label: {
```

**Step 3: Build to verify**

Run: `xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 4: Commit**

```bash
git add LifeAdmin/Views/Obligations/ObligationListView.swift LifeAdmin/Views/Obligations/ObligationDetailView.swift
git commit -m "feat: improve completion haptic to success feedback with animation"
```

---

### Task 9: Completed Obligation Styling

**Files:**
- Modify: `LifeAdmin/Views/Obligations/ObligationRowView.swift`

**Step 1: Add completed styling to ObligationRowView**

In `LifeAdmin/Views/Obligations/ObligationRowView.swift`, make these changes:

1. Add `.strikethrough` to the title Text (line 20-21). Replace:

```swift
                Text(obligation.title)
                    .font(.headline)
```

with:

```swift
                Text(obligation.title)
                    .font(.headline)
                    .strikethrough(obligation.isCompleted)
```

2. Replace the entire right-side `VStack(alignment: .trailing)` block (lines 34-60) with:

```swift
            VStack(alignment: .trailing, spacing: 2) {
                if obligation.isCompleted {
                    Text("Completed")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                } else {
                    Text(obligation.dueDate, style: .date)
                        .font(.subheadline)
                        .foregroundStyle(isOverdue ? .red : isUrgent ? .orange : .secondary)

                    if isOverdue {
                        Text("Overdue")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.red)
                    } else if daysUntilDue == 0 {
                        Text("Today")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.orange)
                    } else {
                        Text("\(daysUntilDue)d")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    if obligation.recurrenceRule != nil {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
```

3. Add `.opacity` to the outer `HStack` (line 62). Replace:

```swift
        .padding(.vertical, 4)
```

with:

```swift
        .padding(.vertical, 4)
        .opacity(obligation.isCompleted ? 0.5 : 1.0)
```

**Step 2: Build to verify**

Run: `xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Obligations/ObligationRowView.swift
git commit -m "feat: add strikethrough and dimming for completed obligations"
```

---

### Task 10: Smooth Transitions & Pull-to-Refresh

**Files:**
- Modify: `LifeAdmin/Views/Dashboard/TimelineView.swift`

**Step 1: Add animation to segment changes and refreshable to List**

In `LifeAdmin/Views/Dashboard/TimelineView.swift`, make these changes:

1. Add `.animation` modifier to the outer `VStack`. Replace line 48:

```swift
    var body: some View {
        VStack(spacing: 0) {
```

with:

```swift
    var body: some View {
        VStack(spacing: 0) {
```

Actually — add `.animation(.default, value: segment)` to the content below the picker. Replace the `if filtered.isEmpty` block and the `else` block (lines 59-108) with:

```swift
            if filtered.isEmpty {
                ContentUnavailableView(
                    "Nothing Upcoming",
                    systemImage: "calendar",
                    description: Text("No obligations in this period.")
                )
            } else {
                List {
                    switch segment {
                    case .thirtyDays:
                        ForEach(filtered) { obligation in
                            NavigationLink(value: obligation) {
                                ObligationTimelineCard(obligation: obligation)
                            }
                        }

                    case .threeMonths, .twelveMonths:
                        ForEach(groupedByMonth, id: \.key) { group in
                            Section {
                                ForEach(group.obligations) { obligation in
                                    NavigationLink(value: obligation) {
                                        if segment == .twelveMonths {
                                            HStack {
                                                Circle()
                                                    .fill(obligation.category.color)
                                                    .frame(width: 8, height: 8)
                                                Text(obligation.title)
                                                    .font(.subheadline)
                                                    .lineLimit(1)
                                                Spacer()
                                                Text(obligation.dueDate, format: .dateTime.day().month(.abbreviated))
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        } else {
                                            ObligationTimelineCard(obligation: obligation)
                                        }
                                    }
                                }
                            } header: {
                                MonthGroupHeader(
                                    monthLabel: group.key,
                                    totalCost: group.totalCost
                                )
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .refreshable { }
            }
        }
        .animation(.default, value: segment)
```

The key changes are:
- Added `.refreshable { }` after `.listStyle(.plain)` — SwiftData `@Query` auto-updates, so the closure is empty (the pull animation still provides visual feedback)
- Added `.animation(.default, value: segment)` on the closing `}` of the VStack

**Step 2: Build to verify**

Run: `xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Dashboard/TimelineView.swift
git commit -m "feat: add smooth segment transitions and pull-to-refresh"
```

---

### Task 11: Regenerate, Build, and Run Full Tests

**Files:** None (verification only)

**Step 1: Regenerate Xcode project**

Run: `xcodegen generate`

Expected: "Created project at LifeAdmin.xcodeproj"

**Step 2: Full build**

Run: `xcodebuild build -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'generic/platform=iOS Simulator' -quiet`

Expected: BUILD SUCCEEDED with no errors or warnings from our code.

**Step 3: Run all tests**

Run: `xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | grep -E "(passed|failed|Test Suite.*Executed)"`

Expected: All 16 tests pass (15 existing + 1 new notification userInfo test).

**Step 4: Commit any remaining project file changes**

If `project.pbxproj` changed from regeneration:

```bash
git add LifeAdmin.xcodeproj/project.pbxproj
git commit -m "chore: regenerate Xcode project"
```
