# Life Admin Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build an iOS app that serves as a personal operations dashboard for tracking obligations, renewals, subscriptions, and recurring admin tasks.

**Architecture:** SwiftUI app with SwiftData persistence and CloudKit sync. Three-tab layout (Dashboard, Obligations, Vault). Local notifications for reminders. Business logic lives in service classes that are unit-testable.

**Tech Stack:** Swift, SwiftUI, SwiftData, CloudKit, UNUserNotificationCenter, QuickLook, LocalAuthentication, XCTest

---

## Project Structure

```
life-admin/
├── project.yml                          # xcodegen project spec
├── LifeAdmin/
│   ├── LifeAdminApp.swift               # App entry point + ModelContainer
│   ├── ContentView.swift                # TabView shell
│   ├── Models/
│   │   ├── Obligation.swift             # @Model
│   │   ├── Attachment.swift             # @Model
│   │   ├── CompletionRecord.swift       # @Model
│   │   ├── ObligationCategory.swift     # Enum + colors
│   │   └── RecurrenceRule.swift         # Enum
│   ├── Services/
│   │   ├── RecurrenceService.swift      # Due date advancement
│   │   ├── NotificationService.swift    # Schedule/cancel local notifications
│   │   ├── AttachmentService.swift      # File storage helpers
│   │   └── BiometricService.swift       # Face ID / Touch ID
│   ├── Views/
│   │   ├── Dashboard/
│   │   │   ├── DashboardView.swift
│   │   │   ├── AdminLoadCard.swift
│   │   │   ├── TimelineView.swift
│   │   │   ├── ObligationTimelineCard.swift
│   │   │   └── MonthGroupHeader.swift
│   │   ├── Obligations/
│   │   │   ├── ObligationListView.swift
│   │   │   ├── ObligationDetailView.swift
│   │   │   ├── ObligationEditorView.swift
│   │   │   └── ObligationRowView.swift
│   │   ├── Vault/
│   │   │   ├── VaultView.swift
│   │   │   └── AttachmentGridItem.swift
│   │   ├── Settings/
│   │   │   └── SettingsView.swift
│   │   └── Components/
│   │       ├── CategoryBadge.swift
│   │       └── CostLabel.swift
│   └── Assets.xcassets/
├── LifeAdminTests/
│   ├── RecurrenceServiceTests.swift
│   ├── NotificationServiceTests.swift
│   ├── AttachmentServiceTests.swift
│   ├── ObligationModelTests.swift
│   └── DateHelperTests.swift
└── docs/plans/
```

---

### Task 1: Project Setup

**Files:**
- Create: `life-admin/project.yml`
- Create: `life-admin/LifeAdmin/LifeAdminApp.swift`
- Create: `life-admin/LifeAdmin/Info.plist`

**Step 1: Install xcodegen (if not already installed)**

Run: `brew install xcodegen`
Expected: xcodegen available at command line

**Step 2: Create the xcodegen project spec**

Create `project.yml`:

```yaml
name: LifeAdmin
options:
  bundleIdPrefix: com.lifeadmin
  deploymentTarget:
    iOS: "17.0"
  xcodeVersion: "15.0"
  generateEmptyDirectories: true
settings:
  base:
    SWIFT_VERSION: "5.9"
    DEVELOPMENT_TEAM: ""
targets:
  LifeAdmin:
    type: application
    platform: iOS
    sources:
      - LifeAdmin
    settings:
      base:
        INFOPLIST_FILE: LifeAdmin/Info.plist
        PRODUCT_BUNDLE_IDENTIFIER: com.lifeadmin.app
        CODE_SIGN_ENTITLEMENTS: LifeAdmin/LifeAdmin.entitlements
    entitlements:
      path: LifeAdmin/LifeAdmin.entitlements
      properties:
        com.apple.developer.icloud-container-identifiers:
          - "iCloud.com.lifeadmin.app"
        com.apple.developer.icloud-services:
          - "CloudKit"
  LifeAdminTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - LifeAdminTests
    dependencies:
      - target: LifeAdmin
    settings:
      base:
        TEST_HOST: "$(BUILT_PRODUCTS_DIR)/LifeAdmin.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/LifeAdmin"
        BUNDLE_LOADER: "$(TEST_HOST)"
```

**Step 3: Create Info.plist**

Create `LifeAdmin/Info.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSCameraUsageDescription</key>
    <string>Life Admin needs camera access to photograph documents and receipts.</string>
    <key>NSPhotoLibraryUsageDescription</key>
    <string>Life Admin needs photo library access to attach document images.</string>
    <key>NSFaceIDUsageDescription</key>
    <string>Life Admin uses Face ID to protect your document vault.</string>
</dict>
</plist>
```

**Step 4: Create the app entry point**

Create `LifeAdmin/LifeAdminApp.swift`:

```swift
import SwiftUI
import SwiftData

@main
struct LifeAdminApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Obligation.self)
    }
}
```

**Step 5: Create placeholder ContentView**

Create `LifeAdmin/ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Life Admin")
    }
}

#Preview {
    ContentView()
}
```

**Step 6: Create directory structure and generate project**

Run:
```bash
cd /Users/robertfridzema/workspace/life-admin
mkdir -p LifeAdmin/Models LifeAdmin/Services LifeAdmin/Views/Dashboard LifeAdmin/Views/Obligations LifeAdmin/Views/Vault LifeAdmin/Views/Settings LifeAdmin/Views/Components LifeAdmin/Assets.xcassets LifeAdminTests
xcodegen generate
```

Expected: `LifeAdmin.xcodeproj` created successfully

**Step 7: Verify it builds**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 8: Commit**

```bash
git add -A
git commit -m "chore: scaffold Xcode project with xcodegen

SwiftUI app targeting iOS 17 with SwiftData and CloudKit entitlements.
Includes unit test target."
```

---

### Task 2: Data Models — Enums

**Files:**
- Create: `LifeAdmin/Models/ObligationCategory.swift`
- Create: `LifeAdmin/Models/RecurrenceRule.swift`

**Step 1: Create ObligationCategory enum**

Create `LifeAdmin/Models/ObligationCategory.swift`:

```swift
import SwiftUI

enum ObligationCategory: String, Codable, CaseIterable, Identifiable {
    case insurance
    case car
    case home
    case travel
    case health
    case financial
    case legal
    case subscription

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .insurance: "Insurance"
        case .car: "Car"
        case .home: "Home"
        case .travel: "Travel"
        case .health: "Health"
        case .financial: "Financial"
        case .legal: "Legal"
        case .subscription: "Subscription"
        }
    }

    var color: Color {
        switch self {
        case .insurance: Color.blue
        case .car: Color(red: 0.44, green: 0.50, blue: 0.56)
        case .home: Color.brown
        case .travel: Color.teal
        case .health: Color.green
        case .financial: Color.orange
        case .legal: Color.purple
        case .subscription: Color(red: 0.93, green: 0.46, blue: 0.36)
        }
    }

    var systemImage: String {
        switch self {
        case .insurance: "shield.fill"
        case .car: "car.fill"
        case .home: "house.fill"
        case .travel: "airplane"
        case .health: "heart.fill"
        case .financial: "eurosign.circle.fill"
        case .legal: "doc.text.fill"
        case .subscription: "arrow.triangle.2.circlepath"
        }
    }
}
```

**Step 2: Create RecurrenceRule enum**

Create `LifeAdmin/Models/RecurrenceRule.swift`:

```swift
import Foundation

enum RecurrenceRule: Codable, Hashable {
    case monthly
    case quarterly
    case yearly
    case custom(days: Int)

    var displayName: String {
        switch self {
        case .monthly: "Monthly"
        case .quarterly: "Quarterly"
        case .yearly: "Yearly"
        case .custom(let days): "Every \(days) days"
        }
    }

    func nextDate(after date: Date) -> Date {
        let calendar = Calendar.current
        switch self {
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: date)!
        case .quarterly:
            return calendar.date(byAdding: .month, value: 3, to: date)!
        case .yearly:
            return calendar.date(byAdding: .year, value: 1, to: date)!
        case .custom(let days):
            return calendar.date(byAdding: .day, value: days, to: date)!
        }
    }
}
```

**Step 3: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 4: Commit**

```bash
git add LifeAdmin/Models/ObligationCategory.swift LifeAdmin/Models/RecurrenceRule.swift
git commit -m "feat: add ObligationCategory and RecurrenceRule enums

8 categories with colors and SF Symbols. Recurrence supports
monthly, quarterly, yearly, and custom day intervals."
```

---

### Task 3: Data Models — SwiftData Models

**Files:**
- Create: `LifeAdmin/Models/Obligation.swift`
- Create: `LifeAdmin/Models/Attachment.swift`
- Create: `LifeAdmin/Models/CompletionRecord.swift`
- Create: `LifeAdminTests/ObligationModelTests.swift`

**Step 1: Write failing test for Obligation model**

Create `LifeAdminTests/ObligationModelTests.swift`:

```swift
import XCTest
import SwiftData
@testable import LifeAdmin

final class ObligationModelTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() {
        super.setUp()
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try! ModelContainer(
            for: Obligation.self,
            configurations: config
        )
        context = ModelContext(container)
    }

    override func tearDown() {
        container = nil
        context = nil
        super.tearDown()
    }

    func testCreateObligation() {
        let obligation = Obligation(
            title: "Car Insurance",
            category: .car,
            dueDate: Date()
        )
        context.insert(obligation)

        XCTAssertNotNil(obligation.id)
        XCTAssertEqual(obligation.title, "Car Insurance")
        XCTAssertEqual(obligation.category, .car)
        XCTAssertFalse(obligation.isCompleted)
        XCTAssertEqual(obligation.reminderOffsets, [30, 7, 1])
        XCTAssertTrue(obligation.attachments.isEmpty)
        XCTAssertTrue(obligation.completionRecords.isEmpty)
    }

    func testObligationWithOptionalFields() {
        let obligation = Obligation(
            title: "Netflix",
            category: .subscription,
            dueDate: Date(),
            recurrenceRule: .monthly,
            cost: 12.99,
            notes: "Family plan"
        )
        context.insert(obligation)

        XCTAssertEqual(obligation.recurrenceRule, .monthly)
        XCTAssertEqual(obligation.cost, 12.99)
        XCTAssertEqual(obligation.notes, "Family plan")
    }

    func testCompletionRecordRelationship() {
        let obligation = Obligation(
            title: "Rent",
            category: .home,
            dueDate: Date()
        )
        context.insert(obligation)

        let record = CompletionRecord(
            dueDate: obligation.dueDate,
            note: "Paid via bank transfer"
        )
        record.obligation = obligation
        obligation.completionRecords.append(record)
        context.insert(record)

        XCTAssertEqual(obligation.completionRecords.count, 1)
        XCTAssertEqual(obligation.completionRecords.first?.note, "Paid via bank transfer")
    }

    func testAttachmentRelationship() {
        let obligation = Obligation(
            title: "Home Insurance",
            category: .insurance,
            dueDate: Date()
        )
        context.insert(obligation)

        let attachment = Attachment(
            fileName: "policy.pdf",
            fileType: "pdf",
            storedPath: "attachments/\(obligation.id.uuidString)/policy.pdf"
        )
        attachment.obligation = obligation
        obligation.attachments.append(attachment)
        context.insert(attachment)

        XCTAssertEqual(obligation.attachments.count, 1)
        XCTAssertEqual(obligation.attachments.first?.fileName, "policy.pdf")
    }
}
```

**Step 2: Run tests to verify they fail**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -10`
Expected: Build FAILS — `Obligation`, `Attachment`, `CompletionRecord` not defined

**Step 3: Create Obligation model**

Create `LifeAdmin/Models/Obligation.swift`:

```swift
import Foundation
import SwiftData

@Model
final class Obligation {
    var id: UUID
    var title: String
    var category: ObligationCategory
    var dueDate: Date
    var recurrenceRule: RecurrenceRule?
    var cost: Decimal?
    var notes: String?
    var reminderOffsets: [Int]
    var isCompleted: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Attachment.obligation)
    var attachments: [Attachment]

    @Relationship(deleteRule: .cascade, inverse: \CompletionRecord.obligation)
    var completionRecords: [CompletionRecord]

    init(
        title: String,
        category: ObligationCategory,
        dueDate: Date,
        recurrenceRule: RecurrenceRule? = nil,
        cost: Decimal? = nil,
        notes: String? = nil,
        reminderOffsets: [Int] = [30, 7, 1]
    ) {
        self.id = UUID()
        self.title = title
        self.category = category
        self.dueDate = dueDate
        self.recurrenceRule = recurrenceRule
        self.cost = cost
        self.notes = notes
        self.reminderOffsets = reminderOffsets
        self.isCompleted = false
        self.createdAt = Date()
        self.attachments = []
        self.completionRecords = []
    }
}
```

**Step 4: Create Attachment model**

Create `LifeAdmin/Models/Attachment.swift`:

```swift
import Foundation
import SwiftData

@Model
final class Attachment {
    var id: UUID
    var fileName: String
    var fileType: String
    var storedPath: String
    var obligation: Obligation?

    init(fileName: String, fileType: String, storedPath: String) {
        self.id = UUID()
        self.fileName = fileName
        self.fileType = fileType
        self.storedPath = storedPath
    }
}
```

**Step 5: Create CompletionRecord model**

Create `LifeAdmin/Models/CompletionRecord.swift`:

```swift
import Foundation
import SwiftData

@Model
final class CompletionRecord {
    var id: UUID
    var completedAt: Date
    var dueDate: Date
    var note: String?
    var obligation: Obligation?

    init(dueDate: Date, note: String? = nil) {
        self.id = UUID()
        self.completedAt = Date()
        self.dueDate = dueDate
        self.note = note
    }
}
```

**Step 6: Run tests to verify they pass**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -10`
Expected: `** TEST SUCCEEDED **` — all 4 tests pass

**Step 7: Commit**

```bash
git add LifeAdmin/Models/Obligation.swift LifeAdmin/Models/Attachment.swift LifeAdmin/Models/CompletionRecord.swift LifeAdminTests/ObligationModelTests.swift
git commit -m "feat: add SwiftData models for Obligation, Attachment, CompletionRecord

Models use @Relationship with cascade delete rules.
Obligation has default reminder offsets [30, 7, 1].
Includes unit tests for creation and relationships."
```

---

### Task 4: Recurrence Service

**Files:**
- Create: `LifeAdmin/Services/RecurrenceService.swift`
- Create: `LifeAdminTests/RecurrenceServiceTests.swift`

**Step 1: Write failing tests for RecurrenceService**

Create `LifeAdminTests/RecurrenceServiceTests.swift`:

```swift
import XCTest
import SwiftData
@testable import LifeAdmin

final class RecurrenceServiceTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() {
        super.setUp()
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try! ModelContainer(for: Obligation.self, configurations: config)
        context = ModelContext(container)
    }

    override func tearDown() {
        container = nil
        context = nil
        super.tearDown()
    }

    func testCompleteMonthlyObligation() {
        let dueDate = makeDate(year: 2026, month: 3, day: 15)
        let obligation = Obligation(
            title: "Netflix",
            category: .subscription,
            dueDate: dueDate,
            recurrenceRule: .monthly,
            cost: 12.99
        )
        context.insert(obligation)

        RecurrenceService.completeObligation(obligation, note: "Paid")

        XCTAssertFalse(obligation.isCompleted)
        XCTAssertEqual(obligation.completionRecords.count, 1)
        XCTAssertEqual(obligation.completionRecords.first?.dueDate, dueDate)
        XCTAssertEqual(obligation.completionRecords.first?.note, "Paid")

        let expectedNext = makeDate(year: 2026, month: 4, day: 15)
        XCTAssertEqual(
            Calendar.current.dateComponents([.year, .month, .day], from: obligation.dueDate),
            Calendar.current.dateComponents([.year, .month, .day], from: expectedNext)
        )
    }

    func testCompleteYearlyObligation() {
        let dueDate = makeDate(year: 2026, month: 6, day: 1)
        let obligation = Obligation(
            title: "Car Insurance",
            category: .car,
            dueDate: dueDate,
            recurrenceRule: .yearly
        )
        context.insert(obligation)

        RecurrenceService.completeObligation(obligation)

        let expectedNext = makeDate(year: 2027, month: 6, day: 1)
        XCTAssertEqual(
            Calendar.current.dateComponents([.year, .month, .day], from: obligation.dueDate),
            Calendar.current.dateComponents([.year, .month, .day], from: expectedNext)
        )
    }

    func testCompleteNonRecurringObligation() {
        let obligation = Obligation(
            title: "Passport Renewal",
            category: .legal,
            dueDate: Date()
        )
        context.insert(obligation)
        let originalDate = obligation.dueDate

        RecurrenceService.completeObligation(obligation)

        XCTAssertTrue(obligation.isCompleted)
        XCTAssertEqual(obligation.dueDate, originalDate)
        XCTAssertEqual(obligation.completionRecords.count, 1)
    }

    func testCompleteCustomIntervalObligation() {
        let dueDate = makeDate(year: 2026, month: 1, day: 1)
        let obligation = Obligation(
            title: "Water Filter",
            category: .home,
            dueDate: dueDate,
            recurrenceRule: .custom(days: 90)
        )
        context.insert(obligation)

        RecurrenceService.completeObligation(obligation)

        let expectedNext = makeDate(year: 2026, month: 4, day: 1)
        XCTAssertEqual(
            Calendar.current.dateComponents([.year, .month, .day], from: obligation.dueDate),
            Calendar.current.dateComponents([.year, .month, .day], from: expectedNext)
        )
    }

    // MARK: - Helpers

    private func makeDate(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return Calendar.current.date(from: components)!
    }
}
```

**Step 2: Run tests to verify they fail**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -10`
Expected: FAIL — `RecurrenceService` not defined

**Step 3: Implement RecurrenceService**

Create `LifeAdmin/Services/RecurrenceService.swift`:

```swift
import Foundation

enum RecurrenceService {

    /// Completes an obligation: creates a CompletionRecord, then either
    /// advances the due date (if recurring) or marks it completed (if one-time).
    static func completeObligation(_ obligation: Obligation, note: String? = nil) {
        let record = CompletionRecord(dueDate: obligation.dueDate, note: note)
        record.obligation = obligation
        obligation.completionRecords.append(record)

        if let rule = obligation.recurrenceRule {
            obligation.dueDate = rule.nextDate(after: obligation.dueDate)
            obligation.isCompleted = false
        } else {
            obligation.isCompleted = true
        }
    }
}
```

**Step 4: Run tests to verify they pass**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -10`
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add LifeAdmin/Services/RecurrenceService.swift LifeAdminTests/RecurrenceServiceTests.swift
git commit -m "feat: add RecurrenceService for obligation completion

Handles recurring (advance due date) and one-time (mark complete)
obligations. Creates CompletionRecord with history on each completion."
```

---

### Task 5: Notification Service

**Files:**
- Create: `LifeAdmin/Services/NotificationService.swift`
- Create: `LifeAdminTests/NotificationServiceTests.swift`

**Step 1: Write failing tests**

Create `LifeAdminTests/NotificationServiceTests.swift`:

```swift
import XCTest
import UserNotifications
@testable import LifeAdmin

final class NotificationServiceTests: XCTestCase {

    func testNotificationIdentifiers() {
        let obligationID = UUID()
        let offsets = [30, 7, 1]

        let ids = offsets.map { offset in
            NotificationService.notificationID(for: obligationID, offset: offset)
        }

        XCTAssertEqual(ids.count, 3)
        XCTAssertTrue(ids[0].contains(obligationID.uuidString))
        XCTAssertTrue(ids[0].contains("30"))
        XCTAssertTrue(ids[1].contains("7"))
        XCTAssertTrue(ids[2].contains("1"))
    }

    func testNotificationContentGeneration() {
        let content = NotificationService.makeContent(
            title: "Car Insurance",
            category: .car,
            daysUntilDue: 7
        )

        XCTAssertEqual(content.title, "Car Insurance")
        XCTAssertTrue(content.body.contains("7 days"))
        XCTAssertEqual(content.sound, .default)
    }

    func testNotificationTriggerDate() {
        let dueDate = Calendar.current.date(byAdding: .day, value: 30, to: Date())!
        let trigger = NotificationService.makeTrigger(dueDate: dueDate, offsetDays: 30)

        XCTAssertNotNil(trigger)
        // Trigger should fire approximately now (30 days before a date 30 days from now)
    }

    func testNotificationTriggerInPastReturnsNil() {
        let pastDue = Calendar.current.date(byAdding: .day, value: -5, to: Date())!
        let trigger = NotificationService.makeTrigger(dueDate: pastDue, offsetDays: 30)

        XCTAssertNil(trigger)
    }
}
```

**Step 2: Run tests to verify they fail**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -10`
Expected: FAIL — `NotificationService` not defined

**Step 3: Implement NotificationService**

Create `LifeAdmin/Services/NotificationService.swift`:

```swift
import Foundation
import UserNotifications

enum NotificationService {

    // MARK: - Permission

    static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    // MARK: - Schedule

    static func scheduleNotifications(for obligation: Obligation) {
        cancelNotifications(for: obligation)

        for offset in obligation.reminderOffsets {
            guard let trigger = makeTrigger(dueDate: obligation.dueDate, offsetDays: offset) else {
                continue
            }

            let content = makeContent(
                title: obligation.title,
                category: obligation.category,
                daysUntilDue: offset
            )

            let id = notificationID(for: obligation.id, offset: offset)
            let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

            UNUserNotificationCenter.current().add(request)
        }
    }

    static func cancelNotifications(for obligation: Obligation) {
        let ids = obligation.reminderOffsets.map { offset in
            notificationID(for: obligation.id, offset: offset)
        }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    // MARK: - Helpers (internal for testing)

    static func notificationID(for obligationID: UUID, offset: Int) -> String {
        "\(obligationID.uuidString)-\(offset)"
    }

    static func makeContent(
        title: String,
        category: ObligationCategory,
        daysUntilDue: Int
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        if daysUntilDue == 1 {
            content.body = "Due tomorrow — \(category.displayName)"
        } else {
            content.body = "Due in \(daysUntilDue) days — \(category.displayName)"
        }
        content.sound = .default
        return content
    }

    static func makeTrigger(dueDate: Date, offsetDays: Int) -> UNCalendarNotificationTrigger? {
        let calendar = Calendar.current
        guard let triggerDate = calendar.date(byAdding: .day, value: -offsetDays, to: dueDate) else {
            return nil
        }

        // Don't schedule notifications in the past
        guard triggerDate > Date() else {
            return nil
        }

        var components = calendar.dateComponents([.year, .month, .day], from: triggerDate)
        components.hour = 9  // Notify at 9:00 AM
        components.minute = 0

        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }
}
```

**Step 4: Run tests to verify they pass**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -10`
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add LifeAdmin/Services/NotificationService.swift LifeAdminTests/NotificationServiceTests.swift
git commit -m "feat: add NotificationService for local notification scheduling

Schedules notifications at 9 AM for each reminder offset.
Skips past dates. Cancels old notifications on reschedule."
```

---

### Task 6: Attachment Service

**Files:**
- Create: `LifeAdmin/Services/AttachmentService.swift`
- Create: `LifeAdminTests/AttachmentServiceTests.swift`

**Step 1: Write failing tests**

Create `LifeAdminTests/AttachmentServiceTests.swift`:

```swift
import XCTest
@testable import LifeAdmin

final class AttachmentServiceTests: XCTestCase {

    private var testDirectory: URL!

    override func setUp() {
        super.setUp()
        testDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("LifeAdminTest-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: testDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: testDirectory)
        super.tearDown()
    }

    func testStoreFileCreatesDirectory() throws {
        let obligationID = UUID()
        let sourceData = "test content".data(using: .utf8)!
        let sourceURL = testDirectory.appendingPathComponent("test.pdf")
        try sourceData.write(to: sourceURL)

        let storedPath = try AttachmentService.storeFile(
            from: sourceURL,
            for: obligationID,
            baseDirectory: testDirectory
        )

        XCTAssertTrue(storedPath.contains(obligationID.uuidString))
        let fullPath = testDirectory.appendingPathComponent(storedPath)
        XCTAssertTrue(FileManager.default.fileExists(atPath: fullPath.path))
    }

    func testDeleteFile() throws {
        let obligationID = UUID()
        let dir = testDirectory
            .appendingPathComponent("attachments")
            .appendingPathComponent(obligationID.uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let file = dir.appendingPathComponent("test.pdf")
        try "content".data(using: .utf8)!.write(to: file)
        let relativePath = "attachments/\(obligationID.uuidString)/test.pdf"

        try AttachmentService.deleteFile(
            at: relativePath,
            baseDirectory: testDirectory
        )

        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testFileExtension() {
        XCTAssertEqual(AttachmentService.fileType(for: "document.pdf"), "pdf")
        XCTAssertEqual(AttachmentService.fileType(for: "photo.JPG"), "jpg")
        XCTAssertEqual(AttachmentService.fileType(for: "noextension"), "unknown")
    }
}
```

**Step 2: Run tests to verify they fail**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -10`
Expected: FAIL — `AttachmentService` not defined

**Step 3: Implement AttachmentService**

Create `LifeAdmin/Services/AttachmentService.swift`:

```swift
import Foundation

enum AttachmentService {

    static var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    /// Copies a file into the attachment storage directory and returns the relative path.
    static func storeFile(
        from sourceURL: URL,
        for obligationID: UUID,
        baseDirectory: URL? = nil
    ) throws -> String {
        let base = baseDirectory ?? documentsDirectory
        let relativePath = "attachments/\(obligationID.uuidString)/\(sourceURL.lastPathComponent)"
        let destinationURL = base.appendingPathComponent(relativePath)

        try FileManager.default.createDirectory(
            at: destinationURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)

        return relativePath
    }

    /// Deletes a stored attachment file.
    static func deleteFile(
        at relativePath: String,
        baseDirectory: URL? = nil
    ) throws {
        let base = baseDirectory ?? documentsDirectory
        let fileURL = base.appendingPathComponent(relativePath)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try FileManager.default.removeItem(at: fileURL)
        }
    }

    /// Returns the full URL for an attachment's relative path.
    static func fileURL(
        for relativePath: String,
        baseDirectory: URL? = nil
    ) -> URL {
        let base = baseDirectory ?? documentsDirectory
        return base.appendingPathComponent(relativePath)
    }

    /// Extracts file extension from a filename, lowercased.
    static func fileType(for fileName: String) -> String {
        let ext = (fileName as NSString).pathExtension.lowercased()
        return ext.isEmpty ? "unknown" : ext
    }
}
```

**Step 4: Run tests to verify they pass**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -10`
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add LifeAdmin/Services/AttachmentService.swift LifeAdminTests/AttachmentServiceTests.swift
git commit -m "feat: add AttachmentService for file storage

Stores files in Documents/attachments/{obligationID}/.
Supports store, delete, and URL resolution."
```

---

### Task 7: Biometric Service

**Files:**
- Create: `LifeAdmin/Services/BiometricService.swift`

**Step 1: Implement BiometricService**

Create `LifeAdmin/Services/BiometricService.swift`:

```swift
import Foundation
import LocalAuthentication
import SwiftUI

@Observable
final class BiometricService {
    private(set) var isAvailable = false
    var isVaultLocked = true
    var isLockEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "vaultLockEnabled") }
        set { UserDefaults.standard.set(newValue, forKey: "vaultLockEnabled") }
    }

    init() {
        checkAvailability()
    }

    func checkAvailability() {
        let context = LAContext()
        var error: NSError?
        isAvailable = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    func authenticate() async -> Bool {
        let context = LAContext()
        context.localizedReason = "Unlock your document vault"

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Access your document vault"
            )
            if success {
                await MainActor.run { isVaultLocked = false }
            }
            return success
        } catch {
            return false
        }
    }

    func lockVault() {
        isVaultLocked = true
    }
}
```

**Step 2: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 3: Commit**

```bash
git add LifeAdmin/Services/BiometricService.swift
git commit -m "feat: add BiometricService for Face ID vault lock

Observable class that tracks biometric availability, lock state,
and persists lock preference to UserDefaults."
```

---

### Task 8: App Shell — TabView Navigation

**Files:**
- Modify: `LifeAdmin/LifeAdminApp.swift`
- Modify: `LifeAdmin/ContentView.swift`

**Step 1: Update LifeAdminApp to inject services**

Replace `LifeAdmin/LifeAdminApp.swift`:

```swift
import SwiftUI
import SwiftData

@main
struct LifeAdminApp: App {
    @State private var biometricService = BiometricService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(biometricService)
                .onAppear {
                    Task {
                        await NotificationService.requestPermission()
                    }
                }
        }
        .modelContainer(for: Obligation.self)
    }
}
```

**Step 2: Build TabView shell in ContentView**

Replace `LifeAdmin/ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Dashboard", systemImage: "square.grid.2x2") {
                NavigationStack {
                    DashboardView()
                }
            }

            Tab("Obligations", systemImage: "list.bullet") {
                NavigationStack {
                    ObligationListView()
                }
            }

            Tab("Vault", systemImage: "lock.doc") {
                NavigationStack {
                    VaultView()
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Obligation.self, inMemory: true)
        .environment(BiometricService())
}
```

**Step 3: Create placeholder views for each tab**

Create `LifeAdmin/Views/Dashboard/DashboardView.swift`:

```swift
import SwiftUI

struct DashboardView: View {
    var body: some View {
        Text("Dashboard")
            .navigationTitle("Life Admin")
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
}
```

Create `LifeAdmin/Views/Obligations/ObligationListView.swift`:

```swift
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
```

Create `LifeAdmin/Views/Vault/VaultView.swift`:

```swift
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
```

**Step 4: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 5: Commit**

```bash
git add LifeAdmin/LifeAdminApp.swift LifeAdmin/ContentView.swift LifeAdmin/Views/Dashboard/DashboardView.swift LifeAdmin/Views/Obligations/ObligationListView.swift LifeAdmin/Views/Vault/VaultView.swift
git commit -m "feat: add TabView shell with Dashboard, Obligations, and Vault tabs

Three-tab navigation with NavigationStack per tab.
BiometricService injected as environment. Notification permission
requested on launch."
```

---

### Task 9: Shared Components

**Files:**
- Create: `LifeAdmin/Views/Components/CategoryBadge.swift`
- Create: `LifeAdmin/Views/Components/CostLabel.swift`

**Step 1: Create CategoryBadge**

Create `LifeAdmin/Views/Components/CategoryBadge.swift`:

```swift
import SwiftUI

struct CategoryBadge: View {
    let category: ObligationCategory

    var body: some View {
        Label(category.displayName, systemImage: category.systemImage)
            .font(.caption)
            .fontWeight(.medium)
            .foregroundStyle(category.color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(category.color.opacity(0.12), in: Capsule())
    }
}

#Preview {
    VStack(spacing: 8) {
        ForEach(ObligationCategory.allCases) { category in
            CategoryBadge(category: category)
        }
    }
    .padding()
}
```

**Step 2: Create CostLabel**

Create `LifeAdmin/Views/Components/CostLabel.swift`:

```swift
import SwiftUI

struct CostLabel: View {
    let amount: Decimal

    private var formatted: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "EUR"
        formatter.locale = Locale(identifier: "nl_NL")
        return formatter.string(from: amount as NSDecimalNumber) ?? "€\(amount)"
    }

    var body: some View {
        Text(formatted)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}

#Preview {
    VStack {
        CostLabel(amount: 12.99)
        CostLabel(amount: 1280.50)
    }
}
```

**Step 3: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 4: Commit**

```bash
git add LifeAdmin/Views/Components/CategoryBadge.swift LifeAdmin/Views/Components/CostLabel.swift
git commit -m "feat: add CategoryBadge and CostLabel shared components

CategoryBadge shows category name, icon, and color as a pill.
CostLabel formats Decimal as EUR currency."
```

---

### Task 10: Obligation Editor (Create & Edit)

**Files:**
- Create: `LifeAdmin/Views/Obligations/ObligationEditorView.swift`

**Step 1: Build the editor form**

Create `LifeAdmin/Views/Obligations/ObligationEditorView.swift`:

```swift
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
```

**Step 2: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Obligations/ObligationEditorView.swift
git commit -m "feat: add ObligationEditorView for create and edit

Form with all fields: title, category, due date, recurrence,
cost, notes, and reminder toggles. Schedules notifications on save."
```

---

### Task 11: Obligation Row & List View

**Files:**
- Create: `LifeAdmin/Views/Obligations/ObligationRowView.swift`
- Modify: `LifeAdmin/Views/Obligations/ObligationListView.swift`

**Step 1: Create ObligationRowView**

Create `LifeAdmin/Views/Obligations/ObligationRowView.swift`:

```swift
import SwiftUI

struct ObligationRowView: View {
    let obligation: Obligation

    private var daysUntilDue: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: obligation.dueDate)).day ?? 0
    }

    private var isUrgent: Bool { daysUntilDue <= 7 && daysUntilDue >= 0 }
    private var isOverdue: Bool { daysUntilDue < 0 }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(obligation.category.color)
                .frame(width: 6)

            VStack(alignment: .leading, spacing: 4) {
                Text(obligation.title)
                    .font(.headline)

                HStack(spacing: 8) {
                    CategoryBadge(category: obligation.category)

                    if let cost = obligation.cost {
                        CostLabel(amount: cost)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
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
        .padding(.vertical, 4)
    }
}
```

**Step 2: Build the full ObligationListView**

Replace `LifeAdmin/Views/Obligations/ObligationListView.swift`:

```swift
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
```

**Step 3: Create placeholder ObligationDetailView (so it compiles)**

Create `LifeAdmin/Views/Obligations/ObligationDetailView.swift`:

```swift
import SwiftUI

struct ObligationDetailView: View {
    let obligation: Obligation

    var body: some View {
        Text(obligation.title)
            .navigationTitle("Detail")
    }
}
```

**Step 4: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 5: Commit**

```bash
git add LifeAdmin/Views/Obligations/ObligationRowView.swift LifeAdmin/Views/Obligations/ObligationListView.swift LifeAdmin/Views/Obligations/ObligationDetailView.swift
git commit -m "feat: add Obligation list with search, filter, and swipe actions

Searchable list filtered by category. Swipe right to complete
(with haptics), swipe left to delete. Category filter in toolbar."
```

---

### Task 12: Obligation Detail View

**Files:**
- Modify: `LifeAdmin/Views/Obligations/ObligationDetailView.swift`

**Step 1: Build the full detail view**

Replace `LifeAdmin/Views/Obligations/ObligationDetailView.swift`:

```swift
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
            // Status section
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

            // Details section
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

            // Notes section
            if let notes = obligation.notes, !notes.isEmpty {
                Section("Notes") {
                    Text(notes)
                }
            }

            // Attachments section
            if !obligation.attachments.isEmpty {
                Section("Attachments") {
                    ForEach(obligation.attachments) { attachment in
                        Button {
                            previewURL = AttachmentService.fileURL(for: attachment.storedPath)
                        } label: {
                            Label(attachment.fileName, systemImage: attachment.fileType == "pdf" ? "doc.fill" : "photo.fill")
                        }
                    }
                }
            }

            // Completion history
            if !obligation.completionRecords.isEmpty {
                Section("History") {
                    ForEach(obligation.completionRecords.sorted(by: { $0.completedAt > $1.completedAt })) { record in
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

            // Actions
            if !obligation.isCompleted {
                Section {
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        RecurrenceService.completeObligation(obligation)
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
```

**Step 2: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Obligations/ObligationDetailView.swift
git commit -m "feat: add full ObligationDetailView

Shows status, details, notes, attachments with QuickLook preview,
completion history, and mark-complete action with haptics."
```

---

### Task 13: Dashboard — Admin Load Card

**Files:**
- Create: `LifeAdmin/Views/Dashboard/AdminLoadCard.swift`

**Step 1: Build AdminLoadCard**

Create `LifeAdmin/Views/Dashboard/AdminLoadCard.swift`:

```swift
import SwiftUI
import SwiftData

struct AdminLoadCard: View {
    let obligations: [Obligation]

    private var thisWeek: [Obligation] {
        let calendar = Calendar.current
        let endOfWeek = calendar.date(byAdding: .day, value: 7, to: Date())!
        return obligations.filter {
            !$0.isCompleted && $0.dueDate >= Date() && $0.dueDate <= endOfWeek
        }
    }

    private var thisMonth: [Obligation] {
        let calendar = Calendar.current
        let endOfMonth = calendar.date(byAdding: .month, value: 1, to: Date())!
        return obligations.filter {
            !$0.isCompleted && $0.dueDate >= Date() && $0.dueDate <= endOfMonth
        }
    }

    private var thisQuarter: [Obligation] {
        let calendar = Calendar.current
        let endOfQuarter = calendar.date(byAdding: .month, value: 3, to: Date())!
        return obligations.filter {
            !$0.isCompleted && $0.dueDate >= Date() && $0.dueDate <= endOfQuarter
        }
    }

    private func totalCost(_ items: [Obligation]) -> Decimal? {
        let costs = items.compactMap(\.cost)
        return costs.isEmpty ? nil : costs.reduce(0, +)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Admin Load")
                .font(.headline)

            loadRow(label: "This week", items: thisWeek, urgent: true)
            loadRow(label: "This month", items: thisMonth, urgent: false)
            loadRow(label: "This quarter", items: thisQuarter, urgent: false)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func loadRow(label: String, items: [Obligation], urgent: Bool) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Text("\(items.count) items")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(urgent && !items.isEmpty ? .orange : .primary)

            if let total = totalCost(items) {
                Text("·")
                    .foregroundStyle(.secondary)
                CostLabel(amount: total)
            }
        }
    }
}
```

**Step 2: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Dashboard/AdminLoadCard.swift
git commit -m "feat: add AdminLoadCard showing week/month/quarter summary

Displays item counts and cost totals per time period.
Highlights urgent items (this week) in orange."
```

---

### Task 14: Dashboard — Timeline View

**Files:**
- Create: `LifeAdmin/Views/Dashboard/ObligationTimelineCard.swift`
- Create: `LifeAdmin/Views/Dashboard/MonthGroupHeader.swift`
- Create: `LifeAdmin/Views/Dashboard/TimelineView.swift`
- Modify: `LifeAdmin/Views/Dashboard/DashboardView.swift`

**Step 1: Create ObligationTimelineCard (detailed card for 30-day view)**

Create `LifeAdmin/Views/Dashboard/ObligationTimelineCard.swift`:

```swift
import SwiftUI

struct ObligationTimelineCard: View {
    let obligation: Obligation

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(obligation.category.color)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(obligation.title)
                    .font(.headline)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    CategoryBadge(category: obligation.category)
                    if let cost = obligation.cost {
                        CostLabel(amount: cost)
                    }
                }
            }

            Spacer()

            Text(obligation.dueDate, style: .date)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}
```

**Step 2: Create MonthGroupHeader**

Create `LifeAdmin/Views/Dashboard/MonthGroupHeader.swift`:

```swift
import SwiftUI

struct MonthGroupHeader: View {
    let monthLabel: String
    let totalCost: Decimal?

    var body: some View {
        HStack {
            Text(monthLabel)
                .font(.subheadline)
                .fontWeight(.semibold)

            Spacer()

            if let cost = totalCost {
                CostLabel(amount: cost)
            }
        }
    }
}
```

**Step 3: Create TimelineView**

Create `LifeAdmin/Views/Dashboard/TimelineView.swift`:

```swift
import SwiftUI

enum TimelineSegment: String, CaseIterable {
    case thirtyDays = "30 Days"
    case threeMonths = "3 Months"
    case twelveMonths = "12 Months"

    var dateRange: Date {
        let calendar = Calendar.current
        switch self {
        case .thirtyDays:
            return calendar.date(byAdding: .day, value: 30, to: Date())!
        case .threeMonths:
            return calendar.date(byAdding: .month, value: 3, to: Date())!
        case .twelveMonths:
            return calendar.date(byAdding: .year, value: 1, to: Date())!
        }
    }
}

struct TimelineView: View {
    let obligations: [Obligation]
    @State private var segment: TimelineSegment = .thirtyDays

    private var filtered: [Obligation] {
        obligations
            .filter { !$0.isCompleted && $0.dueDate >= Date() && $0.dueDate <= segment.dateRange }
            .sorted { $0.dueDate < $1.dueDate }
    }

    private var groupedByMonth: [(key: String, obligations: [Obligation], totalCost: Decimal?)] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        let grouped = Dictionary(grouping: filtered) { obligation in
            formatter.string(from: obligation.dueDate)
        }

        return grouped
            .map { key, items in
                let costs = items.compactMap(\.cost)
                let total: Decimal? = costs.isEmpty ? nil : costs.reduce(0, +)
                return (key: key, obligations: items.sorted { $0.dueDate < $1.dueDate }, totalCost: total)
            }
            .sorted { $0.obligations.first!.dueDate < $1.obligations.first!.dueDate }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Timeline", selection: $segment) {
                ForEach(TimelineSegment.allCases, id: \.self) { seg in
                    Text(seg.rawValue).tag(seg)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.bottom, 12)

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
                                            // Compact row for 12-month view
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
            }
        }
    }
}
```

**Step 4: Wire up DashboardView**

Replace `LifeAdmin/Views/Dashboard/DashboardView.swift`:

```swift
import SwiftUI
import SwiftData

struct DashboardView: View {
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
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .modelContainer(for: Obligation.self, inMemory: true)
}
```

**Step 5: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 6: Commit**

```bash
git add LifeAdmin/Views/Dashboard/
git commit -m "feat: add Dashboard with admin load card and segmented timeline

Timeline shows 30-day (detailed cards), 3-month (grouped), and
12-month (compact rows with monthly cost totals) views."
```

---

### Task 15: Vault View

**Files:**
- Create: `LifeAdmin/Views/Vault/AttachmentGridItem.swift`
- Modify: `LifeAdmin/Views/Vault/VaultView.swift`

**Step 1: Create AttachmentGridItem**

Create `LifeAdmin/Views/Vault/AttachmentGridItem.swift`:

```swift
import SwiftUI

struct AttachmentGridItem: View {
    let attachment: Attachment
    let obligationTitle: String
    let category: ObligationCategory

    var body: some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 8)
                .fill(category.color.opacity(0.1))
                .frame(height: 80)
                .overlay {
                    Image(systemName: attachment.fileType == "pdf" ? "doc.fill" : "photo.fill")
                        .font(.title)
                        .foregroundStyle(category.color)
                }

            Text(obligationTitle)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(1)

            Text(attachment.fileName)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
```

**Step 2: Build the full VaultView**

Replace `LifeAdmin/Views/Vault/VaultView.swift`:

```swift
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
            for attachment in obligation.attachments {
                result[obligation.category, default: []].append((attachment, obligation.title))
            }
        }

        return result
            .sorted { $0.key.displayName < $1.key.displayName }
            .map { (category: $0.key, items: $0.value) }
    }

    private var hasAnyAttachments: Bool {
        obligations.contains { !$0.attachments.isEmpty }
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
```

**Step 3: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 4: Commit**

```bash
git add LifeAdmin/Views/Vault/
git commit -m "feat: add Vault view with grid layout and Face ID lock

Shows attachments grouped by category in adaptive grid.
QuickLook preview on tap. Face ID unlock when vault lock enabled."
```

---

### Task 16: Attachment Pickers in Editor

**Files:**
- Modify: `LifeAdmin/Views/Obligations/ObligationEditorView.swift`

**Step 1: Add attachment section to editor**

Add the following import and properties to `ObligationEditorView.swift`:

At top, add imports:
```swift
import PhotosUI
```

Add new `@State` properties after existing ones:
```swift
@State private var showingDocumentPicker = false
@State private var showingCamera = false
@State private var selectedPhotoItem: PhotosPickerItem?
```

Add a new `Section` before the "Reminders" section in the Form:
```swift
Section("Attachments") {
    if let obligation, !obligation.attachments.isEmpty {
        ForEach(obligation.attachments) { attachment in
            Label(attachment.fileName, systemImage: attachment.fileType == "pdf" ? "doc.fill" : "photo.fill")
        }
    }

    Menu("Add Attachment") {
        Button {
            showingDocumentPicker = true
        } label: {
            Label("Import File", systemImage: "doc.badge.plus")
        }

        PhotosPicker(
            selection: $selectedPhotoItem,
            matching: .images
        ) {
            Label("Choose Photo", systemImage: "photo.on.rectangle")
        }
    }
}
.fileImporter(
    isPresented: $showingDocumentPicker,
    allowedContentTypes: [.pdf, .image],
    allowsMultipleSelection: false
) { result in
    handleFileImport(result)
}
.onChange(of: selectedPhotoItem) { _, item in
    if let item { handlePhotoSelection(item) }
}
```

Add helper methods to `ObligationEditorView`:
```swift
private func handleFileImport(_ result: Result<[URL], Error>) {
    guard case .success(let urls) = result, let url = urls.first else { return }
    guard let obligation else { return }

    guard url.startAccessingSecurityScopedResource() else { return }
    defer { url.stopAccessingSecurityScopedResource() }

    do {
        let storedPath = try AttachmentService.storeFile(from: url, for: obligation.id)
        let attachment = Attachment(
            fileName: url.lastPathComponent,
            fileType: AttachmentService.fileType(for: url.lastPathComponent),
            storedPath: storedPath
        )
        attachment.obligation = obligation
        obligation.attachments.append(attachment)
        modelContext.insert(attachment)
    } catch {
        // File import failed silently for MVP
    }
}

private func handlePhotoSelection(_ item: PhotosPickerItem) {
    guard let obligation else { return }

    Task {
        guard let data = try? await item.loadTransferable(type: Data.self) else { return }
        let fileName = "photo-\(Date().timeIntervalSince1970).jpg"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try? data.write(to: tempURL)

        await MainActor.run {
            do {
                let storedPath = try AttachmentService.storeFile(from: tempURL, for: obligation.id)
                let attachment = Attachment(
                    fileName: fileName,
                    fileType: "jpg",
                    storedPath: storedPath
                )
                attachment.obligation = obligation
                obligation.attachments.append(attachment)
                modelContext.insert(attachment)
            } catch {
                // Photo import failed silently for MVP
            }
            try? FileManager.default.removeItem(at: tempURL)
        }
    }
    selectedPhotoItem = nil
}
```

**Step 2: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 3: Commit**

```bash
git add LifeAdmin/Views/Obligations/ObligationEditorView.swift
git commit -m "feat: add attachment import (file picker + photo picker) to editor

Supports PDF/image import via document picker and photo selection
from library. Files stored via AttachmentService."
```

---

### Task 17: Settings View

**Files:**
- Create: `LifeAdmin/Views/Settings/SettingsView.swift`
- Modify: `LifeAdmin/ContentView.swift`

**Step 1: Create SettingsView**

Create `LifeAdmin/Views/Settings/SettingsView.swift`:

```swift
import SwiftUI

struct SettingsView: View {
    @Environment(BiometricService.self) private var biometricService

    @AppStorage("defaultReminder30") private var reminder30 = true
    @AppStorage("defaultReminder7") private var reminder7 = true
    @AppStorage("defaultReminder1") private var reminder1 = true

    var body: some View {
        Form {
            if biometricService.isAvailable {
                Section("Security") {
                    @Bindable var service = biometricService
                    Toggle("Lock Vault with Face ID", isOn: $service.isLockEnabled)
                }
            }

            Section("Default Reminders") {
                Toggle("30 days before", isOn: $reminder30)
                Toggle("7 days before", isOn: $reminder7)
                Toggle("1 day before", isOn: $reminder1)
            } footer: {
                Text("These defaults apply to new obligations. Existing obligations keep their settings.")
            }

            Section("About") {
                LabeledContent("Version", value: "1.0.0")
            }
        }
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(BiometricService())
}
```

**Step 2: Add Settings tab to ContentView**

In `LifeAdmin/ContentView.swift`, add a fourth tab after the Vault tab:

```swift
Tab("Settings", systemImage: "gear") {
    NavigationStack {
        SettingsView()
    }
}
```

**Step 3: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 4: Commit**

```bash
git add LifeAdmin/Views/Settings/SettingsView.swift LifeAdmin/ContentView.swift
git commit -m "feat: add Settings view with Face ID toggle and default reminders

Settings tab with biometric vault lock toggle, default reminder
offset preferences, and version info."
```

---

### Task 18: CloudKit Sync Configuration

**Files:**
- Modify: `LifeAdmin/LifeAdminApp.swift`

**Step 1: Configure ModelContainer for CloudKit**

Replace the `modelContainer` setup in `LifeAdmin/LifeAdminApp.swift`:

```swift
import SwiftUI
import SwiftData

@main
struct LifeAdminApp: App {
    @State private var biometricService = BiometricService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(biometricService)
                .onAppear {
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

> **Note for implementor:** CloudKit sync with SwiftData requires:
> 1. An Apple Developer account
> 2. iCloud capability enabled in Xcode (Signing & Capabilities tab)
> 3. CloudKit container selected (iCloud.com.lifeadmin.app)
> 4. All `@Model` properties must have default values or be optional (already done)
>
> SwiftData automatically syncs via CloudKit when the app has the iCloud entitlement. No additional code needed beyond the entitlements file (already created in Task 1).
>
> **To test locally without CloudKit:** The app works fully offline. CloudKit sync activates only when signed into iCloud on the device.

**Step 2: Build to verify**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

**Step 3: Commit**

```bash
git add LifeAdmin/LifeAdminApp.swift
git commit -m "feat: configure ModelContainer for all model types

Registers Obligation, Attachment, and CompletionRecord for
SwiftData persistence. CloudKit sync via entitlements."
```

---

### Task 19: Run Full Test Suite & Final Verification

**Step 1: Run all tests**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild test -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | grep -E "(Test Suite|Test Case|Executed|FAIL|PASS)"`
Expected: All tests pass

**Step 2: Build for release to verify no warnings**

Run: `cd /Users/robertfridzema/workspace/life-admin && xcodebuild -project LifeAdmin.xcodeproj -scheme LifeAdmin -destination 'platform=iOS Simulator,name=iPhone 16' -configuration Release build 2>&1 | tail -10`
Expected: `** BUILD SUCCEEDED **` with no warnings

**Step 3: Review git log**

Run: `cd /Users/robertfridzema/workspace/life-admin && git log --oneline`
Expected: Clean commit history with descriptive messages

**Step 4: Final commit (if any cleanup needed)**

```bash
git status
# Only commit if there are uncommitted changes
```

---

## Summary of Deliverables

| Task | Component | Tests |
|---|---|---|
| 1 | Xcode project + structure | - |
| 2 | Category + RecurrenceRule enums | - |
| 3 | SwiftData models (Obligation, Attachment, CompletionRecord) | ObligationModelTests |
| 4 | RecurrenceService | RecurrenceServiceTests |
| 5 | NotificationService | NotificationServiceTests |
| 6 | AttachmentService | AttachmentServiceTests |
| 7 | BiometricService | - |
| 8 | TabView navigation shell | - |
| 9 | CategoryBadge + CostLabel components | - |
| 10 | ObligationEditorView | - |
| 11 | ObligationRowView + ObligationListView | - |
| 12 | ObligationDetailView | - |
| 13 | AdminLoadCard | - |
| 14 | TimelineView + DashboardView | - |
| 15 | VaultView + AttachmentGridItem | - |
| 16 | Attachment pickers in editor | - |
| 17 | SettingsView | - |
| 18 | CloudKit sync configuration | - |
| 19 | Final test suite + verification | All |
