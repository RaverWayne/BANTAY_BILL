# Implementation Plan: BantayBill Budget System

## Overview

Implement the Budget System feature in dependency order: data models → Firestore service → notification service → state provider → reusable widgets → screens → dashboard integration. Each task builds directly on the previous ones, ending with full wiring into the existing app shell. Property-based tests are placed immediately after the code they validate to catch regressions early.

## Tasks

- [x] 1. Add `flutter_local_notifications` dependency
  - In `pubspec.yaml`, add `flutter_local_notifications: ^18.0.0` under `dependencies`
  - Run `flutter pub get` to resolve the package
  - _Requirements: 5.1, 5.5_

- [x] 2. Implement `BudgetModel` data class
  - Create `lib/Models/budget_model.dart`
  - Define immutable fields: `id` (String), `uid` (String), `electricBudget` (double), `waterBudget` (double), `month` (String, YYYY-MM), `createdAt` (DateTime), `updatedAt` (DateTime)
  - Implement `toMap()` — include `FieldValue.serverTimestamp()` for `updatedAt`
  - Implement `BudgetModel.fromMap({required String id, required Map<String, dynamic> data})` with safe defaults: `electricBudget` and `waterBudget` default to `0.0` when key is absent or null
  - Match the `fromMap` / `toMap` pattern used in `MeterReadingModel`
  - _Requirements: 1.5, 8.1, 8.3, 8.4, 8.5_

  - [ ]* 2.1 Write property tests for `BudgetModel` serialization and safe defaults
    - Create `test/budget_model_test.dart`
    - **Property 2: BudgetModel serialization preserves all required fields**
      - Generate random `(uid, electricBudget ≥ 0.0, waterBudget ≥ 0.0, month YYYY-MM)` combinations (≥ 100 iterations)
      - Assert `toMap()` contains keys: `electricBudget`, `waterBudget`, `month`, `createdAt`, `updatedAt`
      - Assert `electricBudget` and `waterBudget` values are numeric
      - `// Feature: budget-system, Property 2: BudgetModel serialization preserves all required fields`
      - **Validates: Requirements 1.5**
    - **Property 8: BudgetModel.fromMap applies safe defaults for missing fields**
      - Generate random maps with `electricBudget` and/or `waterBudget` keys absent or null (≥ 100 iterations)
      - Assert `fromMap` returns a model with `0.0` for missing fields without throwing
      - `// Feature: budget-system, Property 8: BudgetModel.fromMap applies safe defaults for missing fields`
      - **Validates: Requirements 8.4**

- [x] 3. Implement `BudgetHistoryLogModel` data class
  - Create `lib/Models/budget_history_log_model.dart`
  - Define immutable fields: `id` (String), `uid` (String), `meterType` (String), `thresholdPercent` (int), `budgetAmount` (double), `spendingAtTrigger` (double), `month` (String, YYYY-MM), `triggeredAt` (DateTime)
  - Implement `toMap()` using `Timestamp.fromDate(triggeredAt)` for `triggeredAt`
  - Implement `BudgetHistoryLogModel.fromMap({required String id, required Map<String, dynamic> data})` with safe defaults
  - _Requirements: 3.6, 7.1, 7.2, 7.3_

  - [ ]* 3.1 Write property tests for `BudgetHistoryLogModel` serialization
    - Create `test/budget_history_log_model_test.dart`
    - **Property 9: BudgetHistoryLogModel serialization preserves queryable fields**
      - Generate random valid `BudgetHistoryLogModel` instances (≥ 100 iterations)
      - Assert `toMap()` contains non-null string values for `uid`, `month`, and `meterType`
      - `// Feature: budget-system, Property 9: BudgetHistoryLogModel serialization preserves queryable fields`
      - **Validates: Requirements 7.2**

- [x] 4. Implement `BudgetService`
  - Create `lib/services/budget_service.dart`
  - Implement `saveBudget({required String uid, required double electricBudget, required double waterBudget, required String month})`:
    - Validate `electricBudget >= 0` and `waterBudget >= 0`; throw `ArgumentError` if either is negative
    - Write to `users/{uid}/budgets/{month}` using `set` with `merge: true`
    - Include `updatedAt: FieldValue.serverTimestamp()` on every write
  - Implement `getBudget({required String uid, required String month})` → `Future<BudgetModel?>`:
    - Read from `users/{uid}/budgets/{month}`; return `null` if document does not exist
  - Implement `logThresholdEvent({required String uid, required String meterType, required int thresholdPercent, required double budgetAmount, required double spendingAtTrigger, required String month})`:
    - Write a new document to `users/{uid}/budget_history/` using `add()` (auto-generated ID, never upsert)
    - Catch and log errors via `LoggingService.error`; do not rethrow
  - Implement `getAlertHistory({required String uid})` → `Future<List<BudgetHistoryLogModel>>`:
    - Query `users/{uid}/budget_history` ordered by `triggeredAt` descending
  - Implement `getTriggeredThresholdsForMonth({required String uid, required String month})` → `Future<Map<String, List<int>>>`:
    - Query `users/{uid}/budget_history` filtered by `uid` and `month`
    - Return map of `meterType → [thresholdPercent, ...]`
  - _Requirements: 1.4, 1.5, 1.6, 3.6, 7.1, 7.2, 7.3, 7.4, 8.1, 8.2, 8.3, 8.5_

  - [ ]* 4.1 Write property tests for Firestore path construction
    - Create `test/budget_provider_test.dart` (or a dedicated `test/budget_service_test.dart`)
    - **Property 7: Firestore path construction is correct for all valid inputs**
      - Generate random `uid` strings and `YYYY-MM` month strings (≥ 100 iterations)
      - Assert the budget document reference path equals `users/{uid}/budgets/{YYYY-MM}`
      - Assert the history collection reference path equals `users/{uid}/budget_history`
      - `// Feature: budget-system, Property 7: Firestore path construction is correct for all valid inputs`
      - **Validates: Requirements 8.1, 8.2**

- [x] 5. Implement `NotificationService`
  - Create `lib/services/notification_service.dart`
  - Declare Android channel constants: `_channelId = 'bantaybill_budget_alerts'`, `_channelName = 'BantayBill Budget Alerts'` with high importance
  - Declare in-memory deduplication map: `final Map<String, bool> _shownNotifications = {}`
  - Implement `initialize()`: initialise `FlutterLocalNotificationsPlugin`; create Android notification channel
  - Implement `requestPermissions()`: request notification permissions from the OS
  - Implement `hasPermission()` → `Future<bool>`: check current permission status
  - Implement `showBudgetAlert({required String meterType, required int thresholdPercent, required double spending, required String month})`:
    - Build deduplication key `'{month}_{meterType}_{thresholdPercent}'`
    - Skip dispatch if key already in `_shownNotifications`
    - Otherwise dispatch local notification and mark key as shown
  - Implement `seedShownNotifications(Map<String, List<int>> triggeredThresholds, String month)`:
    - Populate `_shownNotifications` from already-triggered thresholds loaded from Firestore
  - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

- [x] 6. Implement `BudgetProvider`
  - Create `lib/Providers/budget_provider.dart`
  - Declare state fields: `BudgetModel? _currentBudget`, `double _electricSpending`, `double _waterSpending`, `bool _isLoading`, `String _errorMessage`
  - Expose computed getters: `electricSpendingPercent` = `(electricSpending / electricBudget) * 100` rounded to 1 decimal; `waterSpendingPercent` similarly; guard against division by zero
  - Implement `loadBudgetData(String uid)`:
    1. Set `_isLoading = true`, call `notifyListeners()`
    2. Fetch `BudgetService.getBudget(uid, currentMonth)`
    3. Fetch `MeterService.getMonthlyEstimatedBill` for both utility types
    4. Fetch `BudgetService.getTriggeredThresholdsForMonth(uid, currentMonth)`
    5. Call `NotificationService.seedShownNotifications(triggeredMap, currentMonth)`
    6. Run threshold detection loop for `['electric', 'water']`:
       - For each threshold in `[75, 90, 100]`: if `percent >= threshold` and threshold not in `alreadyTriggered`, call `logThresholdEvent` and `showBudgetAlert`
    7. Set `_isLoading = false`, call `notifyListeners()`
    8. On any error: set `_errorMessage`, set `_isLoading = false`, call `notifyListeners()`
  - Implement `saveBudget({required String uid, required double electricBudget, required double waterBudget, required String month})`:
    - Call `BudgetService.saveBudget(...)`, then call `loadBudgetData(uid)`
  - Implement `refreshSpending(String uid)`: alias for `loadBudgetData(uid)`
  - _Requirements: 2.1, 2.2, 2.4, 2.5, 3.1–3.5, 5.4_

  - [ ]* 6.1 Write property tests for threshold detection logic
    - Create `test/threshold_logic_test.dart`
    - **Property 3: Threshold detection is correct for all thresholds**
      - Generate random `(spending ≥ 0, budget > 0)` pairs (≥ 100 iterations)
      - Extract the threshold detection logic into a pure function `computeTriggeredThresholds(double spending, double budget) → List<int>`
      - Assert the returned set equals exactly the subset of `{75, 90, 100}` where `(spending / budget) * 100 >= threshold`
      - `// Feature: budget-system, Property 3: Threshold detection is correct for all thresholds`
      - **Validates: Requirements 3.2, 3.3, 3.4**
    - **Property 4: Threshold deduplication — no duplicate alerts within a month**
      - Generate random already-triggered threshold sets and spending values (≥ 100 iterations)
      - Assert that calling the detection logic with the same spending values and a pre-populated `alreadyTriggered` set produces zero new threshold events for already-triggered thresholds
      - `// Feature: budget-system, Property 4: Threshold deduplication — no duplicate alerts within a month`
      - **Validates: Requirements 3.5, 5.4**

  - [ ]* 6.2 Write property tests for spending percentage formula
    - Add to `test/budget_provider_test.dart`
    - **Property 12: Spending percentage formula is correct**
      - Generate random `(spending ≥ 0, budget > 0)` pairs (≥ 100 iterations)
      - Assert `spendingPercent == double.parse(((spending / budget) * 100).toStringAsFixed(1))`
      - `// Feature: budget-system, Property 12: Spending percentage formula is correct`
      - **Validates: Requirements 2.2**
    - **Property 13: Monthly spending computation sums only matching entries**
      - Generate random lists of `MeterReadingModel` with mixed `meterType` and `createdAt` spanning multiple months (≥ 100 iterations)
      - Assert the computed spending for a given `(meterType, month)` equals the sum of `estimatedBill` for only matching entries
      - `// Feature: budget-system, Property 13: Monthly spending computation sums only matching entries`
      - **Validates: Requirements 2.1**

- [ ] 7. Checkpoint — core logic complete
  - Ensure all tests in `test/budget_model_test.dart`, `test/budget_history_log_model_test.dart`, `test/threshold_logic_test.dart`, and `test/budget_provider_test.dart` pass
  - Ensure all new Dart files have no analysis errors (`flutter analyze`)
  - Ask the user if any questions arise before proceeding to UI

- [x] 8. Implement `BudgetStatusCard` widget
  - Create `lib/widgets/budget_status_card.dart`
  - Accept constructor parameters: `meterType` (String), `budget` (double), `spending` (double), `spendingPercent` (double)
  - Display: utility icon and label, budget amount (₱), linear progress bar, spending amount, remaining amount (`budget - spending`), percentage label
  - Progress bar color logic:
    - `< 75%` → `Colors.green`
    - `>= 75% && < 90%` → `Colors.amber`
    - `>= 90% && < 100%` → `Colors.orange`
    - `>= 100%` → `Colors.red`
  - Format all currency values as `₱X.XX` (two decimal places)
  - When `spending > budget`, remaining amount is displayed as a negative deficit
  - Match the card decoration style (`borderRadius: 24`, white background, subtle shadow) used in `dashboard_screen.dart`
  - _Requirements: 2.3_

  - [ ]* 8.1 Write property tests for `BudgetStatusCard`
    - Create `test/budget_status_card_test.dart`
    - **Property 11: BudgetStatusCard renders correct remaining amount**
      - Generate random `(budget > 0, spending ≥ 0)` pairs including cases where `spending > budget` (≥ 100 iterations)
      - Render the widget with `WidgetTester` and assert the displayed remaining amount text equals `budget - spending` formatted as ₱ with two decimal places
      - `// Feature: budget-system, Property 11: BudgetStatusCard renders correct remaining amount`
      - **Validates: Requirements 2.3**

- [x] 9. Implement `AlertBanner` widget
  - Create `lib/widgets/alert_banner.dart`
  - Accept constructor parameters: `meterType` (String), `thresholdPercent` (int), `spending` (double)
  - Color and icon mapping:
    - `75` → background `Colors.amber.shade50`, icon `Icons.warning_amber_rounded`
    - `90` → background `Colors.orange.shade50`, icon `Icons.warning_rounded`
    - `100` → background `Colors.red.shade50`, icon `Icons.error_rounded`
  - Display text identifying the utility type (Electric or Water), the threshold percentage, and the spending amount formatted as ₱
  - _Requirements: 4.1, 4.2, 4.3, 4.4_

  - [ ]* 9.1 Write property tests for `AlertBanner`
    - Create `test/alert_banner_test.dart`
    - **Property 5: AlertBanner color mapping is deterministic and exhaustive**
      - Generate random `spendingPercent` values in `[75, 200]` (≥ 100 iterations), mapping to `thresholdPercent` values of 75, 90, or 100
      - Render the widget and assert the background color matches the expected color for each threshold
      - `// Feature: budget-system, Property 5: AlertBanner color mapping is deterministic and exhaustive`
      - **Validates: Requirements 4.1, 4.2, 4.3**
    - **Property 6: AlertBanner displays all required information**
      - Generate random `(meterType ∈ {'electric','water'}, thresholdPercent ∈ {75,90,100}, spending ≥ 0)` combinations (≥ 100 iterations)
      - Render the widget and assert the rendered text contains the utility type label, the threshold percentage, and the ₱-formatted spending amount
      - `// Feature: budget-system, Property 6: AlertBanner displays all required information`
      - **Validates: Requirements 4.4**

- [x] 10. Implement `BudgetSetupScreen`
  - Create `lib/Screens/budget/budget_setup_screen.dart`
  - AppBar title "Budget", with a "View History" action button navigating to `BudgetHistoryScreen`
  - On `initState`, call `BudgetProvider.loadBudgetData(uid)` if not already loaded; request notification permissions via `NotificationService.requestPermissions()`
  - Show a conditional notification-permission-denied banner when `NotificationService.hasPermission()` returns false
  - Month selector: horizontal scrollable row of chips for current month + 5 future months (YYYY-MM format); default to current month
  - When a month chip is selected, call `BudgetService.getBudget(uid, selectedMonth)` to pre-populate fields; hide spending display for future months
  - Electric budget card (orange accent) with `TextFormField` accepting numeric input, prefixed with `₱`; show current spending only when selected month == current month
  - Water budget card (blue accent) with same structure
  - Alert thresholds info card: display 75% / 90% / 100% threshold descriptions
  - "Save Budget" `ElevatedButton` (full-width, blue): enabled only when at least one field contains a valid double `> 0.0`
  - On save: call `BudgetProvider.saveBudget(...)`, show success `SnackBar`, discard unsaved changes on back navigation
  - Show skeleton loading placeholders (grey rounded containers matching `_skeletonBox` pattern from `utility_rate_settings_screen.dart`) while `BudgetProvider.isLoading` is true
  - Validation: display error message and prevent save when any submitted value is `< ₱1.00`
  - _Requirements: 1.1, 1.2, 1.3, 1.7, 1.8, 1.9, 5.2, 5.3, 6.1, 6.2, 6.3, 6.4, 6.5, 6.6_

  - [ ]* 10.1 Write property tests for budget input validation
    - Add to `test/budget_setup_screen_test.dart` (create file)
    - **Property 1: Budget validation rejects amounts below ₱1.00**
      - Generate random doubles in `(-∞, 1.0)` including negatives, zero, and 0.99 (≥ 100 iterations)
      - Assert the validation function returns a non-null error string for each value
      - Assert the validation function returns null for values `>= 1.0`
      - `// Feature: budget-system, Property 1: Budget validation rejects amounts below ₱1.00`
      - **Validates: Requirements 1.3**
    - **Property 14: Save button is enabled iff at least one valid budget field is present**
      - Generate random `(electricText, waterText)` string pairs covering: both empty, one valid + one empty, both valid, both invalid (≥ 100 iterations)
      - Render the screen and assert the Save button's `onPressed` is non-null iff at least one parsed value is a valid double `> 0.0`
      - `// Feature: budget-system, Property 14: Save button is enabled iff at least one valid budget field is present`
      - **Validates: Requirements 6.4**

- [x] 11. Implement `BudgetHistoryScreen`
  - Create `lib/Screens/budget/budget_history_screen.dart`
  - AppBar title "Budget Alerts History"
  - On `initState`, call `BudgetService.getAlertHistory(uid)` and store results
  - Display entries as a `ListView` ordered by `triggeredAt` descending (most recent first), grouped under month header labels (e.g., "June 2025")
  - Each list item shows: left-border color indicator (amber 75%, orange 90%, red 100%), utility icon and type label, threshold percentage, spending amount at trigger (₱), budget amount (₱), formatted date and time
  - Empty state: centred icon + "No threshold events recorded yet." message
  - Error state: user-friendly error message + "Retry" button that re-calls `getAlertHistory`
  - Support vertical scrolling for arbitrary number of entries
  - Show skeleton loading placeholders while loading
  - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 9.7, 9.8_

  - [ ]* 11.1 Write property tests for history sort order
    - Create `test/budget_history_screen_test.dart`
    - **Property 10: Budget history is displayed in descending order by triggeredAt**
      - Generate random lists of `BudgetHistoryLogModel` with distinct `triggeredAt` values (≥ 100 iterations)
      - Render the screen (or extract the sort logic as a pure function) and assert that for every adjacent pair `(a, b)` in the displayed list, `a.triggeredAt >= b.triggeredAt`
      - `// Feature: budget-system, Property 10: Budget history is displayed in descending order by triggeredAt`
      - **Validates: Requirements 9.1**

- [ ] 12. Checkpoint — all screens and widgets complete
  - Ensure all widget tests pass: `test/budget_status_card_test.dart`, `test/alert_banner_test.dart`, `test/budget_setup_screen_test.dart`, `test/budget_history_screen_test.dart`
  - Ensure `flutter analyze` reports no errors on new files
  - Ask the user if any questions arise before proceeding to integration

- [x] 13. Wire `BudgetProvider` and `NotificationService` into `lib/main.dart`
  - Import `BudgetProvider` and `NotificationService`
  - Call `await NotificationService().initialize()` before `runApp()` in `main()`
  - Replace `ChangeNotifierProvider(create: (_) => AuthProvider(), ...)` with `MultiProvider` containing both `AuthProvider` and `BudgetProvider`
  - _Requirements: 2.4, 5.1, 5.5_

- [x] 14. Integrate budget section into `lib/Screens/home/dashboard_screen.dart`
  - Import `BudgetProvider`, `BudgetStatusCard`, `AlertBanner`, `BudgetSetupScreen`
  - In `initState`, after `_loadLatestReadings()`, call `BudgetProvider.loadBudgetData(uid)` via `context.read<BudgetProvider>()`
  - In `_onNavTap`, replace the index-3 `SnackBar` placeholder with a `Navigator.push` to `BudgetSetupScreen`
  - After the existing "This Month" section in the `build` method, add a "Budget Status" section:
    - Wrap in `Consumer<BudgetProvider>`
    - While `isLoading`: show skeleton boxes matching the `_skeletonBox` pattern
    - On error: show a non-blocking error indicator (e.g., a small `Container` with error text)
    - When `currentBudget == null`: show a "Set Up Budget" prompt card with a button navigating to `BudgetSetupScreen`
    - When budget exists: render `AlertBanner` for each active threshold (electric and/or water), then render a `Row` with `BudgetStatusCard` for electric and water side by side
  - In `_loadLatestReadings`, after loading meter data, call `context.read<BudgetProvider>().refreshSpending(uid)` so budget percentages update when new readings are added
  - _Requirements: 2.3, 2.4, 2.5, 2.6, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 6.1_

- [x] 15. Final checkpoint — full integration
  - Run `flutter analyze` across the entire project; fix any reported issues
  - Run `flutter test` to execute all test files; ensure all tests pass
  - Verify the Alerts tab (index 3) navigates to `BudgetSetupScreen`
  - Verify the "View History" button in `BudgetSetupScreen` navigates to `BudgetHistoryScreen`
  - Ask the user if any questions arise

## Notes

- Tasks marked with `*` are optional and can be skipped for a faster MVP
- Each task references specific requirements for traceability
- Checkpoints (tasks 7, 12, 15) ensure incremental validation before proceeding
- Property tests validate universal correctness properties across ≥ 100 random iterations each
- Unit tests validate specific examples and edge cases
- The threshold detection logic in task 6.1 should be extracted into a pure, testable function to enable property testing without mocking Firestore
- The `_skeletonBox` helper pattern is already established in `utility_rate_settings_screen.dart` — reuse the same visual style
- Firestore composite indexes for `budget_history` (`uid ASC, triggeredAt DESC`) and (`uid ASC, month ASC, meterType ASC`) must be created in the Firebase console before the history queries will work in production
