# Life Admin — Design Document

**Date:** 2026-02-17
**Status:** Approved
**Working name:** Life Admin
**Tagline:** "Your personal operations dashboard."

## Problem

People forget or procrastinate on renewals, subscriptions, warranties, documents, and recurring obligations. The stress isn't the task itself — it's the mental load of remembering. Existing tools (to-do lists, reminder apps) don't provide a structured overview of future obligations.

## Audience

Personal use first, with the option to publish on the App Store later.

## Technical Stack

- **Platform:** iOS native (iOS 17+)
- **UI:** SwiftUI
- **Persistence:** SwiftData with CloudKit sync
- **Notifications:** UNUserNotificationCenter (local)
- **Attachment preview:** QuickLook framework
- **Biometrics:** LocalAuthentication (Face ID / Touch ID)

---

## Data Model

### Obligation

| Field | Type | Notes |
|---|---|---|
| `id` | UUID | Auto-generated |
| `title` | String | Required |
| `category` | Category (enum) | One of 8 predefined categories |
| `dueDate` | Date | Next occurrence |
| `recurrenceRule` | RecurrenceRule? | Monthly / Quarterly / Yearly / Custom(days) |
| `cost` | Decimal? | In euros, optional |
| `notes` | String? | Free text |
| `attachments` | [Attachment] | Zero or more file references |
| `reminderOffsets` | [Int] | Days before due date. Default: [30, 7, 1] |
| `isCompleted` | Bool | Current occurrence status |
| `completionRecords` | [CompletionRecord] | History of past completions |
| `createdAt` | Date | Auto-set |

### Attachment

| Field | Type | Notes |
|---|---|---|
| `id` | UUID | Auto-generated |
| `fileName` | String | Original filename |
| `fileType` | String | "pdf", "jpg", etc. |
| `storedPath` | String | Relative path in app documents |

### CompletionRecord

| Field | Type | Notes |
|---|---|---|
| `id` | UUID | Auto-generated |
| `obligation` | Obligation | Relationship to parent |
| `completedAt` | Date | When marked done |
| `dueDate` | Date | Due date at time of completion |
| `note` | String? | Optional note |

### Category (enum)

Insurance (Blue), Car (Slate), Home (Warm Brown), Travel (Teal), Health (Green), Financial (Gold/Amber), Legal (Purple), Subscription (Coral/Orange)

### RecurrenceRule (enum)

`.monthly`, `.quarterly`, `.yearly`, `.custom(days: Int)`

---

## App Structure & Navigation

Three-tab layout using SwiftUI `TabView` with `NavigationStack` per tab.

### Tab 1: Dashboard

**Admin Load Summary** (top card):
```
This week:  2 items
This month: 6 items  ·  €340
This quarter: 15 items  ·  €1,280
```
Cost totals only shown when obligations have costs. Items due within 7 days get a warm accent color.

**Segmented Timeline** (below summary):
Segmented picker: **30 Days** | **3 Months** | **12 Months**

- **30 Days:** One card per obligation — title, category badge, due date, cost
- **3 Months:** Grouped by month with header ("March — €780 total"), obligations listed under each
- **12 Months:** Compact rows — title + date, monthly cost totals in headers

Visual density increases as you zoom out (detailed cards → compact rows).

### Tab 2: Obligations

Full list of all obligations. Searchable and filterable by category. Tap to view/edit. (+) button to create new.

### Tab 3: Vault

Grid of all attachments across obligations, grouped by category. Thumbnail preview (PDF first page or photo), obligation title, file name. Tap for full-screen QuickLook preview. Optional Face ID lock.

### Screens

- Dashboard (tab 1)
- Obligation List (tab 2)
- Obligation Detail: view all fields, attachments, completion history
- Obligation Editor: create/edit form (presented as `.sheet`)
- Vault (tab 3)
- Attachment Preview: full-screen QuickLook

---

## Notifications

Local notifications via UNUserNotificationCenter.

**Default offsets:** 30, 7, 1 days before due date. Customizable per obligation.

**Lifecycle:**
- Created/updated obligation → schedule notifications for each offset
- Completed/deleted obligation → cancel pending notifications
- Notification tap → opens obligation detail

---

## Recurring Logic

When a user marks an obligation as completed:
1. Create a `CompletionRecord` with current `dueDate` and timestamp
2. Advance `dueDate` per the recurrence rule
3. Reset `isCompleted` to `false`
4. Schedule new notifications for the new due date

The obligation detail screen shows a "History" section with past completions.

---

## Attachments

**Storage:** Files in app `Documents/attachments/{obligationID}/`. SwiftData stores metadata. CloudKit syncs files via CKAsset.

**Adding attachments from obligation editor:**
- Import file (document picker for PDFs)
- Take photo (camera capture)
- Choose from Photos (photo library picker)

**Not in MVP:** OCR, full-text search in attachments, document tagging beyond category.

---

## Visual Design

### Principles
Calm, minimal, structured, zero clutter. No gamification, no streaks, no unnecessary charts.

### Colors
Muted category colors (listed above). Semantic system colors for backgrounds and text.

### Typography
SF Pro (system). Clear hierarchy: `.title` for summary numbers, `.headline` for card titles, `.subheadline` + `.secondary` for dates/costs.

### Dark Mode
Full support from day one using semantic colors.

### Interactions
- Swipe right to complete
- Swipe left to delete (with confirmation)
- Pull to refresh on dashboard
- Haptic feedback on completion

### Settings (minimal)
- Face ID lock toggle for Vault
- Default reminder offsets
- Nothing else for MVP

---

## Explicitly Out of Scope (MVP)

- Custom categories
- Shared obligations / multi-user
- Widgets
- Apple Watch app
- Siri integration
- Export/import
- Analytics or charts
- Onboarding flow
