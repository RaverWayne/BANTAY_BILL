# Design Document — Sprint 4 Final

## Overview

Sprint 4 completes BantayBill with four feature areas built on top of the existing Flutter + Firebase Auth + Cloud Firestore + Provider stack:

1. **Energy & Water Saving Tips** — static tips library, daily tip widget on the dashboard, and personalized recommendations derived from consumption history.
2. **Payment Reminder System** — due-date configuration, scheduled local notifications via `flutter_local_notifications`, and full reminder CRUD.
3. **Multiple Meter Management** — named properties per user, property switching, and per-property isolated meter readings and budgets. This is a **breaking schema change** from Sprint 3.
4. **Deployment & Optimization** — English + Filipino localization via `gen-l10n`, `shared_preferences` for property persistence, Android SDK target bump, and release APK preparation.

### Key Design Decisions

- **Static tips data**: Tips are bundled in `lib/data/tips_data.dart` — no network call, no Firestore collection. This keeps the feature offline-capable and avoids read costs.
- **Per-property Firestore paths**: All meter readings and budgets move from `users/{uid}/meter_readings/` to `users/{uid}/properties/{propertyId}/meter_readings/`. A one-time migration runs on first launch after the update.
- **Notification channel reuse**: Reminder notifications reuse the existing `bantaybill_budget_alerts` channel to avoid requiring users to re-grant notification permissions.
- **PropertyProvider as the single source of truth**: All screens read `activeProperty` from `PropertyProvider` rather than passing `propertyId` through navigation arguments.
- **SharedPreferences for active property**: The last-selected property ID is persisted locally so the correct property is restored on cold start.
- **Data migration strategy**: One-time automatic migration on app launch moves existing Sprint 1-3 data into a default "Home" property under the new schema.

---

## Architecture

### Component Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                          Flutter UI Layer                           │
│                                                                     │
│  DashboardScreen                                                    │
│    ├── PropertySelector (widget)   ← reads PropertyProvider        │
│    ├── DailyTipCard (widget)       ← reads TipsService             │
│    ├── BudgetStatusCard (widget)   ← reads BudgetProvider          │
│    └── AlertBanner (widget)        ← reads BudgetProvider          │
│                                                                     │
│  TipsScreen          RemindersScreen      PropertiesScreen          │
│  ReminderFormScreen  PropertyFormScreen   HistoryScreen             │
│  BudgetSetupScreen   ManualMeterInput     CameraMeterScreen         │
└──────────────────────────────┬──────────────────────────────────────┘
                               │ Consumer / Provider.of
┌──────────────────────────────▼──────────────────────────────────────┐
│                        Provider Layer                               │
│                                                                     │
│  AuthProvider          BudgetProvider         PropertyProvider      │
│  (existing)            (updated: propertyId)  (NEW)                │
└──────┬───────────────────────┬────────────────────────┬─────────────┘
       │                       │                        │
┌──────▼───────┐  ┌────────────▼──────────┐  ┌─────────▼────────────┐
│ AuthService  │  │  BudgetService        │  │  PropertyService     │
│ (existing)   │  │  (updated: propertyId)│  │  (NEW)               │
└──────────────┘  └───────────────────────┘  └──────────────────────┘
                                                        │
┌─────────────────────────────────────────────────────────────────────┐
│                       Service Layer                                 │
│                                                                     │
│  MeterService      TipsService       ReminderService               │
│  (updated:         (NEW — static     (NEW — wraps                  │
│   propertyId)       data only)        flutter_local_notifications) │
│                                                                     │
│  NotificationService   UtilityRateService   LoggingService         │
│  (existing, reused)    (existing)           (existing)             │
│                                                                     │
│  MigrationService (NEW — one-time Sprint 1-3 → Sprint 4 migration) │
└──────────────────────────────┬──────────────────────────────────────┘
                               │
┌──────────────────────────────▼──────────────────────────────────────┐
│                     Data / Storage Layer                            │
│                                                                     │
│  Cloud Firestore                    SharedPreferences               │
│  ├── users/{uid}/                   └── activePropertyId           │
│  │   ├── properties/{propertyId}/                                  │
│  │   │   ├── meter_readings/{id}                                   │
│  │   │   ├── budgets/{YYYY-MM}                                     │
│  │   │   └── budget_history/{id}                                   │
│  │   ├── reminders/{reminderId}                                    │
│  │   └── migration_status/sprint4                                  │
│  └── utility_rates/{type}           Static Data                    │
│                                     └── lib/data/tips_data.dart    │
│                                                                     │
│  L10n ARB Files                                                     │
│  ├── lib/l10n/app_en.arb                                            │
│  └── lib/l10n/app_fil.arb                                           │
└─────────────────────────────────────────────────────────────────────┘
```


### Data Flow Examples

#### 1. Loading Dashboard with Active Property
```
1. User opens app → AuthWrapper → DashboardScreen
2. DashboardScreen initState():
   - MigrationService.checkAndMigrate(uid) runs (once only)
   - PropertyProvider.loadProperties(uid) fetches all properties from Firestore
   - PropertyProvider.restoreActiveProperty() reads SharedPreferences → sets activeProperty
3. DashboardScreen._loadLatestReadings():
   - Reads PropertyProvider.activeProperty?.id
   - MeterService.getLatestReading(uid, propertyId, meterType) for electric & water
   - MeterService.getMonthlyEstimatedBill(uid, propertyId, meterType, month)
4. BudgetProvider.loadBudgetData(uid, propertyId):
   - BudgetService.getBudget(uid, propertyId, month)
   - Runs threshold detection, dispatches notifications
5. Dashboard renders with property name, meter data, budget status
```

#### 2. Switching Properties
```
1. User taps PropertySelector dropdown → selects "Office"
2. PropertySelector calls PropertyProvider.setActiveProperty(officeProperty)
3. PropertyProvider updates _activeProperty, persists to SharedPreferences, notifyListeners()
4. Dashboard listens to PropertyProvider → rebuilds
5. Dashboard._loadLatestReadings() runs again with new propertyId
6. BudgetProvider.loadBudgetData(uid, newPropertyId) runs
7. UI updates to show Office property data
```

#### 3. Creating a Payment Reminder
```
1. User taps "Reminders" from navigation
2. RemindersScreen shows list of reminders for activeProperty
3. User taps FAB "+" → ReminderFormScreen
4. User selects: meterType=electric, dueDay=15, advanceDays=3
5. User taps "Save" → ReminderService.createReminder():
   - Validates dueDay in [1, 28]
   - Computes nextReminderDate(dueDay=15, advanceDays=3, today)
   - Saves to Firestore: users/{uid}/reminders/{reminderId}
   - Schedules notification: flutter_local_notifications.zonedSchedule(nextReminderDate at 08:00)
6. Navigator pops → RemindersScreen refreshes → reminder appears in list
```

---

## Components and Interfaces

### 1. Tips Feature

#### TipModel (`lib/Models/tip_model.dart`)
```dart
class TipModel {
  final String id;
  final String title;
  final String shortDescription;  // max 120 chars
  final String fullDescription;
  final String category;          // 'electric' | 'water' | 'general'
  final String utilityType;       // 'electric' | 'water' | 'both'

  const TipModel({
    required this.id,
    required this.title,
    required this.shortDescription,
    required this.fullDescription,
    required this.category,
    required this.utilityType,
  });
}
```

#### TipsData (`lib/data/tips_data.dart`)
Static data class containing 20+ tips:
```dart
class TipsData {
  static final List<TipModel> allTips = [
    TipModel(
      id: 'tip_001',
      title: 'Unplug idle devices',
      shortDescription: 'Electronics consume power even when off. Unplug chargers, TVs, and appliances when not in use.',
      fullDescription: 'Many devices continue to draw "phantom" power even when turned off...',
      category: 'Electric',
      utilityType: 'electric',
    ),
    // ... 20+ total tips covering electric, water, and general categories
  ];
}
```

**Requirements:**
- Minimum 20 tips
- Balanced coverage: at least 7 electric, 7 water, remainder can be general
- `shortDescription` must be <= 120 characters
- `utilityType` one of: 'electric', 'water', 'both'

#### TipsService (`lib/services/tips_service.dart`)
```dart
class TipsService {
  /// Returns all tips from static data
  List<TipModel> getAllTips() => TipsData.allTips;

  /// Groups tips by category
  Map<String, List<TipModel>> groupTipsByCategory(List<TipModel> tips);

  /// Returns the tip for a given date using deterministic selection
  /// Algorithm: dayOfYear(date) % tips.length
  TipModel getTipOfDay(DateTime date, List<TipModel> tips);

  /// Truncates description to maxLength, adds ellipsis if needed
  String truncateDescription(String text, int maxLength);

  /// Returns top 3 personalized tips based on consumption data
  /// Algorithm:
  /// 1. Fetch last 3 months of readings for both utility types
  /// 2. Compute avg monthly consumption for electric and water
  /// 3. If electric > water: return top 3 tips where utilityType = 'electric'
  /// 4. If water > electric: return top 3 tips where utilityType = 'water'
  /// 5. If equal: default to electric
  /// 6. If < 1 month of data: return empty list
  Future<List<TipModel>> getPersonalizedRecommendations({
    required String uid,
    required String propertyId,
  });
}
```

**Key Methods:**
- `getTipOfDay`: Pure function — same input = same output
- `getPersonalizedRecommendations`: Async — reads from MeterService
- `truncateDescription`: Pure function for UI display

#### TipsScreen (`lib/Screens/tips/tips_screen.dart`)
```dart
class TipsScreen extends StatefulWidget {
  @override
  Widget build(BuildContext context) {
    // 1. Load personalized recommendations from TipsService
    // 2. Display recommendations section at top (if non-empty)
    // 3. Display "All Tips" section below, grouped by category
    // 4. Handle empty state with message
  }
}
```

**UI Structure:**
```
AppBar: "Saving Tips"
Body:
  └─ SingleChildScrollView
      ├─ Personalized Recommendations (if available)
      │   └─ "Based on your usage" header
      │   └─ 3 tip cards (highlighted with accent color)
      ├─ Divider
      └─ All Tips Grouped by Category
          ├─ "Electric" section header
          ├─ List of electric tip cards
          ├─ "Water" section header
          ├─ List of water tip cards
          └─ "General" section header
          └─ List of general tip cards
```

#### DailyTipCard (`lib/widgets/daily_tip_card.dart`)
```dart
class DailyTipCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final TipsService tipsService = TipsService();
    final List<TipModel> allTips = tipsService.getAllTips();
    
    if (allTips.isEmpty) {
      return _buildFallbackCard();
    }

    final DateTime today = DateTime.now();
    final TipModel tipOfDay = tipsService.getTipOfDay(today, allTips);
    final String truncatedDesc = tipsService.truncateDescription(
      tipOfDay.shortDescription, 
      80,
    );

    return Card(
      child: InkWell(
        onTap: () => Navigator.push(context, TipsScreen()),
        child: Padding(
          child: Column(
            children: [
              Row([ Icon(Icons.lightbulb), Text("Today's Tip") ]),
              Text(tipOfDay.title, style: bold),
              Text(truncatedDesc, style: caption),
            ],
          ),
        ),
      ),
    );
  }
}
```

**Placement:** DashboardScreen, after Budget Status section, before Add Meter Reading section.

---

### 2. Payment Reminder System

#### ReminderModel (`lib/Models/reminder_model.dart`)
```dart
class ReminderModel {
  final String id;
  final String uid;
  final String propertyId;
  final String meterType;        // 'electric' | 'water'
  final int dueDay;              // 1–28
  final int advanceDays;         // 1, 3, 5, or 7
  final DateTime createdAt;
  final DateTime? nextReminderDate;

  ReminderModel({
    required this.id,
    required this.uid,
    required this.propertyId,
    required this.meterType,
    required this.dueDay,
    required this.advanceDays,
    required this.createdAt,
    this.nextReminderDate,
  });

  Map<String, dynamic> toMap();
  factory ReminderModel.fromMap({required String id, required Map<String, dynamic> data});
}
```


**Firestore Path:** `users/{uid}/reminders/{reminderId}`

**Reminder Scheduling Algorithm:**
```dart
DateTime computeNextReminderDate({
  required int dueDay,
  required int advanceDays,
  required DateTime today,
}) {
  // The target date is (dueDay - advanceDays) day of this month
  final int targetDay = dueDay - advanceDays;
  
  // Attempt this month's reminder first
  final DateTime thisMonthTarget = DateTime(today.year, today.month, targetDay, 8, 0);
  
  if (today.isBefore(thisMonthTarget)) {
    return thisMonthTarget;  // schedule this month
  }
  
  // Otherwise schedule for next month
  final DateTime nextMonth = DateTime(today.year, today.month + 1, targetDay, 8, 0);
  return nextMonth;
}
```

**Notification ID Strategy:** Use stable ID derived from reminder document ID: `reminder.id.hashCode.abs() % 100000`

#### ReminderService (`lib/services/reminder_service.dart`)
```dart
class ReminderService {
  final FirebaseFirestore _firestore;
  final FlutterLocalNotificationsPlugin _notifications;

  /// Creates a reminder, persists to Firestore, and schedules notification
  Future<ReminderModel> createReminder({
    required String uid,
    required String propertyId,
    required String meterType,
    required int dueDay,
    required int advanceDays,
  });

  /// Updates an existing reminder: cancels old notification, reschedules new one
  Future<void> updateReminder({
    required ReminderModel existing,
    required int dueDay,
    required int advanceDays,
  });

  /// Cancels scheduled notification and deletes Firestore document
  Future<void> deleteReminder(ReminderModel reminder);

  /// Returns all active reminders for a given property
  Future<List<ReminderModel>> getReminders({
    required String uid,
    required String propertyId,
  });

  /// Reschedules all active reminders (called on device restart)
  Future<void> rescheduleAllReminders(String uid);

  /// Schedules a zonedSchedule notification for the given reminder
  Future<void> _scheduleNotification(ReminderModel reminder);

  /// Validates that dueDay is in [1, 28]
  static bool isValidDueDay(int dueDay) => dueDay >= 1 && dueDay <= 28;
}
```

**Notification Content:**
- Title: `"Bill Payment Due Soon"`
- Body: `"Your {Electric|Water} bill is due in {advanceDays} day(s)."` (Req 5.1)
- Channel ID: `bantaybill_budget_alerts` (reuse existing channel)
- Tap action: navigates to DashboardScreen (via `@pragma('vm:entry-point')` callback)

**Boot Rescheduling:**
- Register a `BroadcastReceiver` with `RECEIVE_BOOT_COMPLETED` intent in `AndroidManifest.xml`
- In `MainActivity.kt`, handle `ACTION_BOOT_COMPLETED` by calling Flutter background isolate
- `ReminderService.rescheduleAllReminders(uid)` fetches all reminders from Firestore and re-schedules each

#### RemindersScreen (`lib/Screens/reminders/reminders_screen.dart`)
```
AppBar: "Payment Reminders" + FAB(+)
Body:
  ├─ If loading: CircularProgressIndicator
  ├─ If empty: EmptyState("No reminders set. Tap + to add one.")
  └─ ListView of ReminderListTile
      ├─ Leading: utility icon (bolt/water_drop)
      ├─ Title: "Electric — Due day 15" 
      ├─ Subtitle: "Remind 3 days before · Next: Jan 12, 2025"
      └─ Trailing: IconButton(edit) + IconButton(delete)
```

#### ReminderFormScreen (`lib/Screens/reminders/reminder_form_screen.dart`)
```
AppBar: "New Reminder" / "Edit Reminder"
Form:
  ├─ DropdownButtonFormField: Utility Type (Electric / Water)
  ├─ TextFormField: Due Day (1–28, validated on save)
  ├─ SegmentedButton or RadioGroup: Advance Notice (1, 3, 5, 7 days)
  └─ ElevatedButton: Save
Validation:
  ├─ dueDay < 1 or > 28: show "Please choose a due date between 1 and 28"
  └─ Check one active reminder per utility per property
```

---

### 3. Multiple Meter Management

#### PropertyModel (`lib/Models/property_model.dart`)
```dart
class PropertyModel {
  final String id;
  final String uid;
  final String name;           // max 40 chars, non-empty
  final bool isDefault;
  final DateTime createdAt;

  PropertyModel({
    required this.id,
    required this.uid,
    required this.name,
    required this.isDefault,
    required this.createdAt,
  });

  Map<String, dynamic> toMap();
  factory PropertyModel.fromMap({required String id, required Map<String, dynamic> data});
  PropertyModel copyWith({String? name, bool? isDefault});
}
```

**Firestore Path:** `users/{uid}/properties/{propertyId}`
**Document Fields:** `uid, name, isDefault, createdAt`

#### PropertyService (`lib/services/property_service.dart`)
```dart
class PropertyService {
  /// Fetch all properties for a user (max 5 enforced at creation time)
  Future<List<PropertyModel>> getProperties(String uid);

  /// Create a new property; throws if user already has 5
  Future<PropertyModel> createProperty({
    required String uid,
    required String name,
    bool isDefault = false,
  });

  /// Update property name
  Future<void> renameProperty({
    required String uid,
    required String propertyId,
    required String newName,
  });

  /// Update isDefault flag (should only be true on one document at a time)
  Future<void> setDefaultProperty({
    required String uid,
    required String propertyId,
  });

  /// Delete a property and all its sub-collections using batched writes
  /// Sub-collections deleted: meter_readings, budgets, budget_history
  Future<void> deleteProperty({
    required String uid,
    required PropertyModel property,
  });

  /// Returns the Firestore collection path for a property's meter readings
  String meterReadingsPath(String uid, String propertyId) =>
      'users/$uid/properties/$propertyId/meter_readings';

  /// Returns the Firestore collection path for a property's budgets
  String budgetsPath(String uid, String propertyId) =>
      'users/$uid/properties/$propertyId/budgets';

  /// Validates property name: non-empty, at most 40 chars
  static bool isValidPropertyName(String name) =>
      name.trim().isNotEmpty && name.trim().length <= 40;
}
```

**Deletion Strategy:** Firestore does not automatically delete sub-collections. `deleteProperty` must recursively fetch and batch-delete all documents in `meter_readings`, `budgets`, and `budget_history` sub-collections before deleting the parent property document. Use batched writes of max 500 operations per batch.

#### PropertyProvider (`lib/Providers/property_provider.dart`)
```dart
class PropertyProvider with ChangeNotifier {
  final PropertyService _propertyService;
  final SharedPreferences _prefs;

  List<PropertyModel> _properties = [];
  PropertyModel? _activeProperty;
  bool _isLoading = false;

  static const String _activePropertyKey = 'activePropertyId';

  List<PropertyModel> get properties => List.unmodifiable(_properties);
  PropertyModel? get activeProperty => _activeProperty;
  bool get isLoading => _isLoading;

  /// Load all properties and restore the last active property
  Future<void> loadProperties(String uid);

  /// Set and persist the active property
  Future<void> setActiveProperty(PropertyModel property);

  /// Read persisted property ID from SharedPreferences
  Future<void> restoreActiveProperty(String uid);

  /// Create a new property (max 5 check)
  Future<PropertyModel?> createProperty({required String uid, required String name});

  /// Rename property
  Future<void> renameProperty({required PropertyModel property, required String newName});

  /// Delete a non-default property; switches to default if active was deleted
  Future<void> deleteProperty({required String uid, required PropertyModel property});
}
```

**Loading Sequence (app start):**
```
1. PropertyProvider.loadProperties(uid):
   a. _properties = await PropertyService.getProperties(uid)
   b. If _properties.isEmpty → prompt user to create first property
   c. savedId = SharedPreferences.getString('activePropertyId')
   d. _activeProperty = _properties.firstWhere(id == savedId)
       ?? _properties.firstWhere(isDefault == true)
       ?? _properties.first
   e. notifyListeners()
```


#### PropertySelector Widget (`lib/widgets/property_selector.dart`)
```dart
class PropertySelector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<PropertyProvider>(
      builder: (context, propertyProvider, _) {
        if (propertyProvider.properties.length <= 1) {
          // Show just the property name as a non-interactive label
          return Text(propertyProvider.activeProperty?.name ?? '');
        }
        // Show a DropdownButton listing all properties
        return DropdownButton<PropertyModel>(
          value: propertyProvider.activeProperty,
          items: propertyProvider.properties.map(/* ... */).toList(),
          onChanged: (prop) => propertyProvider.setActiveProperty(prop!),
        );
      },
    );
  }
}
```

Wrapped in `RepaintBoundary` in DashboardScreen to isolate repaints during property switching.

#### PropertiesScreen (`lib/Screens/properties/properties_screen.dart`)
```
AppBar: "My Properties" + FAB(+)
Body:
  ├─ If loading: CircularProgressIndicator
  └─ ListView of PropertyListTile
      ├─ Leading: house icon (+ default badge if isDefault)
      ├─ Title: property.name
      ├─ Subtitle: createdAt, "Default" label
      └─ Trailing: MoreVertButton → (Edit / Set as Default / Delete)
```

Max 5 properties: FAB is disabled when `properties.length >= 5`, showing tooltip "You have reached the maximum of 5 properties."

#### PropertyFormScreen (`lib/Screens/properties/property_form_screen.dart`)
```
AppBar: "New Property" / "Edit Property"
Form:
  ├─ TextFormField: Property Name (max 40 chars, required)
  └─ ElevatedButton: Save
```

---

## Data Models

### Complete Firestore Schema

#### Sprint 4 Final Schema (new)
```
users/{uid}
  ├── profile (existing document)
  ├── migration_status/
  │   └── sprint4: { completed: bool, completedAt: Timestamp }
  ├── properties/{propertyId}
  │   ├── name: String
  │   ├── uid: String
  │   ├── isDefault: bool
  │   └── createdAt: Timestamp
  │   ├── meter_readings/{readingId}
  │   │   ├── uid: String
  │   │   ├── meterType: 'electric' | 'water'
  │   │   ├── reading: double
  │   │   ├── previousReading: double
  │   │   ├── consumption: double
  │   │   ├── rate: double
  │   │   ├── estimatedBill: double
  │   │   ├── source: 'manual' | 'ocr'
  │   │   ├── isReset: bool
  │   │   ├── resetReason: String?
  │   │   └── createdAt: Timestamp
  │   ├── budgets/{YYYY-MM}
  │   │   ├── uid: String
  │   │   ├── electricBudget: double
  │   │   ├── waterBudget: double
  │   │   ├── month: String (YYYY-MM)
  │   │   ├── createdAt: Timestamp
  │   │   └── updatedAt: Timestamp
  │   └── budget_history/{historyId}
  │       ├── uid: String
  │       ├── meterType: String
  │       ├── thresholdPercent: int
  │       ├── budgetAmount: double
  │       ├── spendingAtTrigger: double
  │       ├── month: String
  │       └── triggeredAt: Timestamp
  └── reminders/{reminderId}
      ├── uid: String
      ├── propertyId: String
      ├── meterType: 'electric' | 'water'
      ├── dueDay: int (1–28)
      ├── advanceDays: int (1 | 3 | 5 | 7)
      ├── nextReminderDate: Timestamp
      └── createdAt: Timestamp
```

#### Sprint 1-3 Schema (old — to be migrated)
```
users/{uid}
  ├── meter_readings/{readingId}   (→ migrated to properties/homeId/meter_readings/)
  ├── budgets/{YYYY-MM}            (→ migrated to properties/homeId/budgets/)
  └── budget_history/{historyId}  (→ migrated to properties/homeId/budget_history/)
```

### Data Migration Strategy

**Migration Service:** `lib/services/migration_service.dart`

```dart
class MigrationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Entry point called on every app launch.
  /// Checks if sprint4 migration has been completed; if not, runs it.
  Future<void> checkAndMigrate(String uid) async {
    final statusDoc = await _firestore
        .collection('users').doc(uid)
        .collection('migration_status').doc('sprint4')
        .get();

    if (statusDoc.data()?['completed'] == true) return;

    await _runSprint4Migration(uid);
  }

  Future<void> _runSprint4Migration(String uid) async {
    // Step 1: Check if properties sub-collection already exists
    final existingProps = await _firestore
        .collection('users').doc(uid)
        .collection('properties').limit(1).get();

    if (existingProps.docs.isNotEmpty) {
      // Properties already exist — mark migration complete
      await _markComplete(uid);
      return;
    }

    // Step 2: Read all existing meter_readings
    final readings = await _firestore
        .collection('users').doc(uid)
        .collection('meter_readings').get();

    // Step 3: Read all existing budgets
    final budgets = await _firestore
        .collection('users').doc(uid)
        .collection('budgets').get();

    // Step 4: Read all existing budget_history
    final history = await _firestore
        .collection('users').doc(uid)
        .collection('budget_history').get();

    // Step 5: Create default "Home" property
    final propRef = _firestore
        .collection('users').doc(uid)
        .collection('properties').doc();

    final WriteBatch batch = _firestore.batch();
    batch.set(propRef, {
      'uid': uid,
      'name': 'Home',
      'isDefault': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Step 6: Copy documents in batches of 499 (leave 1 slot for property create)
    for (final doc in readings.docs) {
      final newRef = propRef.collection('meter_readings').doc(doc.id);
      batch.set(newRef, doc.data());
    }
    for (final doc in budgets.docs) {
      final newRef = propRef.collection('budgets').doc(doc.id);
      batch.set(newRef, doc.data());
    }
    for (final doc in history.docs) {
      final newRef = propRef.collection('budget_history').doc(doc.id);
      batch.set(newRef, doc.data());
    }

    await batch.commit();

    // Step 7: Mark migration complete
    await _markComplete(uid);
    // Note: Old collections are left in place as read-only backups.
    // They can be deleted manually from the Firebase console.
  }

  Future<void> _markComplete(String uid) async {
    await _firestore
        .collection('users').doc(uid)
        .collection('migration_status').doc('sprint4')
        .set({ 'completed': true, 'completedAt': FieldValue.serverTimestamp() });
  }
}
```

**Important Notes:**
- The migration copies data; it does **not** delete the old collections. Old data remains as a backup.
- If the batch exceeds 500 operations (rare for typical users), the service should chunk writes into multiple batches.
- The `migration_status/sprint4` document acts as an idempotency token — the migration never runs twice.
- If the migration fails partway, the `sprint4` status doc is never written, so it re-runs on the next launch.

### Updated Service Interfaces

#### MeterService — updated signatures
All methods gain a required `propertyId` parameter. The Firestore path changes from:
- `users/{uid}/meter_readings/` → `users/{uid}/properties/{propertyId}/meter_readings/`

```dart
// Before (Sprint 1-3)
Future<MeterReadingModel?> getLatestReading({required String uid, required String meterType})

// After (Sprint 4)
Future<MeterReadingModel?> getLatestReading({
  required String uid,
  required String propertyId,    // NEW
  required String meterType,
})
```

All other `MeterService` methods (`getAllReadings`, `getMonthlyEstimatedBill`, `saveManualReading`, `resetAllReadings`, `getPreviousReadingBeforeToday`) get the same `propertyId` parameter added.

#### BudgetService — updated signatures
All methods gain a required `propertyId` parameter. The Firestore path changes from:
- `users/{uid}/budgets/` → `users/{uid}/properties/{propertyId}/budgets/`
- `users/{uid}/budget_history/` → `users/{uid}/properties/{propertyId}/budget_history/`

#### BudgetProvider — updated to use PropertyProvider
`BudgetProvider.loadBudgetData` gains a `propertyId` parameter. It reads `propertyId` from the `PropertyProvider`:
```dart
// In DashboardScreen:
final propertyId = context.read<PropertyProvider>().activeProperty?.id ?? '';
context.read<BudgetProvider>().loadBudgetData(uid, propertyId);
```


---

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system — essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

PBT is appropriate for this sprint because:
- We are building pure business logic (tip selection, reminder scheduling, property validation)
- We have universal invariants (date calculations, data validation rules)
- Input space is large (arbitrary dates, property names, reminder configurations)

PBT is **not** used for infrastructure interactions (Firestore reads/writes, notification dispatch) — those are covered by integration tests with mocks.

### Property 1: Tip grouping preserves all tips

*For any* list of tips, grouping by category should produce a map where every tip appears exactly once, and each tip is in the correct category bucket.

**Validates: Requirements 1.2**

### Property 2: Short descriptions never exceed 120 characters

*For any* tip in the static tips library, `tip.shortDescription.length` shall be at most 120 characters.

**Validates: Requirements 1.3**

### Property 3: Daily tip selection is deterministic

*For any* non-empty tips list and any date, calling `getTipOfDay(date, tips)` twice with the same arguments returns the same tip.

**Validates: Requirements 2.1, 2.5**

### Property 4: Consecutive days produce different tips

*For any* tips list of length > 1 and any date, `getTipOfDay(date, tips)` returns a different tip than `getTipOfDay(date + 1 day, tips)` as long as the tips list has more than one element.

**Validates: Requirements 2.2**

### Property 5: Truncated descriptions never exceed maximum length

*For any* string and any positive integer `maxLength`, `truncateDescription(text, maxLength).length` is at most `maxLength`.

**Validates: Requirements 2.3**

### Property 6: Recommendation engine selects correct utility type

*For any* pair of (electricReadings, waterReadings) where both have at least 1 month of data, the utility type selected by the recommendation engine matches whichever has higher average monthly consumption, with electric as the default on tie.

**Validates: Requirements 3.1**

### Property 7: Recommendations return at most 3 tips

*For any* valid consumption data input, `getRecommendations()` returns a list of length between 0 and 3 (inclusive).

**Validates: Requirements 3.2**

### Property 8: Due date validation rejects out-of-range values

*For any* integer outside the range [1, 28], `ReminderService.isValidDueDay(day)` returns false; for any integer in [1, 28], it returns true.

**Validates: Requirements 4.2, 4.6**

### Property 9: Reminder date calculation is correct

*For any* triple (dueDay in [1,28], advanceDays in [1,3,5,7], today), the computed next reminder date `computeNextReminderDate(dueDay, advanceDays, today)` fires at 08:00, is strictly after today, and lands on day `(dueDay - advanceDays)` of some future month.

**Validates: Requirements 4.4**

### Property 10: Property name validation enforces constraints

*For any* string `name`, `PropertyService.isValidPropertyName(name)` returns true if and only if `name.trim().isNotEmpty` and `name.trim().length <= 40`.

**Validates: Requirements 7.2, 10.1**

### Property 11: Property switching updates active property

*For any* list of properties and any valid property `p` in that list, after `PropertyProvider.setActiveProperty(p)`, `PropertyProvider.activeProperty` equals `p`.

**Validates: Requirements 8.2**

### Property 12: Active property persistence round-trip

*For any* valid propertyId string, after calling `PropertyProvider.setActiveProperty(property)`, reading `SharedPreferences.getString('activePropertyId')` returns the same `property.id`.

**Validates: Requirements 8.4**

### Property 13: Meter service constructs correct per-property path

*For any* (uid, propertyId) pair, `MeterService.collectionPath(uid, propertyId)` equals `"users/$uid/properties/$propertyId/meter_readings"`.

**Validates: Requirements 9.1**

### Property 14: Budget service constructs correct per-property path

*For any* (uid, propertyId) pair, `BudgetService.collectionPath(uid, propertyId)` equals `"users/$uid/properties/$propertyId/budgets"`.

**Validates: Requirements 9.2**

### Property 15: Budget provider caches loaded data

*For any* (uid, propertyId), after `BudgetProvider.loadBudgetData(uid, propertyId)` completes, reading `BudgetProvider.currentBudget` again without triggering a Firestore re-fetch returns the same `BudgetModel` instance from the in-memory cache.

**Validates: Requirements 12.4**

---

## Error Handling

### Tips Feature
- **Empty tips list**: Display fallback message "Check back soon for saving tips."
- **Recommendations fetch failure**: Log error via `LoggingService`, display general tips list without personalized recommendations. Show non-blocking error banner: "Could not load personalized recommendations."

### Payment Reminder System
- **Invalid due date (29–31)**: Block save, show validation message: "Please choose a due date between 1 and 28 to ensure reminders fire every month."
- **Notification permission denied**: Display prompt with explanation and button to open system settings. If permission granted later, reminders auto-schedule on next app launch.
- **Scheduling failure**: Log error, show SnackBar: "Failed to schedule reminder. Please try again."
- **Firestore write failure**: Catch error, display SnackBar: "Failed to save reminder. Check your connection."

### Multiple Meter Management
- **5-property limit reached**: Disable FAB, show tooltip: "You have reached the maximum of 5 properties."
- **Property name validation**: Show inline error in form: "Property name must be 1–40 characters."
- **Delete default property attempt**: Show dialog: "You cannot delete your default property. Set another property as default first."
- **Property switch while loading**: Show loading indicator on Dashboard, disable property selector until new data is loaded.
- **Migration failure mid-way**: Log error, migration status doc is not written, so migration re-runs on next launch. Old data remains intact as backup.

### Localization
- **Missing translation key**: Flutter's `gen-l10n` falls back to English. Log warning via `LoggingService`.
- **Locale not supported**: Default to English for any locale other than `fil`.

### Performance
- **Firestore read timeout (> 10 seconds)**: Allow operation to complete if it finishes at exactly 10 seconds; forcibly terminate if > 10s. Display error: "Request timed out. Please try again."
- **Frame drop detection**: Wrap expensive widgets (`fl_chart` charts, property selector) in `RepaintBoundary` to isolate repaints.

---

## Testing Strategy

### Unit Tests

**TipsService:**
- Property 1: Grouping by category preserves all tips
- Property 2: Short descriptions never exceed 120 chars (test all tips in `TipsData.allTips`)
- Property 3: `getTipOfDay` is deterministic (100 random dates, call twice, assert equal results)
- Property 4: Consecutive days produce different tips (100 random dates with tips.length > 1)
- Property 5: `truncateDescription` never exceeds maxLength (100 random strings)
- Property 6: Recommendation engine selects correct utility (generate random reading sets)
- Property 7: Recommendations return 0–3 tips (100 random reading sets)

**ReminderService:**
- Property 8: `isValidDueDay` validates [1,28] (test 0, 1, 15, 28, 29, 31, 100)
- Property 9: `computeNextReminderDate` correctness (100 random (dueDay, advanceDays, today) triples)

**PropertyService:**
- Property 10: `isValidPropertyName` validation (100 random strings, edge cases: "", "a", 40-char, 41-char)

**PropertyProvider:**
- Property 11: `setActiveProperty` updates state correctly (mock list of properties)
- Property 12: Active property persistence round-trip (mock SharedPreferences)

**MeterService & BudgetService:**
- Property 13: Meter path construction (10 random (uid, propertyId) pairs)
- Property 14: Budget path construction (10 random (uid, propertyId) pairs)

**BudgetProvider:**
- Property 15: In-memory caching (mock Firestore to verify only 1 read per session)

**Existing unit tests (Sprint 3):**
- `computeNewThresholds` function (already exists — no changes needed)

### Widget Tests

**TipsScreen:**
- Renders all tips grouped by category
- Tapping a tip navigates to detail view
- Empty state displays fallback message

**DailyTipCard:**
- Displays tip of the day for current date
- Empty tips list shows fallback message
- Tapping card navigates to TipsScreen

**RemindersScreen:**
- Displays list of reminders for active property
- Empty state shows "No reminders set"
- Delete button shows confirmation dialog

**ReminderFormScreen:**
- Form validation rejects due dates outside [1,28]
- Save button disabled until form is valid
- Pre-populates fields when editing existing reminder

**PropertiesScreen:**
- Displays list of properties
- FAB disabled when 5 properties exist
- Delete confirmation dialog appears on delete
- Default badge shown on default property

**PropertySelector:**
- Shows dropdown when > 1 property exists
- Shows plain text label when only 1 property
- Switching property triggers Dashboard reload

**DashboardScreen (updated):**
- PropertySelector widget rendered in header
- DailyTipCard widget rendered below budget status
- Switching property updates all meter/budget data

### Integration Tests

**Data Migration:**
- Mock existing Sprint 1-3 data (meter_readings, budgets, budget_history)
- Run `MigrationService.checkAndMigrate(uid)`
- Assert new `properties/homeId/` structure exists
- Assert old data copied correctly
- Assert `migration_status/sprint4` document written
- Run migration again → assert no duplicate operations

**Notification Scheduling:**
- Mock `FlutterLocalNotificationsPlugin`
- Create reminder → assert `zonedSchedule` called with correct parameters
- Delete reminder → assert `cancel` called with correct notification ID
- App restart simulation → assert `rescheduleAllReminders` re-schedules active reminders

**Property CRUD:**
- Create property → assert Firestore document written
- Rename property → assert name updated in Firestore
- Delete property → assert document and sub-collections deleted
- Switch property → assert SharedPreferences updated

**Multi-property Data Isolation:**
- Create 2 properties
- Add meter reading to property A → switch to property B → assert reading not visible
- Set budget on property B → switch to property A → assert budget is different

**Localization:**
- Set device locale to `fil` → assert key strings display in Filipino
- Set device locale to `en` → assert key strings display in English
- Deliberately missing key → assert fallback to English without crash


### End-to-End Test Scenarios

**Scenario 1: Complete new user flow**
```
1. New user signs up
2. Migration runs → default "Home" property created (empty data)
3. User adds electric meter reading
4. User sets monthly budget
5. User creates payment reminder
6. User views today's saving tip on Dashboard
7. User switches language to Filipino → all strings update
```

**Scenario 2: Existing user migration**
```
1. Existing user (has Sprint 1-3 data) opens app
2. Migration runs automatically
3. User sees "Home" property as active
4. User views history → sees all old readings under "Home"
5. User creates new property "Office"
6. User switches to "Office" → sees empty data
7. User adds readings to "Office"
8. User switches back to "Home" → sees original data
```

**Scenario 3: Payment reminder lifecycle**
```
1. User creates reminder: Electric, due day 15, remind 3 days before
2. Today is Jan 10 → notification scheduled for Jan 12 at 08:00
3. Jan 12 at 08:00 → notification fires
4. User taps notification → app opens to Dashboard
5. User edits reminder → due day changes to 20
6. Old notification cancelled, new one scheduled for Jan 17
7. User deletes reminder → notification cancelled immediately
```

### Property-Based Test Configuration

**Library:** Use `fast_check` for Flutter/Dart (or write custom generators if `fast_check` is unavailable).

**Generators needed:**
- `arbDate()`: arbitrary DateTime
- `arbTipList(minLength: int, maxLength: int)`: list of TipModel
- `arbPropertyName()`: string 0–50 chars (test edge cases at 40)
- `arbDueDay()`: int 0–31 (test edge cases around [1,28])
- `arbMeterReadings()`: list of MeterReadingModel

**Test runs:** Each property test must run at least 100 iterations.

**Tagging format:** Each test is tagged with a comment:
```dart
// Feature: sprint-4-final, Property 3: Daily tip selection is deterministic
test('Daily tip selection is deterministic', () { /* ... */ });
```

---

## Deployment & Optimization

### Localization Setup

**Step 1: Add dependencies to `pubspec.yaml`:**
```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  intl: ^0.18.1  # already present
  shared_preferences: ^2.2.0

flutter:
  generate: true  # enables gen-l10n
```

**Step 2: Create ARB files:**
- `lib/l10n/app_en.arb` (English — canonical source)
- `lib/l10n/app_fil.arb` (Filipino — translations)

**Example `app_en.arb`:**
```json
{
  "@@locale": "en",
  "appTitle": "BantayBill",
  "dashboard": "Dashboard",
  "electricLabel": "Electric",
  "waterLabel": "Water",
  "addReading": "Add Reading",
  "savingTips": "Saving Tips",
  "reminders": "Reminders",
  "properties": "Properties",
  "budget": "Budget"
}
```

**Example `app_fil.arb`:**
```json
{
  "@@locale": "fil",
  "appTitle": "BantayBill",
  "dashboard": "Dashboard",
  "electricLabel": "Kuryente",
  "waterLabel": "Tubig",
  "addReading": "Magdagdag ng Pagbasa",
  "savingTips": "Mga Tip sa Pagtitipid",
  "reminders": "Mga Paalala",
  "properties": "Mga Ari-arian",
  "budget": "Badyet"
}
```

**Step 3: Generate localization classes:**
Run `flutter gen-l10n` to generate `AppLocalizations` class. This runs automatically during `flutter build`.

**Step 4: Update `main.dart`:**
```dart
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const [
    Locale('en'),  // English
    Locale('fil'), // Filipino
  ],
  onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
  // ...
)
```

**Step 5: Replace hardcoded strings:**
```dart
// Before
Text('Dashboard')

// After
Text(AppLocalizations.of(context)!.dashboard)
```

All user-visible strings in the following files must be localized:
- DashboardScreen
- TipsScreen, RemindersScreen, PropertiesScreen
- BudgetSetupScreen, ManualMeterInputScreen, HistoryScreen
- All form screens, dialogs, SnackBars

**Currency formatting:** Use `intl.NumberFormat.currency(locale: 'en_PH', symbol: '₱')` for both locales.

### Performance Optimization

**1. RepaintBoundary for expensive widgets:**
```dart
// DashboardScreen
RepaintBoundary(
  child: PropertySelector(),
)

RepaintBoundary(
  child: BudgetStatusCard(...),
)

// HistoryScreen
RepaintBoundary(
  child: LineChart(...),  // fl_chart
)
```

**2. Const constructors:**
- Review all widgets for opportunities to use `const` keyword
- Particularly useful for icon buttons, text styles, padding values

**3. Provider caching (already implemented):**
- `BudgetProvider` caches `currentBudget` in memory
- `PropertyProvider` caches `properties` list
- No redundant Firestore reads within a session

**4. Lazy loading for tips:**
- TipsData is loaded once on first access
- Recommendation engine only runs when TipsScreen is opened

**5. Async operations off UI thread:**
- All Firestore calls use `await` outside `build()` methods
- Use `FutureBuilder` or `Consumer` for reactive updates

### Release APK Preparation

**Step 1: Create keystore (one-time):**
```bash
keytool -genkey -v -keystore bantaybill-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias bantaybill
```

Store keystore in project root, add to `.gitignore`.

**Step 2: Create `android/key.properties`:**
```
storePassword=<password>
keyPassword=<password>
keyAlias=bantaybill
storeFile=../bantaybill-release.jks
```

Add `key.properties` to `.gitignore`.

**Step 3: Update `android/app/build.gradle`:**
```gradle
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    compileSdk 34
    defaultConfig {
        applicationId "com.example.bantay_bill"
        minSdk 22
        targetSdk 34
        versionCode 1
        versionName "1.0.0"
    }

    signingConfigs {
       release {
           keyAlias keystoreProperties['keyAlias']
           keyPassword keystoreProperties['keyPassword']
           storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
           storePassword keystoreProperties['storePassword']
       }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
}
```

**Step 4: Update `AndroidManifest.xml` permissions:**
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
    <!-- ... -->
</manifest>
```

**Step 5: Disable debug banner in `main.dart`:**
```dart
MaterialApp(
  debugShowCheckedModeBanner: false,
  // ...
)
```

**Step 6: Update version in `pubspec.yaml`:**
```yaml
version: 1.0.0+1
```

**Step 7: Build release APK:**
```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

### Play Store Assets

**Screenshots (1080×1920 px, portrait):**
1. Dashboard with property selector, daily tip, budget status
2. Tips Screen with personalized recommendations
3. Reminders Screen with active reminders
4. Properties Screen showing multiple properties
5. History Screen with consumption chart
6. Budget Setup Screen

**Feature Graphic (1024×500 px):**
- BantayBill logo + tagline: "Smart Utility Monitoring for Filipino Homes"
- Visual: meter icon + chart icon + peso sign

**Short Description (80 chars max):**
- EN: "Track electric & water bills with OCR scanning, budgets, and smart tips."
- FIL: "Subaybayan ang kuryente at tubig gamit ang OCR, badyet, at tips."

**Full Description (4000 chars max):**
- EN: Describe all features (meter scanning, manual input, budgets, threshold alerts, saving tips, payment reminders, multiple properties, bilingual support)
- FIL: Same content translated to Filipino

**Permission Justifications:**
- `INTERNET`: Required for Firebase Auth and Cloud Firestore
- `CAMERA`: OCR meter scanning
- `POST_NOTIFICATIONS`: Budget alerts and payment reminders
- `RECEIVE_BOOT_COMPLETED`: Reschedule reminders after device restart
- `SCHEDULE_EXACT_ALARM`: Accurate reminder scheduling at 08:00

---

## UI Wireframes

### Dashboard Screen (Updated)
```
┌─────────────────────────────────────────┐
│ ☰  Dashboard                    👤      │ AppBar
├─────────────────────────────────────────┤
│ [PropertySelector: Home ▼]              │ New in Sprint 4
├─────────────────────────────────────────┤
│ This Month                              │
│ ┌─────────────────────────────────────┐ │
│ │ 💡 Monthly Total                    │ │
│ │ ₱1,234.50                           │ │
│ └─────────────────────────────────────┘ │
│ ┌──────────────┐ ┌──────────────┐      │
│ │ ⚡ Electric  │ │ 💧 Water     │      │
│ │ 123 kWh     │ │ 12 m³        │      │
│ │ ₱987.00     │ │ ₱247.50      │      │
│ └──────────────┘ └──────────────┘      │
├─────────────────────────────────────────┤
│ Budget Status                           │
│ ┌─────────────────────────────────────┐ │
│ │ ⚠️ Electric budget 90% reached!     │ │
│ └─────────────────────────────────────┘ │
│ ┌──────────────┐ ┌──────────────┐      │
│ │ ⚡ Electric  │ │ 💧 Water     │      │
│ │ ₱987/₱1000  │ │ ₱247/₱500    │      │
│ │ [████████░]│ │ [████░░░░░]  │      │
│ └──────────────┘ └──────────────┘      │
├─────────────────────────────────────────┤
│ 💡 Today's Tip                          │ New in Sprint 4
│ ┌─────────────────────────────────────┐ │
│ │ Unplug idle devices                 │ │
│ │ Electronics consume power even...   │ │
│ │                           Tap ›     │ │
│ └─────────────────────────────────────┘ │
├─────────────────────────────────────────┤
│ Add Meter Reading                       │
│ ┌──────────────┐ ┌──────────────┐      │
│ │ ⚡ Electric  │ │ 💧 Water     │      │
│ │ Manual input│ │ Manual input │      │
│ └──────────────┘ └──────────────┘      │
│ ┌──────────────┐ ┌──────────────┐      │
│ │ 📷 Scan Elec│ │ 📷 Scan Water│      │
│ └──────────────┘ └──────────────┘      │
└─────────────────────────────────────────┘
│ 🏠  📊  ➕  💰  ⚙️                       │ Bottom Nav
└─────────────────────────────────────────┘
```


### Tips Screen
```
┌─────────────────────────────────────────┐
│ ←  Saving Tips                          │ AppBar
├─────────────────────────────────────────┤
│ 🎯 Based on Your Usage                  │ Recommendations section
│ ┌─────────────────────────────────────┐ │
│ │ ⚡ [Electric Tip 1]                 │ │ Highlighted card
│ │ Short description...                 │ │
│ │ ELECTRIC                            │ │
│ └─────────────────────────────────────┘ │
│ ┌─────────────────────────────────────┐ │
│ │ ⚡ [Electric Tip 2]                 │ │
│ └─────────────────────────────────────┘ │
│ ┌─────────────────────────────────────┐ │
│ │ ⚡ [Electric Tip 3]                 │ │
│ └─────────────────────────────────────┘ │
├─────────────────────────────────────────┤
│ ─────────── All Tips ───────────       │
│ Electric                                │ Category header
│ ┌─────────────────────────────────────┐ │
│ │ [Tip Title]          ELECTRIC      │ │
│ │ Short description (max 120 chars)   │ │
│ └─────────────────────────────────────┘ │
│ [more electric tips...]                 │
│ Water                                   │ Category header
│ ┌─────────────────────────────────────┐ │
│ │ [Tip Title]          WATER         │ │
│ └─────────────────────────────────────┘ │
│ [more water tips...]                    │
│ General                                 │ Category header
│ [more general tips...]                  │
└─────────────────────────────────────────┘
```

### Reminders Screen
```
┌─────────────────────────────────────────┐
│ ←  Payment Reminders              [+]   │
├─────────────────────────────────────────┤
│ ┌─────────────────────────────────────┐ │
│ │ ⚡  Electric Bill                  ✏│ │
│ │     Due: day 15 · Remind 3 days    🗑│ │
│ │     Next: Jan 12, 2025             │ │
│ └─────────────────────────────────────┘ │
│ ┌─────────────────────────────────────┐ │
│ │ 💧  Water Bill                     ✏│ │
│ │     Due: day 20 · Remind 7 days    🗑│ │
│ │     Next: Jan 13, 2025             │ │
│ └─────────────────────────────────────┘ │
└─────────────────────────────────────────┘
```

### Properties Screen
```
┌─────────────────────────────────────────┐
│ ←  My Properties                  [+]   │
├─────────────────────────────────────────┤
│ ┌─────────────────────────────────────┐ │
│ │ 🏠  Home                        ⋮  │ │
│ │     Created Jan 1, 2025 · DEFAULT  │ │
│ └─────────────────────────────────────┘ │
│ ┌─────────────────────────────────────┐ │
│ │ 🏢  Office                      ⋮  │ │
│ │     Created Feb 1, 2025            │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ [+ Add Property]  (disabled when 5)     │
└─────────────────────────────────────────┘
```

---

## New Files Summary

| File | Type | Purpose |
|------|------|---------|
| `lib/Models/tip_model.dart` | Data model | TipModel data class |
| `lib/Models/reminder_model.dart` | Data model | ReminderModel data class |
| `lib/Models/property_model.dart` | Data model | PropertyModel data class |
| `lib/data/tips_data.dart` | Static data | 20+ bundled tips |
| `lib/services/tips_service.dart` | Service | Tip loading, recommendation engine, selection |
| `lib/services/reminder_service.dart` | Service | Reminder CRUD + notification scheduling |
| `lib/services/property_service.dart` | Service | Property CRUD on Firestore |
| `lib/services/migration_service.dart` | Service | One-time Sprint 1-3 → Sprint 4 data migration |
| `lib/Providers/property_provider.dart` | Provider | Active property state + SharedPreferences |
| `lib/Screens/tips/tips_screen.dart` | Screen | Full tips library + recommendations |
| `lib/Screens/reminders/reminders_screen.dart` | Screen | List of active reminders |
| `lib/Screens/reminders/reminder_form_screen.dart` | Screen | Create/edit reminder form |
| `lib/Screens/properties/properties_screen.dart` | Screen | Property management list |
| `lib/Screens/properties/property_form_screen.dart` | Screen | Create/edit property form |
| `lib/widgets/daily_tip_card.dart` | Widget | Daily tip card for Dashboard |
| `lib/widgets/property_selector.dart` | Widget | Property dropdown for Dashboard |
| `lib/l10n/app_en.arb` | Localization | English strings |
| `lib/l10n/app_fil.arb` | Localization | Filipino strings |

## Updated Files Summary

| File | Changes |
|------|---------|
| `lib/main.dart` | Add PropertyProvider, flutter_localizations, localization delegates |
| `lib/services/meter_service.dart` | Add `propertyId` parameter to all methods |
| `lib/services/budget_service.dart` | Add `propertyId` parameter to all methods |
| `lib/Providers/budget_provider.dart` | Add `propertyId` parameter, read from PropertyProvider |
| `lib/Screens/home/dashboard_screen.dart` | Add PropertySelector, DailyTipCard, wire up PropertyProvider |
| `android/app/src/main/AndroidManifest.xml` | Add INTERNET, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, SCHEDULE_EXACT_ALARM |
| `android/app/build.gradle` | Set minSdk 22, targetSdk 34, configure release signing |
| `pubspec.yaml` | Add flutter_localizations, shared_preferences, generate: true |

## Required Firestore Indexes (manual setup)

The following composite indexes must be created in the Firebase console:

1. **Collection:** `properties/{propertyId}/meter_readings`
   - Fields: `meterType ASC`, `createdAt DESC`

2. **Collection:** `properties/{propertyId}/meter_readings`
   - Fields: `meterType ASC`, `createdAt ASC`

3. **Collection:** `properties/{propertyId}/budgets`
   - Fields: `uid ASC`, `month DESC`

4. **Collection:** `reminders`
   - Fields: `uid ASC`, `propertyId ASC`, `meterType ASC`

## Required Security Rules (manual update in Firebase console)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can only read/write their own data
    match /users/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
      
      match /properties/{propertyId} {
        allow read, write: if request.auth != null && request.auth.uid == uid;
        
        match /meter_readings/{readingId} {
          allow read, write: if request.auth != null && request.auth.uid == uid;
        }
        
        match /budgets/{month} {
          allow read, write: if request.auth != null && request.auth.uid == uid;
        }
        
        match /budget_history/{historyId} {
          allow read, write: if request.auth != null && request.auth.uid == uid;
        }
      }
      
      match /reminders/{reminderId} {
        allow read, write: if request.auth != null && request.auth.uid == uid;
      }
      
      match /migration_status/{document} {
        allow read, write: if request.auth != null && request.auth.uid == uid;
      }
    }
    
    match /utility_rates/{type} {
      allow read: if request.auth != null;
      allow write: if false; // Admin only via console
    }
  }
}
```

These security rules changes must be applied manually in the Firebase console before releasing Sprint 4.
