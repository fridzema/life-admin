# Phase 2: Polish & UX — Design Document

**Date:** 2026-02-17
**Status:** Approved
**Builds on:** Phase 1 MVP (complete)

## Goal

Make the MVP feel complete and polished. No new features — just onboarding, deep-linking, and visual refinements.

---

## 1. Onboarding (Full Walkthrough)

Three swipeable intro pages, a notification permission prompt, and guided first obligation creation.

### Pages

1. **"Your Personal Operations Dashboard"**
   - SF Symbol: `shield.checkered`
   - Copy: "Track renewals, subscriptions, and obligations in one calm place."

2. **"Never Miss a Deadline"**
   - SF Symbol: `calendar.badge.clock`
   - Copy: "Get reminded 30 days, 7 days, and 1 day before anything is due."

3. **"Your Document Vault"**
   - SF Symbol: `lock.doc.fill`
   - Copy: "Keep policies, receipts, and documents safe — protected with Face ID."

### After Pages

- Custom notification permission screen explaining the value, then system prompt.
- "Add Your First Obligation" button that opens `ObligationEditorView`.
- Dismissing or saving lands on the Dashboard.

### Persistence

`@AppStorage("hasCompletedOnboarding")` — show once on first launch. Onboarding presented as a `.fullScreenCover` from `ContentView`.

---

## 2. Notification Deep-Linking

Tapping a notification opens the specific obligation's detail view.

### Approach

- Conform `LifeAdminApp` to `UNUserNotificationCenterDelegate`.
- Store obligation UUID in notification `userInfo` when scheduling.
- On `userNotificationCenter(_:didReceive:)`, extract the UUID and set a published `selectedObligationID` property.
- `ContentView` switches to the Dashboard tab and pushes `ObligationDetailView` via `navigationDestination`.

---

## 3. Visual Polish

### a) Dashboard Empty State

Replace the empty AdminLoadCard + "Nothing Upcoming" with a single welcoming view: app icon, tagline, and "Add Your First Obligation" button.

### b) Completion Animation

- Change haptic from `.medium` impact to `.success` notification feedback.
- Add brief checkmark scale-up animation on swipe-to-complete.

### c) Delete Confirmation

Add `.confirmationDialog` before deleting an obligation on swipe. "Delete [title]? This cannot be undone."

### d) Pull-to-Refresh on Dashboard

Add `.refreshable` modifier to the timeline ScrollView/List. Triggers a re-query of obligations.

### e) Smooth Transitions

- `withAnimation` on segment picker changes in `TimelineView`.
- `.animation(.default, value: filtered)` on list content for smoother filtering.

### f) Overdue Badge on Tab

Show a badge count on the Dashboard tab icon for the number of overdue (past due, not completed) obligations.

### g) Completed Obligation Styling

In `ObligationRowView` and `ObligationListView`, completed obligations get:
- Strikethrough on the title
- Reduced opacity (0.5)
- "Completed" label instead of days-until-due

---

## Out of Scope

- New features (widgets, export, analytics, custom categories)
- Error handling improvements (separate phase)
- Any data model changes
