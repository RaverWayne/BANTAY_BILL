
# Design Document: BantayBill Budget System

## Overview

The Budget System is a Sprint 3 feature that adds monthly spending-limit management to BantayBill. Users set separate budgets for electric and water utilities, the app monitors real-time spending against those limits, and alerts are surfaced both as in-app banners and local push notifications when spending crosses 75%, 90%, or 100% of the budget.

### Design Decisions

**Polling vs. Streams for spending data.** `BudgetProvider` uses one-shot `Future`-based fetches (matching the existing `MeterService` pattern) rather than Firestore streams. `loadBudgetData` is called on provider init and whenever the user saves a new reading or returns to the dashboard. This keeps the architecture consistent with the rest of the app and avoids the cost of persistent Firestore listeners.

**Future-month spending display.** When the user selects a future month in the Budget Setup Screen, the "current spending" row is hidden — there are no `meter_readings` for a future month, so showing ₱0.00 would be misleading. The spending section is only rendered when the selected month equals the current calendar month.

**Notification deduplication.** Deduplication is tracked in an in-memory `Map<String, bool>` keyed by `{YYYY-MM}_{meterType}_{threshold}`. This is sufficient because the app is single-user and the map is populated from Firestore on each `loadBudgetData` call (via `getTriggeredThresholdsForMonth`), so it survives app restarts.

**Budget document ID.** The Firestore document ID for a budget is the `YYYY-MM` string itself (e.g., `2025-06`). This makes upsert trivial (`set` with `merge: true`) and makes the path human-readable.

---

## Architecture

The feature follows the existing Provider + Service layered architecture.

```
┌─────────────────────────────────────────────────────────────┐
│                         UI Layer                            │
│  DashboardScreen  BudgetSetupScreen  BudgetHistoryScreen    │
│  BudgetStatusCard  AlertBanner                              │
└────────────────────────┬────────────────────────────────────┘
                         │ Consumer<BudgetProvider>
┌────────────────────────▼────────────────────────────────────┐
│                    BudgetProvider                           │
│  (ChangeNotifier — state, threshold logic, notification     │
│   dispatch coordination)                                    │
└──────────┬──────────────────────────────┬───────────────────┘
           │                              │
┌──────────▼──────────┐      ┌────────────▼──────────────────┐
│    BudgetService    │      │      NotificationService       │
│  (Firestore CRUD)   │      │  (flutter_local_notifications) │
└──────────┬──────────┘      └───────────────────────────────┘
           │
┌──────────▼──────────┐
│  Cloud Firestore    │
│  users/{uid}/       │
│    budgets/         │
│    budget_history/  │
│    meter_readings/  │
└─────────────────────┘
```

### Data Flow: Dashboard Load

```
DashboardScreen.initState()
  └─► BudgetProvider.loadBudgetData(uid)
        ├─► BudgetService.getBudget(uid, currentMonth)       → BudgetModel?
        ├─► MeterService.getMonthlyEstimatedBill(electric)   → double
        ├─► MeterService.getMonthlyEstimatedBill(water)      → double
        ├─► BudgetService.getTriggeredThresholdsForMonth()   → Map
        ├─► [compute percentages]
        ├─► [check new threshold crossings]
        │     ├─► BudgetService.logThresholdEvent(...)       → Future<void>
        │     └─► NotificationService.showBudgetAlert(...)
        └─► notifyListeners()
```

### Data Flow: Save Budget

```
BudgetSetupScreen._saveBudget()
  └─► BudgetProvider.saveBudget(uid, electric, water, month)
        ├─► BudgetService.saveBudget(...)                    → Future<void>
        └─► BudgetProvider.loadBudgetData(uid)               [reload]
              └─► notifyListeners()
```

---

## Components and Interfaces

### New Files

| File | Responsibility |
|------|---------------|
| `lib/Models/budget_model.dart` | Immutable data class for a monthly budget document |
| `lib/Models/budget_history_log_model.dart` | Immutable data class for a threshold-crossing event |
| `lib/services/budget_service.dart` | All Firestore reads/writes for budgets and history |
| `lib/services/notification_service.dart` | Local notification setup and dispatch |
| `lib/Providers/budget_provider.dart` | State management, threshold logic, notification coordination |
| `lib/Screens/budget/budget_setup_screen.dart` | Budget creation/editing UI |
| `lib/Screens/budget/budget_history_screen.dart` | Alert history list UI |
| `lib/widgets/budget_status_card.dart` | Reusable spending-vs-budget card widget |
| `lib/widgets/alert_banner.dart` | Reusable threshold alert banner widget |

### Modified Files

| File | Change |
|------|--------|
| `pubspec.yaml` | Add `flutter_local_notifications: ^18.0.0` |
| `lib/main.dart` | Wrap with `MultiProvider`, add `BudgetProvider`, call `NotificationService.initialize()` |
| `lib/Screens/home/dashboard_screen.dart` | Add budget section, alert banners, wire Alerts tab |

### BudgetService Interface

```dart
class BudgetService {
  Future<void> saveBudget({
    required String uid,
    required double electricBudget,
    required double waterBudget,
    required String month, // YYYY-MM
  }) async { ... }

  Future<BudgetModel?> getBudget({
    required String uid,
    required String month,
  }) async { ... }

  Future<void> logThresholdEvent({
    required String uid,
    required String meterType,
    required int thresholdPercent,
    required double budgetAmount,
    required double spendingAtTrigger,
    required String month,
  }) async { ... }

  Future<List<BudgetHistoryLogModel>> getAlertHistory({
    required String uid,
  }) async { ... }

  /// Returns map of meterType → list of already-triggered threshold percents
  /// e.g. {'electric': [75, 90], 'water': [75]}
  Future<Map<String, List<int>>> getTriggeredThresholdsForMonth({
    required String uid,
    required String month,
  }) async { ... }
}
```

### BudgetProvider Interface

```dart
class BudgetProvider with ChangeNotifier {
  BudgetModel? get currentBudget;
  double get electricSpending;
  double get waterSpending;
  double get electricSpendingPercent;  // (electricSpending / electricBudget) * 100
  double get waterSpendingPercent;
  bool get isLoading;
  String get errorMessage;

  Future<void> loadBudgetData(String uid) async { ... }
  Future<void> saveBudget({
    required String uid,
    required double electricBudget,
    required double waterBudget,
    required String month,
  }) async { ... }
  Future<void> refreshSpending(String uid) async { ... }
}
```

### NotificationService Interface

```dart
class NotificationService {
  static const String _channelId = 'bantaybill_budget_alerts';
  static const String _channelName = 'BantayBill Budget Alerts';

  // In-memory deduplication: key = '{YYYY-MM}_{meterType}_{threshold}'
  final Map<String, bool> _shownNotifications = {};

  Future<void> initialize() async { ... }
  Future<void> requestPermissions() async { ... }
  Future<bool> hasPermission() async { ... }

  Future<void> showBudgetAlert({
    required String meterType,
    required int thresholdPercent,
    required double spending,
    required String month,
  }) async { ... }

  void seedShownNotifications(Map<String, List<int>> triggeredThresholds, String month) { ... }
}
```

### BudgetStatusCard Interface

```dart
class BudgetStatusCard extends StatelessWidget {
  final String meterType;       // 'electric' | 'water'
  final double budget;
  final double spending;
  final double spendingPercent;
  // ...
}
```

### AlertBanner Interface

```dart
class AlertBanner extends StatelessWidget {
  final String meterType;       // 'electric' | 'water'
  final int thresholdPercent;   // 75 | 90 | 100
  final double spending;
  // ...
}
```

---

## Data Models

### BudgetModel

Firestore path: `users/{uid}/budgets/{YYYY-MM}`

```dart
class BudgetModel {
  final String id;              // YYYY-MM (document ID)
  final String uid;
  final double electricBudget;
  final double waterBudget;
  final String month;           // YYYY-MM
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'electricBudget': electricBudget,
    'waterBudget': waterBudget,
    'month': month,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory BudgetModel.fromMap({required String id, required Map<String, dynamic> data}) {
    return BudgetModel(
      id: id,
      uid: data['uid'] ?? '',
      electricBudget: (data['electricBudget'] ?? 0.0).toDouble(),
      waterBudget: (data['waterBudget'] ?? 0.0).toDouble(),
      month: data['month'] ?? '',
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
```

### BudgetHistoryLogModel

Firestore path: `users/{uid}/budget_history/{auto-id}`

```dart
class BudgetHistoryLogModel {
  final String id;              // Firestore auto-generated
  final String uid;
  final String meterType;       // 'electric' | 'water'
  final int thresholdPercent;   // 75 | 90 | 100
  final double budgetAmount;
  final double spendingAtTrigger;
  final String month;           // YYYY-MM
  final DateTime triggeredAt;

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'meterType': meterType,
    'thresholdPercent': thresholdPercent,
    'budgetAmount': budgetAmount,
    'spendingAtTrigger': spendingAtTrigger,
    'month': month,
    'triggeredAt': Timestamp.fromDate(triggeredAt),
  };

  factory BudgetHistoryLogModel.fromMap({required String id, required Map<String, dynamic> data}) {
    return BudgetHistoryLogModel(
      id: id,
      uid: data['uid'] ?? '',
      meterType: data['meterType'] ?? '',
      thresholdPercent: (data['thresholdPercent'] ?? 0) as int,
      budgetAmount: (data['budgetAmount'] ?? 0.0).toDouble(),
      spendingAtTrigger: (data['spendingAtTrigger'] ?? 0.0).toDouble(),
      month: data['month'] ?? '',
      triggeredAt: data['triggeredAt'] is Timestamp
          ? (data['triggeredAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
```

### Firestore Schema Summary

```
users/
  {uid}/
    budgets/
      {YYYY-MM}/                    ← document ID is the month string
        uid: string
        electricBudget: number
        waterBudget: number
        month: string (YYYY-MM)
        createdAt: timestamp
        updatedAt: timestamp (server)

    budget_history/
      {auto-id}/
        uid: string
        meterType: string ('electric'|'water')
        thresholdPercent: number (75|90|100)
        budgetAmount: number
        spendingAtTrigger: number
        month: string (YYYY-MM)
        triggeredAt: timestamp

    meter_readings/               ← existing, read-only by budget system
      {docId}/
        meterType: string
        estimatedBill: number
        createdAt: timestamp
        ...

utility_rates/                    ← existing, unchanged
  electric/
  water/
```

### Firestore Indexes Required

- `budget_history` collection: composite index on `(uid ASC, triggeredAt DESC)` — needed for `getAlertHistory` query.
- `budget_history` collection: composite index on `(uid ASC, month ASC, meterType ASC)` — needed for `getTriggeredThresholdsForMonth`.

---

## Threshold Logic

The threshold check runs inside `BudgetProvider.loadBudgetData`. The algorithm:

```
const thresholds = [75, 90, 100]

for each meterType in ['electric', 'water']:
  budget = currentBudget.{meterType}Budget
  spending = {meterType}Spending
  percent = (spending / budget) * 100

  alreadyTriggered = triggeredThresholdsMap[meterType] ?? []

  for each threshold in thresholds:
    if percent >= threshold AND threshold NOT IN alreadyTriggered:
      logThresholdEvent(...)
      notificationService.showBudgetAlert(...)
```

This ensures each threshold fires at most once per month per utility type. The `alreadyTriggered` set is loaded from Firestore at the start of each `loadBudgetData` call, so it is durable across app restarts.

---

## UI Screens

### Budget Setup Screen (`budget_setup_screen.dart`)

```
AppBar: "Budget"                              [View History →]
─────────────────────────────────────────────────────────────
[Notification permission denied banner]       (conditional)

Month Selector (horizontal scroll):
  [Jun 2025] [Jul 2025] [Aug 2025] [Sep 2025] [Oct 2025] [Nov 2025]

─────────────────────────────────────────────────────────────
Electric Budget Card (orange accent)
  ⚡ Electric Budget
  Current spending: ₱375.00          (hidden for future months)
  [₱ ___________]  /month

Water Budget Card (blue accent)
  💧 Water Budget
  Current spending: ₱120.00          (hidden for future months)
  [₱ ___________]  /month

─────────────────────────────────────────────────────────────
Alert Thresholds Info Card
  ℹ️  You'll be alerted when spending reaches:
      75% — Warning   90% — High Warning   100% — Over Budget

─────────────────────────────────────────────────────────────
[         Save Budget         ]   (full-width, blue)
```

**State management:** The screen reads `BudgetProvider` via `Consumer`. On mount, it calls `loadBudgetData` if not already loaded. The month selector defaults to the current month. Selecting a different month triggers `BudgetService.getBudget` to pre-populate fields for that month.

### Budget History Screen (`budget_history_screen.dart`)

```
AppBar: "Budget Alerts History"
─────────────────────────────────────────────────────────────
June 2025
  ▌ ⚡ Electric — 90% reached
  ▌   ₱450.00 spent of ₱500.00 budget
  ▌   Jun 15, 2025 · 3:42 PM

  ▌ 💧 Water — 75% reached
  ▌   ₱187.50 spent of ₱250.00 budget
  ▌   Jun 10, 2025 · 9:15 AM

May 2025
  ▌ ⚡ Electric — 100% reached
  ▌   ₱520.00 spent of ₱500.00 budget
  ▌   May 28, 2025 · 6:00 PM
─────────────────────────────────────────────────────────────
```

Left border color: amber (75%), orange (90%), red (100%). Entries grouped by month header. Empty state shows icon + "No threshold events recorded yet." Error state shows message + "Retry" button.

### Dashboard Changes

After the existing "This Month" section, the dashboard adds:

```
Budget Status                                 (section title)
─────────────────────────────────────────────────────────────
[Alert Banner — Electric 90% reached]         (conditional)
[Alert Banner — Water 75% reached]            (conditional)

[BudgetStatusCard — Electric]  [BudgetStatusCard — Water]
```

If no budget is set for the current month:

```
[Set Up Budget card]
  "Set a monthly budget to track your spending limits."
  [Set Up Budget →]
```

---

## Widget Specifications

### BudgetStatusCard

```
┌─────────────────────────────────────┐
│ ⚡ Electric                          │
│ ₱500.00 budget                      │
│                                     │
│ ████████████░░░░  75%               │
│ (green → amber → orange → red)      │
│                                     │
│ ₱375.00 spent  ·  ₱125.00 left     │
└─────────────────────────────────────┘
```

Progress bar color logic:
- `< 75%` → `Colors.green`
- `>= 75% && < 90%` → `Colors.amber`
- `>= 90% && < 100%` → `Colors.orange`
- `>= 100%` → `Colors.red`

### AlertBanner

```
┌─────────────────────────────────────────────────────────────┐
│ ⚠️  Electric budget 90% reached — ₱450.00 spent            │
└─────────────────────────────────────────────────────────────┘
```

| Threshold | Background | Icon |
|-----------|-----------|------|
| 75% | `Colors.amber.shade50` | `Icons.warning_amber_rounded` |
| 90% | `Colors.orange.shade50` | `Icons.warning_rounded` |
| 100% | `Colors.red.shade50` | `Icons.error_rounded` |

---

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system — essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property Reflection

Before listing properties, redundancy is eliminated:

- Requirements 3.2, 3.3, and 3.4 each describe the same threshold-crossing detection rule for different threshold values. These are combined into a single comprehensive property (Property 3) that covers all three thresholds.
- Requirements 4.1, 4.2, and 4.3 each describe the AlertBanner color for a different percentage range. These are combined into a single property (Property 5) covering the full color mapping function.
- Requirements 8.1 and 8.2 both test Firestore path construction. These are combined into Property 7.
- Requirement 1.5 (document fields) and Requirement 7.2 (history log fields) are both data model shape properties. These are kept separate because they test different models.

---

### Property 1: Budget validation rejects amounts below ₱1.00

*For any* double value less than 1.0 (including negative numbers, zero, and 0.99), the budget input validation function SHALL return a non-null error string and SHALL NOT permit the value to be saved.

**Validates: Requirements 1.3**

---

### Property 2: BudgetModel serialization preserves all required fields

*For any* valid combination of `uid`, `electricBudget` (≥ 0.0), `waterBudget` (≥ 0.0), and `month` (YYYY-MM string), calling `BudgetModel.toMap()` SHALL produce a map containing all five required keys: `electricBudget`, `waterBudget`, `month`, `createdAt`, and `updatedAt`, with `electricBudget` and `waterBudget` as numeric types.

**Validates: Requirements 1.5**

---

### Property 3: Threshold detection is correct for all thresholds

*For any* spending value and non-zero budget value, the set of triggered thresholds SHALL be exactly the subset of `{75, 90, 100}` for which `(spending / budget) * 100 >= threshold`. Specifically:
- If `percent >= 75`, then `75` is in the triggered set.
- If `percent >= 90`, then `90` is in the triggered set.
- If `percent >= 100`, then `100` is in the triggered set.
- If `percent < 75`, the triggered set is empty.

**Validates: Requirements 3.2, 3.3, 3.4**

---

### Property 4: Threshold deduplication — no duplicate alerts within a month

*For any* set of already-triggered thresholds for a given `(uid, meterType, month)` combination, calling `loadBudgetData` again with the same spending values SHALL NOT produce additional `logThresholdEvent` calls or `showBudgetAlert` calls for thresholds already present in the triggered set.

**Validates: Requirements 3.5, 5.4**

---

### Property 5: AlertBanner color mapping is deterministic and exhaustive

*For any* `spendingPercent` value, the `AlertBanner` color SHALL be:
- `Colors.amber` when `spendingPercent >= 75 && spendingPercent < 90`
- `Colors.orange` when `spendingPercent >= 90 && spendingPercent < 100`
- `Colors.red` when `spendingPercent >= 100`

No other color SHALL be used for an active alert banner.

**Validates: Requirements 4.1, 4.2, 4.3**

---

### Property 6: AlertBanner displays all required information

*For any* valid `(meterType, thresholdPercent, spending)` combination, the rendered `AlertBanner` widget SHALL contain text identifying the utility type (Electric or Water), the threshold percentage, and the spending amount formatted in ₱.

**Validates: Requirements 4.4**

---

### Property 7: Firestore path construction is correct for all valid inputs

*For any* valid `uid` string and `YYYY-MM` month string, the `BudgetService` SHALL construct the budget document reference at path `users/{uid}/budgets/{YYYY-MM}` and the history collection reference at path `users/{uid}/budget_history`.

**Validates: Requirements 8.1, 8.2**

---

### Property 8: BudgetModel.fromMap applies safe defaults for missing fields

*For any* `Map<String, dynamic>` that is missing the `electricBudget` or `waterBudget` keys (or contains null for those keys), `BudgetModel.fromMap` SHALL return a model with `0.0` for the missing fields without throwing an exception.

**Validates: Requirements 8.4**

---

### Property 9: BudgetHistoryLogModel serialization preserves queryable fields

*For any* valid `BudgetHistoryLogModel`, calling `toMap()` SHALL produce a map containing `uid`, `month`, and `meterType` keys with non-null string values, ensuring the entries are queryable by those fields.

**Validates: Requirements 7.2**

---

### Property 10: Budget history is displayed in descending order by triggeredAt

*For any* list of `BudgetHistoryLogModel` entries with distinct `triggeredAt` values, the `BudgetHistoryScreen` SHALL display them such that for every adjacent pair of items `(a, b)` in the displayed list, `a.triggeredAt >= b.triggeredAt`.

**Validates: Requirements 9.1**

---

### Property 11: BudgetStatusCard renders correct remaining amount

*For any* `budget` and `spending` values where `budget > 0`, the `BudgetStatusCard` SHALL display a remaining amount equal to `budget - spending`, formatted as ₱ with two decimal places. When `spending > budget`, the remaining amount SHALL be negative (displayed as a deficit).

**Validates: Requirements 2.3**

---

### Property 12: Spending percentage formula is correct

*For any* non-zero `budget` and any `spending` value, `spendingPercent` SHALL equal `(spending / budget) * 100` rounded to one decimal place.

**Validates: Requirements 2.2**

---

### Property 13: Monthly spending computation sums only matching entries

*For any* list of `MeterReadingModel` entries with mixed `meterType` values and `createdAt` timestamps spanning multiple months, the spending computation for a given `meterType` and `month` SHALL equal the sum of `estimatedBill` for only those entries where `meterType` matches AND `createdAt` falls within the target calendar month. Entries from other months or other utility types SHALL NOT be included.

**Validates: Requirements 2.1**

---

### Property 14: Save button is enabled iff at least one valid budget field is present

*For any* combination of `electricBudget` and `waterBudget` text field values, the Save Budget button SHALL be enabled if and only if at least one of the parsed values is a valid double greater than 0.0. If both fields are empty, zero, or invalid, the button SHALL be disabled.

**Validates: Requirements 6.4**

---

## Error Handling

| Scenario | Handling |
|----------|---------|
| Firestore unavailable on `loadBudgetData` | `BudgetProvider` sets `errorMessage`, `isLoading = false`, calls `notifyListeners()`. Dashboard shows non-blocking error indicator. |
| `logThresholdEvent` write fails | Error is caught and logged via `LoggingService.error`. Normal operation continues; the threshold is still marked in-memory to prevent retry spam. |
| `showBudgetAlert` fails (notification plugin error) | Error is caught and logged. In-app banners still display. |
| User denies notification permissions | `NotificationService.hasPermission()` returns false. `BudgetSetupScreen` shows a permission-denied banner. Budget monitoring and in-app banners continue normally. |
| `BudgetModel.fromMap` receives malformed data | Safe defaults applied (0.0 for numeric fields, empty string for string fields). No exception thrown. |
| `saveBudget` called with negative budget | `BudgetService` throws `ArgumentError` before writing to Firestore. `BudgetProvider` catches and sets `errorMessage`. |
| `BudgetHistoryScreen` Firestore query fails | Screen shows error state with a "Retry" button that re-calls `getAlertHistory`. |

---

## Testing Strategy

### Property-Based Testing

The feature contains significant pure logic (validation, percentage computation, threshold detection, serialization, color mapping) that is well-suited for property-based testing. The recommended library is **`fast_check`** (Dart port of fast-check) or **`dart_test` with custom generators**. Since the Dart ecosystem does not have a dominant PBT library, the implementation should use `test` with manual random generation or the `propcheck` package.

Each property test MUST run a minimum of **100 iterations**. Each test MUST include a comment tag in the format:

```
// Feature: budget-system, Property N: <property_text>
```

**Properties to implement as property-based tests:**

| Property | Test file | Generator inputs |
|----------|-----------|-----------------|
| P1: Validation rejects < ₱1.00 | `budget_validation_test.dart` | Random doubles in (-∞, 1.0) |
| P2: BudgetModel serialization | `budget_model_test.dart` | Random (uid, electric, water, month) |
| P3: Threshold detection | `threshold_logic_test.dart` | Random (spending, budget) pairs |
| P4: Deduplication | `threshold_logic_test.dart` | Random triggered sets + spending values |
| P5: AlertBanner color mapping | `alert_banner_test.dart` | Random doubles in [0, 200] |
| P6: AlertBanner content | `alert_banner_test.dart` | Random (meterType, threshold, spending) |
| P7: Firestore path construction | `budget_service_test.dart` | Random uid + month strings |
| P8: BudgetModel safe defaults | `budget_model_test.dart` | Random maps with missing keys |
| P9: HistoryLog serialization | `budget_history_log_model_test.dart` | Random log model instances |
| P10: History sort order | `budget_history_screen_test.dart` | Random lists of log models |
| P11: StatusCard remaining amount | `budget_status_card_test.dart` | Random (budget, spending) pairs |
| P12: Spending percentage formula | `budget_provider_test.dart` | Random (spending, budget) pairs |
| P13: Monthly spending computation | `budget_provider_test.dart` | Random lists of MeterReadingModel |
| P14: Save button enable state | `budget_setup_screen_test.dart` | Random (electric, water) field values |

### Unit Tests (Example-Based)

- `BudgetService.saveBudget` writes to correct Firestore path (mock Firestore)
- `BudgetService.getBudget` returns null when no document exists
- `BudgetService.logThresholdEvent` creates a new document (not upsert)
- `BudgetProvider.loadBudgetData` sets `isLoading = false` after completion
- `BudgetProvider.loadBudgetData` sets `errorMessage` on Firestore failure
- `NotificationService.initialize` creates Android channel with correct name
- `NotificationService.showBudgetAlert` does not fire for already-shown key
- `BudgetSetupScreen` pre-populates fields when budget exists
- `BudgetSetupScreen` shows permission-denied banner when notifications denied
- `BudgetHistoryScreen` shows empty state when list is empty
- `BudgetHistoryScreen` shows error state with retry button on failure
- Dashboard shows "Set Up Budget" prompt when `currentBudget` is null
- Dashboard shows `BudgetStatusCard` widgets when budget exists
- Alerts tab (index 3) navigates to `BudgetSetupScreen`

### Integration Tests

- End-to-end: save budget → load dashboard → verify status cards show correct values
- End-to-end: add meter reading that crosses 75% → verify history log entry created in Firestore
- Notification channel creation on Android (device/emulator test)

### Skeleton Loading States

All three new screens (`BudgetSetupScreen`, `BudgetHistoryScreen`) and the budget section of `DashboardScreen` MUST show skeleton loading placeholders (grey rounded containers matching the existing `_skeletonBox` pattern) while `BudgetProvider.isLoading` is true.
