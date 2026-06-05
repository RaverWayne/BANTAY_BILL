# Requirements Document

## Introduction

The Budget System is a Sprint 3 feature for BantayBill that allows users to set monthly spending limits for their electric and water utilities. The system monitors real-time consumption spending against those limits, triggers threshold-based alerts at 75%, 90%, and 100% of the budget, and surfaces budget status prominently on the dashboard. Alerts are delivered both as in-app banners and push notifications. A dedicated Budget Setup screen replaces the current Alerts placeholder tab. Budget configurations and alert history are persisted per user in Firestore.

## Glossary

- **Budget_System**: The feature described in this document — budget setup, monitoring, alerting, and history.
- **Budget**: A user-defined monthly spending limit (in Philippine Peso ₱) for a single utility type (electric or water).
- **Budget_Service**: The Flutter service class responsible for reading and writing budget data to Firestore.
- **Budget_Provider**: The Flutter ChangeNotifier that exposes budget state to the UI.
- **Budget_Setup_Screen**: The screen where users create or edit their monthly electric and water budgets.
- **Budget_Status_Card**: A UI widget on the Dashboard that displays current spending vs. budget for a utility.
- **Alert**: A notification triggered when spending crosses a defined threshold percentage of the budget.
- **Alert_Banner**: An in-app persistent banner displayed when an alert threshold is active.
- **Threshold**: A percentage of the budget at which an Alert is triggered — defined at 75%, 90%, and 100%.
- **Spending**: The sum of all `estimatedBill` values from `meter_readings` for the current calendar month and utility type.
- **Budget_History_Log**: A Firestore record capturing a snapshot of budget, spending, and alert events for a given month.
- **Notification_Service**: The Flutter service responsible for scheduling and dispatching local push notifications via the `flutter_local_notifications` package.
- **Dashboard_Screen**: The existing home screen of BantayBill where monthly bill totals are displayed.
- **Alerts_Tab**: The existing bottom navigation tab (index 3) currently showing a placeholder snackbar, to be replaced by the Budget Setup Screen.
- **Budget_History_Screen**: The UI screen that displays a chronological list of past budget threshold-crossing events for the authenticated user.

---

## Requirements

### Requirement 1: Budget Configuration

**User Story:** As a user, I want to set a monthly budget for my electric and water utilities separately, so that I can define my own spending limits and track them independently.

#### Acceptance Criteria

1. THE Budget_Setup_Screen SHALL provide separate numeric input fields for the monthly electric budget amount and the monthly water budget amount, each accepting values in Philippine Peso (₱).
2. THE Budget_Setup_Screen SHALL provide a month selector allowing the user to choose the current month or any future month (formatted as YYYY-MM) for which the budget applies.
3. WHEN a user submits a budget amount less than ₱1.00 for any utility type, THE Budget_Setup_Screen SHALL display a validation error message and prevent saving.
4. WHEN a user submits a valid budget configuration, THE Budget_Service SHALL persist the budget to Firestore at the path `users/{uid}/budgets/{YYYY-MM}` where `{YYYY-MM}` corresponds to the month selected by the user.
5. THE Budget_Service SHALL store the following fields per budget document: `electricBudget` (double), `waterBudget` (double), `month` (string, YYYY-MM format), `createdAt` (Timestamp), `updatedAt` (Timestamp).
6. WHEN a budget document already exists for the selected month, THE Budget_Service SHALL update the existing document rather than create a duplicate.
7. WHERE a user has not yet set a budget for the selected month, THE Budget_Setup_Screen SHALL display empty input fields with placeholder hint text indicating the expected format.
8. WHERE a user has an existing budget for the selected month, THE Budget_Setup_Screen SHALL pre-populate the input fields with the saved values.
9. WHEN a budget is saved successfully, THE Budget_Setup_Screen SHALL display a success confirmation to the user.

---

### Requirement 2: Real-Time Budget Monitoring

**User Story:** As a user, I want to see how much of my monthly budget I have spent in real time, so that I can adjust my usage before exceeding my limit.

#### Acceptance Criteria

1. THE Budget_Provider SHALL compute current monthly spending for each utility type by summing the `estimatedBill` field of all `meter_readings` documents for the authenticated user where `meterType` matches and `createdAt` falls within the current calendar month.
2. THE Budget_Provider SHALL expose a spending percentage for each utility type, calculated as `(spending / budget) * 100`, rounded to one decimal place.
3. WHILE a budget is set for the current month, THE Dashboard_Screen SHALL display a Budget_Status_Card for each utility type showing: the budget amount, the current spending amount, the remaining amount, and a visual progress bar reflecting the spending percentage.
4. WHEN spending data or budget data changes, THE Budget_Provider SHALL update the displayed values within 2 seconds without requiring a manual page refresh.
5. IF the Budget_Provider fails to load budget or spending data from Firestore, THEN THE Budget_Provider SHALL expose an error state and THE Dashboard_Screen SHALL display a non-blocking error indicator rather than crashing.
6. WHERE no budget has been set for the current month, THE Dashboard_Screen SHALL display a prompt card inviting the user to set up a budget, with a button navigating to the Budget_Setup_Screen.

---

### Requirement 3: Threshold Alerts

**User Story:** As a user, I want to receive alerts when my spending reaches 75%, 90%, and 100% of my budget, so that I have enough warning to manage my consumption.

#### Acceptance Criteria

1. THE Budget_System SHALL define three alert thresholds: 75%, 90%, and 100% of the budget for each utility type.
2. WHEN the spending percentage for a utility type crosses the 75% threshold for the first time in the current month, THE Budget_System SHALL trigger a 75% Alert for that utility type.
3. WHEN the spending percentage for a utility type crosses the 90% threshold for the first time in the current month, THE Budget_System SHALL trigger a 90% Alert for that utility type.
4. WHEN the spending percentage for a utility type reaches or exceeds 100% for the first time in the current month, THE Budget_System SHALL trigger a 100% Alert for that utility type.
5. THE Budget_System SHALL NOT trigger duplicate alerts for the same threshold and utility type within the same calendar month.
6. WHEN an Alert is triggered, THE Budget_Service SHALL write a Budget_History_Log entry to Firestore at `users/{uid}/budget_history/{docId}` containing: `month` (YYYY-MM), `meterType`, `thresholdPercent` (int: 75, 90, or 100), `budgetAmount` (double), `spendingAtTrigger` (double), `triggeredAt` (Timestamp).

---

### Requirement 4: In-App Alert Banners

**User Story:** As a user, I want to see a visible in-app banner when I am approaching or have exceeded my budget, so that I am immediately aware of my spending status while using the app.

#### Acceptance Criteria

1. WHILE the spending percentage for a utility type is between 75% (inclusive) and 90% (exclusive), THE Dashboard_Screen SHALL display an Alert_Banner with a warning-level visual style (amber/yellow) indicating the user has reached 75% of their budget.
2. WHILE the spending percentage for a utility type is between 90% (inclusive) and 100% (exclusive), THE Dashboard_Screen SHALL display an Alert_Banner with a high-warning visual style (orange) indicating the user has reached 90% of their budget.
3. WHILE the spending percentage for a utility type is 100% or greater, THE Dashboard_Screen SHALL display an Alert_Banner with a critical visual style (red) indicating the user has exceeded their budget.
4. THE Alert_Banner SHALL display the utility type (Electric or Water), the threshold percentage reached, and the current spending amount.
5. WHEN multiple thresholds are active simultaneously for different utility types, THE Dashboard_Screen SHALL display a separate Alert_Banner for each active threshold.
6. WHEN the spending percentage drops below a threshold (e.g., after a meter reset), THE Dashboard_Screen SHALL remove the corresponding Alert_Banner.

---

### Requirement 5: Push Notifications

**User Story:** As a user, I want to receive push notifications when my spending crosses a budget threshold, so that I am alerted even when the app is not open.

#### Acceptance Criteria

1. WHEN an Alert is triggered, THE Notification_Service SHALL dispatch a local push notification to the user's device via the `flutter_local_notifications` package, containing: the utility type, the threshold percentage reached, and the current spending amount.
2. THE Notification_Service SHALL request notification permissions from the user on first launch of the Budget_Setup_Screen if permissions have not already been granted.
3. IF the user denies notification permissions, THEN THE Budget_System SHALL continue to function with in-app banners only, and THE Budget_Setup_Screen SHALL display a message informing the user that push notifications are disabled.
4. THE Notification_Service SHALL NOT send duplicate local notifications for the same threshold, utility type, and calendar month.
5. WHERE the device operating system is Android, THE Notification_Service SHALL use a dedicated notification channel named "BantayBill Budget Alerts" with high importance.

---

### Requirement 6: Budget Setup Screen (Alerts Tab)

**User Story:** As a user, I want a dedicated screen accessible from the bottom navigation bar to manage my budgets, so that I can easily set and update my spending limits.

#### Acceptance Criteria

1. THE Budget_Setup_Screen SHALL be accessible by tapping the Alerts tab (index 3) in the bottom navigation bar of the Dashboard_Screen, replacing the current placeholder snackbar behavior.
2. THE Budget_Setup_Screen SHALL display a month selector showing the current month as the default, and allowing the user to select any future month for budget planning.
3. THE Budget_Setup_Screen SHALL display the current spending for each utility type alongside the budget input fields, so the user can see their progress while editing.
4. THE Budget_Setup_Screen SHALL provide a "Save Budget" action button that is enabled only when at least one budget field contains a valid value greater than ₱0.00.
5. WHEN the user navigates away from the Budget_Setup_Screen without saving, THE Budget_Setup_Screen SHALL discard any unsaved changes.
6. THE Budget_Setup_Screen SHALL display the three alert thresholds (75%, 90%, 100%) as informational text so the user understands when alerts will be triggered.

---

### Requirement 7: Budget History Logging

**User Story:** As a user, I want the app to keep a record of when budget thresholds were crossed each month, so that I can review my spending patterns over time.

#### Acceptance Criteria

1. THE Budget_Service SHALL write a Budget_History_Log entry to Firestore each time an Alert threshold is triggered, as specified in Requirement 3, Acceptance Criterion 6.
2. THE Budget_History_Log entries SHALL be queryable by `uid`, `month`, and `meterType` to support future history display features.
3. THE Budget_Service SHALL NOT overwrite existing Budget_History_Log entries; each threshold trigger SHALL produce a new document.
4. IF writing a Budget_History_Log entry fails, THEN THE Budget_System SHALL log the error internally and continue normal operation without surfacing the failure to the user.

---

### Requirement 8: Budget Data Model Integrity

**User Story:** As a developer, I want the budget data model to be consistent and well-structured in Firestore, so that the system is maintainable and extensible.

#### Acceptance Criteria

1. THE Budget_Service SHALL use the Firestore path `users/{uid}/budgets/{YYYY-MM}` for budget documents, where `{YYYY-MM}` is the ISO 8601 year-month string for the budget period, supporting the current month and any future month.
2. THE Budget_Service SHALL use the Firestore path `users/{uid}/budget_history/{docId}` for Budget_History_Log documents, where `{docId}` is a Firestore auto-generated ID.
3. THE Budget_Service SHALL validate that `electricBudget` and `waterBudget` are non-negative doubles before writing to Firestore.
4. WHEN reading a budget document that is missing optional fields, THE Budget_Service SHALL apply safe defaults (0.0 for budget amounts) rather than throwing an exception.
5. THE Budget_Service SHALL include `updatedAt` as a server-side Firestore timestamp on every write operation to the budget document.

---

### Requirement 9: Budget History Screen

**User Story:** As a user, I want to view a history of all the times my spending crossed a budget threshold, so that I can understand my past spending patterns and see when I was close to or over my limits.

#### Acceptance Criteria

1. THE Budget_System SHALL provide a Budget_History_Screen that displays all Budget_History_Log entries for the authenticated user, ordered by `triggeredAt` descending (most recent first).
2. THE Budget_History_Screen SHALL be accessible from the Budget_Setup_Screen via a clearly labelled "View History" button or link.
3. WHEN the Budget_History_Screen loads, THE Budget_Service SHALL query Firestore at `users/{uid}/budget_history` and return all documents for the authenticated user.
4. THE Budget_History_Screen SHALL display each Budget_History_Log entry as a list item showing: the month (formatted as a human-readable string, e.g., "June 2025"), the utility type (Electric or Water), the threshold percentage reached (75%, 90%, or 100%), the spending amount at the time of the trigger (in ₱), and the date and time the threshold was crossed.
5. THE Budget_History_Screen SHALL use a colour-coded visual indicator per list item to distinguish threshold severity: amber for 75%, orange for 90%, and red for 100%, consistent with the Alert_Banner styles in Requirement 4.
6. WHERE the authenticated user has no Budget_History_Log entries, THE Budget_History_Screen SHALL display an empty-state message informing the user that no threshold events have been recorded yet.
7. IF the Budget_History_Screen fails to load data from Firestore, THEN THE Budget_History_Screen SHALL display a user-friendly error message with a retry option, rather than showing a blank screen or crashing.
8. THE Budget_History_Screen SHALL support vertical scrolling to accommodate an arbitrary number of history entries without truncation.
