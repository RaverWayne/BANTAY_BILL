# Implementation Plan: BantayBill Sprint 4 Final

## Overview

This plan implements four feature areas on top of the existing Flutter + Firebase Auth +
Cloud Firestore + Provider stack: Energy/Water Saving Tips, Payment Reminder System,
Multiple Meter Management (breaking schema change), and Deployment & Optimization.
The ordering follows strict dependency rules: models → services → providers → widgets →
screens → wiring, with data migration completed before any property-scoped feature.

## Tasks

- [x] 1. Phase 1 — Dependencies & Project Setup
  - [x] 1.1 Add `shared_preferences` and `flutter_localizations` to pubspec.yaml; set `generate: true`
    - In `pubspec.yaml`, add under `dependencies`:
      ```yaml
      flutter_localizations:
        sdk: flutter
      shared_preferences: ^2.2.3
      ```
    - Under the `flutter:` section add `generate: true`
    - Run: `flutter pub get`
    - _Requirements: 8.4, 11.2_

  - [x] 1.2 Create `lib/l10n/app_en.arb` with all required English string keys
    - Create file `lib/l10n/app_en.arb`
    - Include keys for every user-visible string in: Dashboard, TipsScreen,
      RemindersScreen, PropertiesScreen, BudgetSetupScreen, ManualMeterInputScreen,
      HistoryScreen, ProfileScreen, and all form screens/dialogs
    - Minimum keys required by design: `appTitle`, `dashboard`, `electricLabel`,
      `waterLabel`, `addReading`, `savingTips`, `reminders`, `properties`, `budget`,
      `todaysTip`, `basedOnYourUsage`, `noRemindersSet`, `paymentRemindersDue`,
      `myProperties`, `noProperties`, `maxPropertiesReached`, `setUpBudget`,
      `checkBackSoon`, `addMoreReadings`, `requestTimedOut`
    - _Requirements: 11.1, 11.2, 11.5_

  - [x] 1.3 Create `lib/l10n/app_fil.arb` with all Filipino translations
    - Create file `lib/l10n/app_fil.arb`
    - Include the same keys as `app_en.arb` with Filipino translations
    - All keys from `app_en.arb` must be present; missing keys fall back to English (Req 11.6)
    - Sample translations from design: `electricLabel`→`"Kuryente"`,
      `waterLabel`→`"Tubig"`, `savingTips`→`"Mga Tip sa Pagtitipid"`,
      `reminders`→`"Mga Paalala"`, `properties`→`"Mga Ari-arian"`, `budget`→`"Badyet"`
    - _Requirements: 11.1, 11.3, 11.6_

  - [x] 1.4 Update `android/app/src/main/AndroidManifest.xml` with all required permissions
    - Add inside `<manifest>` before `<application>`:
      ```xml
      <uses-permission android:name="android.permission.INTERNET" />
      <uses-permission android:name="android.permission.CAMERA" />
      <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
      <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
      <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
      ```
    - Add `RECEIVE_BOOT_COMPLETED` intent filter to MainActivity or a dedicated
      `BroadcastReceiver` entry for reminder rescheduling on device restart (Req 5.6)
    - _Requirements: 5.4, 5.6, 14.3, 15.5_

- [ ] 2. Phase 2 — Data Migration (Breaking Schema Change)
  - [x] 2.1 Create `lib/services/migration_service.dart` — MigrationService
    - Implement `checkAndMigrate(String uid)`: reads
      `users/{uid}/migration_status/sprint4`; returns early if
      `completed == true`
    - Implement `_runSprint4Migration(String uid)`:
      1. Check if `users/{uid}/properties` sub-collection already has docs → if
         yes, call `_markComplete` and return
      2. Read all docs from `users/{uid}/meter_readings`, `budgets`,
         `budget_history`
      3. Create default "Home" property doc under `users/{uid}/properties/{newId}`
         with fields: `uid`, `name: 'Home'`, `isDefault: true`,
         `createdAt: FieldValue.serverTimestamp()`
      4. Batch-copy all docs to the new property's sub-collections (max 499 ops
         per batch; chunk if necessary)
      5. Call `_markComplete(uid)` — writes `completed: true, completedAt`
    - Old collections are **not deleted**; they remain as read-only backups
    - _Requirements: 9.1, 9.2_

  - [ ] 2.2 ⚠️ USER ACTION REQUIRED (Firebase Console): Update Firestore Security Rules
    - **Go to Firebase Console → Firestore Database → Rules**
    - Replace existing rules with the following:
      ```javascript
      rules_version = '2';
      service cloud.firestore {
        match /databases/{database}/documents {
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
            allow write: if false;
          }
        }
      }
      ```
    - Click **Publish**
    - _Requirements: 9.1, 9.2_

  - [x] 2.3 ⚠️ USER ACTION REQUIRED (Firebase Console): Create Required Composite Indexes
    - **Go to Firebase Console → Firestore Database → Indexes → Composite → Add Index**
    - Create the following 4 indexes:
      1. Collection group: `meter_readings` | Fields: `meterType ASC`, `createdAt DESC`
      2. Collection group: `meter_readings` | Fields: `meterType ASC`, `createdAt ASC`
      3. Collection group: `budgets` | Fields: `uid ASC`, `month DESC`
      4. Collection group: `reminders` | Fields: `uid ASC`, `propertyId ASC`,
         `meterType ASC`
    - Wait for all indexes to reach **Enabled** status before running the app
    - _Requirements: 9.1, 9.2_

- [ ] 3. Phase 3 — Tips Feature
  - [x] 3.1 Create `lib/Models/tip_model.dart` — TipModel
    - Implement immutable `TipModel` with fields: `id`, `title`,
      `shortDescription` (max 120 chars), `fullDescription`, `category`
      (`'Electric'|'Water'|'General'`), `utilityType`
      (`'electric'|'water'|'both'`)
    - Use `const` constructor
    - _Requirements: 1.3, 1.4_

  - [x] 3.2 Create `lib/data/tips_data.dart` — static TipsData
    - Implement `TipsData` class with `static final List<TipModel> allTips`
    - Include at least 20 tips: at minimum 7 electric, 7 water, remainder general
    - All `shortDescription` values must be ≤ 120 characters
    - Example categories for electric: unplug idle devices, LED lighting,
      air conditioner scheduling, inverter appliances, standby power
    - Example categories for water: fix leaks, shorter showers, efficient
      washing machine, rainwater harvesting, drip irrigation
    - _Requirements: 1.1, 1.3, 1.5_

  - [ ]* 3.3 Write property test for TipModel short descriptions (Property 2)
    - **Property 2: Short descriptions never exceed 120 characters**
    - **Validates: Requirements 1.3**
    - Iterate over all tips in `TipsData.allTips`; assert
      `tip.shortDescription.length <= 120` for every entry
    - Tag: `// Feature: sprint-4-final, Property 2`

  - [x] 3.4 Create `lib/services/tips_service.dart` — TipsService
    - Implement `getAllTips()` → `List<TipModel>` (returns `TipsData.allTips`)
    - Implement `groupTipsByCategory(List<TipModel> tips)` →
      `Map<String, List<TipModel>>`
    - Implement `getTipOfDay(DateTime date, List<TipModel> tips)` →
      `TipModel` using algorithm: `dayOfYear(date) % tips.length`
    - Implement `truncateDescription(String text, int maxLength)` → `String`
      (append `'…'` if truncated)
    - Implement `Future<List<TipModel>> getPersonalizedRecommendations({required String uid, required String propertyId})`
      — fetches last 3 months of readings via `MeterService`, computes average
      monthly consumption, returns top 3 tips for the higher-consumption utility
      (default electric on tie); returns empty list if < 1 month of data
    - All Firestore calls use `await` outside `build()` methods
    - Wrap `getPersonalizedRecommendations` in try/catch; on error log via
      `LoggingService` and return empty list
    - _Requirements: 1.2, 2.1, 2.5, 3.1, 3.2, 3.3, 3.4, 3.5_

  - [ ]* 3.5 Write property tests for TipsService (Properties 1, 3, 4, 5, 6, 7)
    - **Property 1: Tip grouping preserves all tips**
      - `groupTipsByCategory` — flattened values must equal the original list
        (same count, each tip in correct category bucket)
      - Tag: `// Feature: sprint-4-final, Property 1`
      - **Validates: Requirements 1.2**
    - **Property 3: Daily tip selection is deterministic**
      - Call `getTipOfDay(date, tips)` twice with same args; assert results equal
      - Run ≥ 100 arbitrary date inputs
      - Tag: `// Feature: sprint-4-final, Property 3`
      - **Validates: Requirements 2.1, 2.5**
    - **Property 4: Consecutive days produce different tips**
      - For any tips list with length > 1 and any date, assert
        `getTipOfDay(date, tips) != getTipOfDay(date.add(1 day), tips)`
      - Run ≥ 100 arbitrary inputs
      - Tag: `// Feature: sprint-4-final, Property 4`
      - **Validates: Requirements 2.2**
    - **Property 5: Truncated descriptions never exceed maxLength**
      - For any string and any positive `maxLength`,
        `truncateDescription(text, maxLength).length <= maxLength`
      - Run ≥ 100 arbitrary (string, int) pairs
      - Tag: `// Feature: sprint-4-final, Property 5`
      - **Validates: Requirements 2.3**
    - **Property 6: Recommendation engine selects correct utility type**
      - For reading sets where electric avg > water avg, recommendations must
        come from electric tips; vice versa for water; tie defaults to electric
      - Tag: `// Feature: sprint-4-final, Property 6`
      - **Validates: Requirements 3.1**
    - **Property 7: Recommendations return at most 3 tips**
      - For any valid consumption data, `getPersonalizedRecommendations` returns
        a list of length in `[0, 3]`
      - Tag: `// Feature: sprint-4-final, Property 7`
      - **Validates: Requirements 3.2**

  - [x] 3.6 Create `lib/widgets/daily_tip_card.dart` — DailyTipCard widget
    - Instantiate `TipsService`; call `getAllTips()` and `getTipOfDay(today, tips)`
    - Display: lightbulb icon, "Today's Tip" label, tip title (bold), truncated
      description (max 80 chars via `truncateDescription`)
    - Wrap entire card in `InkWell`; `onTap` → `Navigator.push` to `TipsScreen`
    - If `allTips.isEmpty`, render fallback `Text("Check back soon for saving tips.")`
    - Use `const` constructors wherever possible
    - _Requirements: 2.1, 2.3, 2.4, 2.6_

  - [x] 3.7 Create `lib/Screens/tips/tips_screen.dart` — TipsScreen
    - `StatefulWidget`; `initState` calls `TipsService.getPersonalizedRecommendations`
    - Layout: `SingleChildScrollView` containing:
      1. "Based on Your Usage" header + 3 highlighted recommendation cards (if
         non-empty, accent color from theme)
      2. "Add more readings…" message when < 1 month of data
      3. Divider + "All Tips" section with category group headers
         ("Electric", "Water", "General")
      4. Each tip card: title, `shortDescription`, category label chip
      5. Tapping a tip card opens detail `AlertDialog` / push route showing
         `fullDescription`
    - Empty state (zero tips): display `"Check back soon for saving tips."`
    - Recommendation fetch error: show non-blocking banner, display general list
    - _Requirements: 1.2, 1.3, 1.4, 1.6, 3.1, 3.2, 3.3, 3.4, 3.5_

- [ ] 4. Phase 4 — Payment Reminder System
  - [x] 4.1 Create `lib/Models/reminder_model.dart` — ReminderModel
    - Fields: `id`, `uid`, `propertyId`, `meterType` (`'electric'|'water'`),
      `dueDay` (1–28), `advanceDays` (1|3|5|7), `createdAt`, `nextReminderDate?`
    - Implement `toMap()` and `factory ReminderModel.fromMap(...)`
    - Firestore path: `users/{uid}/reminders/{reminderId}`
    - _Requirements: 4.2, 4.5_

  - [x] 4.2 Create `lib/services/reminder_service.dart` — ReminderService
    - Implement `static bool isValidDueDay(int dueDay)` → `dueDay >= 1 && dueDay <= 28`
    - Implement `static DateTime computeNextReminderDate({required int dueDay, required int advanceDays, required DateTime today})`
      using the algorithm from the design: `targetDay = dueDay - advanceDays`;
      if `thisMonthTarget.isAfter(today)` return it, else return next month
    - Implement `createReminder(...)`: validates `dueDay` in [1,28]; computes
      `nextReminderDate`; writes to Firestore under
      `users/{uid}/reminders/{reminderId}`; calls `_scheduleNotification`
    - Implement `updateReminder(...)`: cancels old notification, writes updated
      doc, schedules new notification within 2 seconds (Req 6.4)
    - Implement `deleteReminder(ReminderModel)`: cancels notification within 1
      second (Req 6.5), deletes Firestore doc
    - Implement `getReminders({uid, propertyId})` → `Future<List<ReminderModel>>`
    - Implement `rescheduleAllReminders(String uid)`: fetches all reminders, calls
      `_scheduleNotification` for each (called on device restart only — Req 5.6)
    - Implement `_scheduleNotification(ReminderModel)`: uses
      `flutter_local_notifications` `zonedSchedule`; notification title
      `"Bill Payment Due Soon"`, body
      `"Your {Electric|Water} bill is due in {advanceDays} day(s)."`; channel ID
      `bantaybill_budget_alerts`; notification ID =
      `reminder.id.hashCode.abs() % 100000`
    - Tap callback navigates to `DashboardScreen` via
      `@pragma('vm:entry-point')` background handler
    - If `isValidDueDay` fails, throw `ArgumentError` with message from Req 4.6
    - All Firestore/notification errors caught and logged via `LoggingService`;
      surface user-friendly SnackBar messages
    - _Requirements: 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 5.1, 5.2, 5.3, 5.4, 5.5, 5.6_

  - [ ]* 4.3 Write property tests for ReminderService (Properties 8, 9)
    - **Property 8: Due date validation rejects out-of-range values**
      - For any `int` outside `[1, 28]`, `isValidDueDay` returns `false`
      - For any `int` in `[1, 28]`, `isValidDueDay` returns `true`
      - Test edge cases: 0, 1, 15, 28, 29, 31, −1, 100
      - Tag: `// Feature: sprint-4-final, Property 8`
      - **Validates: Requirements 4.2, 4.6**
    - **Property 9: Reminder date calculation is correct**
      - For any `(dueDay ∈ [1,28], advanceDays ∈ [1,3,5,7], today)`, the result:
        fires at 08:00, is strictly after `today`, and lands on
        `(dueDay - advanceDays)` of some future month
      - Run ≥ 100 arbitrary triples
      - Tag: `// Feature: sprint-4-final, Property 9`
      - **Validates: Requirements 4.4**

  - [x] 4.4 Create `lib/Screens/reminders/reminders_screen.dart` — RemindersScreen
    - `StatefulWidget`; `initState` calls `ReminderService.getReminders` for
      `activeProperty.id`
    - AppBar: "Payment Reminders" + FAB (`+` → push `ReminderFormScreen`)
    - Loading: `CircularProgressIndicator`
    - Empty: `Text("No reminders set. Tap + to add one.")`
    - `ListView` of `ReminderListTile`:
      - Leading: `Icons.bolt` (electric) or `Icons.water_drop` (water)
      - Title: `"Electric — Due day {dueDay}"` / `"Water — Due day {dueDay}"`
      - Subtitle: `"Remind {advanceDays} days before · Next: {formatted date}"`
      - Trailing: edit `IconButton` → `ReminderFormScreen(existing)`, delete
        `IconButton` → confirmation `AlertDialog` → call `deleteReminder`
    - After delete confirmation, call `ReminderService.deleteReminder` and
      `setState` to remove from list
    - _Requirements: 6.1, 6.2, 6.3, 6.5, 6.6, 6.7_

  - [x] 4.5 Create `lib/Screens/reminders/reminder_form_screen.dart` — ReminderFormScreen
    - `StatefulWidget`; accepts optional `ReminderModel? existing` for edit mode
    - AppBar: `"New Reminder"` / `"Edit Reminder"` depending on mode
    - Form fields:
      - `DropdownButtonFormField`: Utility Type (Electric / Water)
      - `TextFormField`: Due Day (validates: must be int in [1,28]; shows
        `"Please choose a due date between 1 and 28 to ensure reminders fire every month."`)
      - `SegmentedButton` or `RadioListTile` group: Advance Notice (1, 3, 5, 7 days)
    - `ElevatedButton` "Save": disabled until form is valid
    - On save: call `createReminder` or `updateReminder`; check notification
      permission; if denied, show permission explanation dialog with
      "Open Settings" button
    - Enforce max 1 active reminder per utility per property (Req 4.3)
    - On success, `Navigator.pop(true)` to trigger list refresh
    - _Requirements: 4.1, 4.2, 4.3, 4.6, 4.7, 4.8, 6.3, 6.4_

- [ ] 5. Phase 5 — Multiple Meter Management
  - [x] 5.1 Create `lib/Models/property_model.dart` — PropertyModel
    - Fields: `id`, `uid`, `name` (max 40 chars, non-empty), `isDefault`,
      `createdAt`
    - Implement `toMap()`, `factory PropertyModel.fromMap(...)`, and
      `PropertyModel copyWith({String? name, bool? isDefault})`
    - Firestore path: `users/{uid}/properties/{propertyId}`
    - _Requirements: 7.2, 7.3_

  - [x] 5.2 Create `lib/services/property_service.dart` — PropertyService
    - Implement `static bool isValidPropertyName(String name)`:
      `name.trim().isNotEmpty && name.trim().length <= 40`
    - Implement `getProperties(String uid)` → `Future<List<PropertyModel>>`
    - Implement `createProperty({uid, name, isDefault})` → throws if user
      already has 5 properties (Req 7.1)
    - Implement `renameProperty({uid, propertyId, newName})` within 3 seconds
      (Req 10.2)
    - Implement `setDefaultProperty({uid, propertyId})` — updates `isDefault`
      field; clears `isDefault` on previous default doc in the same batch
    - Implement `deleteProperty({uid, property})` — guards against deleting
      default property (throws/returns error message); batch-deletes all docs in
      `meter_readings`, `budgets`, `budget_history` sub-collections (max 500 ops
      per batch) then deletes the parent doc (Req 10.3, 10.4, 10.5, 10.6)
    - Expose `String meterReadingsPath(String uid, String propertyId)` returning
      `'users/$uid/properties/$propertyId/meter_readings'`
    - Expose `String budgetsPath(String uid, String propertyId)` returning
      `'users/$uid/properties/$propertyId/budgets'`
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 10.1, 10.2, 10.3, 10.5, 10.6_

  - [ ]* 5.3 Write property test for PropertyService (Property 10)
    - **Property 10: Property name validation enforces constraints**
    - `isValidPropertyName(name)` returns `true` iff `name.trim().isNotEmpty &&
      name.trim().length <= 40`
    - Test edge cases: `""`, `"a"`, 40-char string, 41-char string, whitespace-only
    - Run ≥ 100 arbitrary strings
    - Tag: `// Feature: sprint-4-final, Property 10`
    - **Validates: Requirements 7.2, 10.1**

  - [x] 5.4 Update `lib/services/meter_service.dart` — add `propertyId` parameter
    - Add `required String propertyId` to all public methods:
      `getLatestReading`, `getAllReadings`, `getMonthlyEstimatedBill`,
      `saveManualReading`, `resetAllReadings`, `getPreviousReadingBeforeToday`
    - Change Firestore collection path from
      `'users/$uid/meter_readings'` →
      `'users/$uid/properties/$propertyId/meter_readings'`
    - Expose `String collectionPath(String uid, String propertyId)` →
      `'users/$uid/properties/$propertyId/meter_readings'` (needed for Property 13)
    - Update all internal references; fix any callers in existing screens that do
      not yet pass `propertyId` (those will be updated in Phase 6)
    - _Requirements: 9.1, 9.3, 9.4_

  - [ ]* 5.5 Write property test for MeterService path construction (Property 13)
    - **Property 13: Meter service constructs correct per-property path**
    - For any `(uid, propertyId)`,
      `MeterService().collectionPath(uid, propertyId) ==
      'users/$uid/properties/$propertyId/meter_readings'`
    - Run ≥ 10 arbitrary `(uid, propertyId)` pairs
    - Tag: `// Feature: sprint-4-final, Property 13`
    - **Validates: Requirements 9.1**

  - [x] 5.6 Update `lib/services/budget_service.dart` — add `propertyId` parameter
    - Add `required String propertyId` to `saveBudget`, `getBudget`,
      `logThresholdEvent`, `getAlertHistory`, `getTriggeredThresholdsForMonth`
    - Change Firestore paths from `'users/$uid/budgets'` →
      `'users/$uid/properties/$propertyId/budgets'` and similarly for
      `budget_history`
    - Expose `String collectionPath(String uid, String propertyId)` →
      `'users/$uid/properties/$propertyId/budgets'` (needed for Property 14)
    - _Requirements: 9.2, 9.5_

  - [ ]* 5.7 Write property test for BudgetService path construction (Property 14)
    - **Property 14: Budget service constructs correct per-property path**
    - For any `(uid, propertyId)`,
      `BudgetService().collectionPath(uid, propertyId) ==
      'users/$uid/properties/$propertyId/budgets'`
    - Run ≥ 10 arbitrary `(uid, propertyId)` pairs
    - Tag: `// Feature: sprint-4-final, Property 14`
    - **Validates: Requirements 9.2**

  - [x] 5.8 Create `lib/Providers/property_provider.dart` — PropertyProvider
    - `ChangeNotifier` with fields: `List<PropertyModel> _properties`,
      `PropertyModel? _activeProperty`, `bool _isLoading`
    - Constructor receives `PropertyService _propertyService` and
      `SharedPreferences _prefs`
    - Implement `loadProperties(String uid)`:
      a. fetch from `PropertyService.getProperties(uid)`
      b. if empty, expose `needsFirstProperty == true` flag
      c. read `SharedPreferences.getString('activePropertyId')`
      d. resolve `_activeProperty` as: persisted id → default → first
      e. `notifyListeners()`
    - Implement `setActiveProperty(PropertyModel)`: sets `_activeProperty`,
      writes id to `SharedPreferences`(`'activePropertyId'`), `notifyListeners()`
    - Implement `createProperty({uid, name})`: max 5 check; delegates to
      `PropertyService`; adds to `_properties`; if first property, sets as active
      and default
    - Implement `renameProperty({property, newName})`
    - Implement `deleteProperty({uid, property})`: guards default; if active is
      deleted, sets `_activeProperty` to default property; calls
      `PropertyService.deleteProperty`
    - _Requirements: 7.1, 7.4, 7.6, 8.2, 8.3, 8.4, 8.6, 10.7_

  - [ ]* 5.9 Write property tests for PropertyProvider (Properties 11, 12)
    - **Property 11: Property switching updates active property**
    - For any list of properties and any valid `p` in that list, after
      `setActiveProperty(p)`, `activeProperty == p`
    - Use mock `SharedPreferences` and `PropertyService`
    - Tag: `// Feature: sprint-4-final, Property 11`
    - **Validates: Requirements 8.2**
    - **Property 12: Active property persistence round-trip**
    - After `setActiveProperty(property)`,
      `prefs.getString('activePropertyId') == property.id`
    - Tag: `// Feature: sprint-4-final, Property 12`
    - **Validates: Requirements 8.4**

  - [ ]* 5.10 Write property test for BudgetProvider caching (Property 15)
    - **Property 15: Budget provider caches loaded data**
    - After `BudgetProvider.loadBudgetData(uid, propertyId)` completes, reading
      `currentBudget` again (without another `loadBudgetData` call) returns
      the same `BudgetModel` instance — mock Firestore to verify only 1 read
      per `loadBudgetData` call
    - Tag: `// Feature: sprint-4-final, Property 15`
    - **Validates: Requirements 12.4**

  - [x] 5.11 Update `lib/Providers/budget_provider.dart` — add propertyId parameter
    - Add `required String propertyId` to `loadBudgetData`, `saveBudget`,
      `refreshSpending`
    - Pass `propertyId` through to all `BudgetService` and `MeterService` calls
    - _Requirements: 9.2, 9.5_

  - [x] 5.12 Create `lib/widgets/property_selector.dart` — PropertySelector widget
    - `Consumer<PropertyProvider>` wrapper
    - If `properties.length <= 1`: render `Text(activeProperty?.name ?? '')`
      as a non-interactive label
    - If `properties.length > 1`: render `DropdownButton<PropertyModel>` listing
      all properties; `onChanged` calls `propertyProvider.setActiveProperty`
    - Wrap in `RepaintBoundary` to isolate repaints (Req 12.5)
    - While `isLoading == true`, disable the dropdown
    - _Requirements: 8.1, 8.2, 8.3, 9.6_

  - [x] 5.13 Create `lib/Screens/properties/properties_screen.dart` — PropertiesScreen
    - AppBar: "My Properties" + FAB (`+`) disabled when
      `properties.length >= 5` with tooltip `"You have reached the maximum of 5 properties."`
    - `Consumer<PropertyProvider>` body:
      - Loading: `CircularProgressIndicator`
      - `ListView` of `PropertyListTile`: house icon, default badge if
        `isDefault`, property name, `createdAt`, `MoreVertButton` →
        popup menu with (Edit / Set as Default / Delete)
    - Delete: confirmation `AlertDialog` warns about permanent data loss;
      on confirm calls `PropertyProvider.deleteProperty`
    - Default deletion attempt: shows dialog
      `"You cannot delete your default property. Set another property as default first."`
    - _Requirements: 7.1, 7.2, 7.5, 7.6, 10.1, 10.3, 10.4, 10.5, 10.6_

  - [x] 5.14 Create `lib/Screens/properties/property_form_screen.dart` — PropertyFormScreen
    - Accepts optional `PropertyModel? existing` for edit mode
    - AppBar: "New Property" / "Edit Property"
    - `TextFormField` for property name (max 40 chars, required; inline error:
      `"Property name must be 1–40 characters."`)
    - `ElevatedButton` "Save": disabled until form valid; on submit calls
      `PropertyProvider.createProperty` or `PropertyProvider.renameProperty`;
      pops `true` on success
    - _Requirements: 7.2, 10.1, 10.2_

- [ ] 6. Phase 6 — Dashboard Integration & Wiring
  - [x] 6.1 Update `lib/main.dart` — localization and PropertyProvider
    - Import `package:flutter_localizations/flutter_localizations.dart` and
      `package:flutter_gen/gen_l10n/app_localizations.dart`
    - Add `PropertyProvider` to `MultiProvider` list (alongside existing
      `AuthProvider`, `BudgetProvider`); inject `SharedPreferences.getInstance()`
      and `PropertyService()`
    - Add `MaterialApp` properties:
      - `localizationsDelegates: [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate]`
      - `supportedLocales: [Locale('en'), Locale('fil')]`
      - `onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle`
    - Call `MigrationService().checkAndMigrate(uid)` in `AuthWrapper` after
      `AuthProvider` determines `user != null` (before rendering
      `DashboardScreen`); wrap in async `FutureBuilder` if needed to avoid
      blocking UI
    - _Requirements: 11.1, 11.2, 11.4, 8.1, 9.1_

  - [x] 6.2 Update `lib/Screens/home/dashboard_screen.dart` — add PropertySelector and DailyTipCard
    - In `initState`, replace existing `_loadLatestReadings()` and
      `BudgetProvider.loadBudgetData` calls to read `propertyId` from
      `PropertyProvider.activeProperty?.id`
    - Add `PropertySelector()` widget after AppBar (before "This Month" section);
      wrap in `RepaintBoundary`
    - Add `DailyTipCard()` widget below "Budget Status" section and above
      "Add Meter Reading"
    - Pass `propertyId` to all `MeterService` and `BudgetService` calls
    - Wrap `BudgetStatusCard` in `RepaintBoundary` (Req 12.5)
    - Listen to `PropertyProvider`: on property switch, call
      `_loadLatestReadings()` and `BudgetProvider.loadBudgetData(uid, newPropertyId)`
      within 3 seconds (Req 8.2); show loading indicator during switch (Req 8.3)
    - If `PropertyProvider.needsFirstProperty == true`, display a prompt card
      nudging user to create first property before accessing meter input/budget
      features (Req 7.7)
    - _Requirements: 2.1, 8.1, 8.2, 8.3, 8.5, 9.6, 12.5_

  - [x] 6.3 Add navigation to Tips and Reminders screens
    - From `DashboardScreen`, add navigation entry points (e.g., add "Tips" and
      "Reminders" items to the bottom nav or hamburger menu / profile menu)
    - Tapping "Tips" → `Navigator.push(TipsScreen())`
    - Tapping "Reminders" → `Navigator.push(RemindersScreen())`
    - Alternatively, add a floating "More" menu or quick-action card
    - _Requirements: 1.2, 4.1, 6.1_

  - [x] 6.4 Update all existing meter input screens to pass propertyId
    - Update `ManualMeterInputScreen`, `CameraMeterScreen`, `HistoryScreen`:
      read `propertyId` from `Provider.of<PropertyProvider>(context).activeProperty?.id`
    - Pass `propertyId` to all `MeterService` calls
    - Display active property name on `HistoryScreen` and `BudgetSetupScreen` so
      user can confirm which property they are editing (Req 9.6)
    - _Requirements: 9.3, 9.4, 9.6_

  - [x] 6.5 Update `BudgetSetupScreen` to pass propertyId
    - Read `propertyId` from `PropertyProvider.activeProperty?.id`
    - Pass `propertyId` to `BudgetProvider.saveBudget` and all `BudgetService` calls
    - Display active property name in AppBar or subtitle
    - _Requirements: 9.5, 9.6_

- [ ] 7. Checkpoint — Data migration & property switching flow
  - Ensure all tests pass
  - Manually test: create property, switch property, verify data isolation
  - Verify migration runs once and idempotently
  - Ask the user if questions arise

- [ ] 8. Phase 7 — Localization Replacement
  - [x] 8.1 Replace all hardcoded strings in DashboardScreen with AppLocalizations keys
    - Replace every user-visible string in `DashboardScreen` with
      `AppLocalizations.of(context)!.keyName`
    - Include: section headers ("This Month", "Budget Status", "Add Meter Reading",
      "Consumption History"), button labels, empty states, SnackBar messages,
      dialog titles
    - _Requirements: 11.5_

  - [x] 8.2 Replace all hardcoded strings in Tips, Reminders, Properties screens
    - `TipsScreen`: titles, headers, empty state, recommendation section label
    - `RemindersScreen`, `ReminderFormScreen`: all form labels, buttons, dialogs
    - `PropertiesScreen`, `PropertyFormScreen`: all labels, buttons, tooltips
    - _Requirements: 11.5_

  - [x] 8.3 Replace hardcoded strings in Budget, Meter Input, History, Profile, Settings
    - `BudgetSetupScreen`: all form labels, validation errors, save button
    - `ManualMeterInputScreen`: field labels, dropdown options, buttons
    - `HistoryScreen`: chart labels, empty state, filters
    - `ProfileScreen`, `UtilityRateSettingsScreen`: all UI strings
    - _Requirements: 11.5_

  - [x] 8.4 Verify all ARB files are complete and fallback behavior works
    - Run `flutter gen-l10n` to generate `AppLocalizations` classes
    - Test with device locale set to `fil` → assert strings display in Filipino
      (Req 11.3)
    - Test with device locale set to `en` → assert strings display in English
      (Req 11.4)
    - Test missing key fallback: deliberately remove one key from `app_fil.arb` →
      assert app falls back to English without crash (Req 11.6)
    - Verify currency formatting: all currency displays use
      `intl.NumberFormat.currency(locale: 'en_PH', symbol: '₱')` in both locales
      (Req 11.7)
    - _Requirements: 11.1, 11.3, 11.4, 11.6, 11.7_

- [ ] 9. Phase 8 — Performance & Release Preparation
  - [x] 9.1 Const constructor audit across all widgets
    - Review every widget in `lib/widgets/`, `lib/Screens/`, and new Sprint 4
      files for opportunities to use `const` keyword
    - Apply `const` to all `EdgeInsets`, `Icon`, `Text` widgets with literal values
    - Particularly important for: `DailyTipCard`, `PropertySelector`,
      `BudgetStatusCard`, `AlertBanner`
    - _Requirements: 12.5_

  - [x] 9.2 Performance optimization — RepaintBoundary and async guards
    - Verify `RepaintBoundary` wraps: `PropertySelector`, `BudgetStatusCard`,
      all `fl_chart` chart widgets in `HistoryScreen`
    - Audit all `build()` methods: no Firestore reads or heavy computation
      inside `build()` — move to `initState`, `didChangeDependencies`, or async
      callbacks
    - _Requirements: 12.2, 12.5_

  - [x] 9.3 Firestore timeout handling (10-second threshold)
    - Wrap all Firestore reads in a timeout check: if operation exceeds 10
      seconds, forcibly terminate and display error
      `"Request timed out. Please try again."`
    - Operations completing at exactly 10 seconds are allowed (Req 12.6)
    - Implement in `MeterService`, `BudgetService`, `PropertyService`,
      `ReminderService`
    - _Requirements: 12.6_

  - [x] 9.4 Generate release keystore and configure signing — **SKIPPED (not deploying to Play Store)**

  - [x] 9.5 Update `android/app/build.gradle` for release build — **SKIPPED (not deploying to Play Store)**
    - Set `compileSdk 34`, `minSdk 22`, `targetSdk 34`
    - Set `applicationId "com.example.bantay_bill"` (or desired package name)
    - Set `versionCode 1`, `versionName "1.0.0"`
    - Add keystore loading logic:
      ```gradle
      def keystoreProperties = new Properties()
      def keystorePropertiesFile = rootProject.file('key.properties')
      if (keystorePropertiesFile.exists()) {
          keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
      }
      ```
    - Add `signingConfigs.release` block referencing `keystoreProperties`
    - Set `buildTypes.release { signingConfig signingConfigs.release; minifyEnabled true; shrinkResources true }`
    - _Requirements: 14.2, 14.3_

  - [x] 9.6 Verify `debugShowCheckedModeBanner: false` in main.dart
    - Set `MaterialApp(debugShowCheckedModeBanner: false)`
    - _Requirements: 14.4_

  - [x] 9.7 Update version in pubspec.yaml
    - Set `version: 1.0.0+1` following semantic versioning
    - _Requirements: 14.5_

  - [x] 9.8 Build release APK and verify — **SKIPPED (not deploying to Play Store)**
    - **USER ACTION REQUIRED (Terminal)**: Run `flutter build apk --release`
    - Output: `build/app/outputs/flutter-apk/app-release.apk`
    - Install on physical Android device; verify: all features work, no debug
      banners, signed correctly
    - Check APK size (should not include debug symbols or test files — Req 14.6)
    - _Requirements: 14.1, 14.3, 14.6_

- [ ] 10. Phase 9 — Testing Pass
  - [ ]* 10.1 Write widget tests for TipsScreen
    - Test: renders all tips grouped by category
    - Test: tapping a tip navigates to detail view (mock navigator)
    - Test: empty state displays fallback message
      `"Check back soon for saving tips."`
    - Test: personalized recommendations section appears when non-empty
    - Test: "Add more readings" message when < 1 month of data
    - _Requirements: 1.2, 1.6, 3.3_

  - [ ]* 10.2 Write widget tests for DailyTipCard
    - Test: displays tip of the day for current date
    - Test: empty tips list shows fallback `"Check back soon for saving tips."`
    - Test: tapping card navigates to `TipsScreen` (mock navigator)
    - Test: truncated description never exceeds 80 chars
    - _Requirements: 2.1, 2.3, 2.4, 2.6_

  - [ ]* 10.3 Write widget tests for RemindersScreen
    - Test: displays list of reminders for active property
    - Test: empty state shows `"No reminders set. Tap + to add one."`
    - Test: delete button shows confirmation dialog
    - Test: edit button navigates to `ReminderFormScreen` with existing data
    - _Requirements: 6.1, 6.2, 6.5, 6.7_

  - [ ]* 10.4 Write widget tests for ReminderFormScreen
    - Test: form validation rejects due dates outside [1, 28]
    - Test: save button disabled until form is valid
    - Test: pre-populates fields when editing existing reminder
    - Test: displays error message for invalid due date:
      `"Please choose a due date between 1 and 28 to ensure reminders fire every month."`
    - _Requirements: 4.2, 4.6, 6.3_

  - [ ]* 10.5 Write widget tests for PropertiesScreen
    - Test: displays list of properties
    - Test: FAB disabled when 5 properties exist; tooltip shows
      `"You have reached the maximum of 5 properties."`
    - Test: delete confirmation dialog appears on delete
    - Test: default badge shown on default property
    - Test: attempt to delete default shows dialog
      `"You cannot delete your default property. Set another property as default first."`
    - _Requirements: 7.1, 7.6, 10.3, 10.4, 10.6_

  - [ ]* 10.6 Write widget tests for PropertySelector
    - Test: shows dropdown when > 1 property exists
    - Test: shows plain text label when only 1 property
    - Test: switching property triggers callback (mock `PropertyProvider`)
    - Test: disabled during loading (`isLoading == true`)
    - _Requirements: 8.1, 8.2, 8.3_

  - [ ]* 10.7 Write widget tests for DashboardScreen (updated)
    - Test: `PropertySelector` widget rendered in header
    - Test: `DailyTipCard` widget rendered below budget status
    - Test: switching property triggers data reload (mock providers)
    - Test: loading indicator displayed during property switch
    - Test: first-time user prompt appears when `needsFirstProperty == true`
    - _Requirements: 7.7, 8.1, 8.2, 8.3, 9.6_

  - [ ]* 10.8 Write unit tests for existing `computeNewThresholds` function
    - Already tested in Sprint 3; verify no regressions
    - _Requirements: (existing Sprint 3 requirement)_

  - [ ]* 10.9 Write integration test for data migration
    - Mock existing Sprint 1-3 data: `users/{uid}/meter_readings`,
      `users/{uid}/budgets`, `users/{uid}/budget_history`
    - Run `MigrationService.checkAndMigrate(uid)`
    - Assert new `properties/homeId/` structure exists with correct data
    - Assert `migration_status/sprint4` doc written with `completed: true`
    - Run migration again → assert no duplicate operations (idempotency)
    - _Requirements: 9.1, 9.2_

  - [ ]* 10.10 Write integration test for notification scheduling
    - Mock `FlutterLocalNotificationsPlugin`
    - Create reminder → assert `zonedSchedule` called with correct params
    - Delete reminder → assert `cancel` called within 1 second with correct ID
    - Simulate app restart → assert `rescheduleAllReminders` re-schedules active
      reminders
    - _Requirements: 4.4, 5.1, 5.3, 5.5, 5.6, 6.4, 6.5_

  - [ ]* 10.11 Write integration test for property CRUD
    - Create property → assert Firestore document written
    - Rename property → assert name updated in Firestore within 3 seconds
    - Delete property → assert document and sub-collections deleted
    - Switch property → assert `SharedPreferences` updated
    - _Requirements: 7.3, 8.4, 10.2, 10.5_

  - [ ]* 10.12 Write integration test for multi-property data isolation
    - Create 2 properties
    - Add meter reading to property A → switch to property B → assert reading
      not visible
    - Set budget on property B → switch to property A → assert budget is different
    - _Requirements: 9.3, 9.4, 9.5_

  - [ ]* 10.13 Write integration test for localization
    - Set device locale to `fil` → assert key strings display in Filipino
    - Set device locale to `en` → assert key strings display in English
    - Deliberately missing key → assert fallback to English without crash
    - _Requirements: 11.3, 11.4, 11.6_

  - [ ] 10.14 Run full test suite and verify zero failures
    - **USER ACTION REQUIRED (Terminal)**: Run `flutter test`
    - Assert all tests pass with zero failures (Req 13.3)
    - _Requirements: 13.1, 13.2, 13.3_

  - [ ] 10.15 Run `flutter analyze` and verify zero errors
    - **USER ACTION REQUIRED (Terminal)**: Run `flutter analyze`
    - Fix any linter errors, warnings, or hints
    - _Requirements: 13.3_

  - [ ] 10.16 Manual end-to-end test — new user flow
    - New user signs up → default "Home" property created
    - Add electric reading → set budget → create reminder → view today's tip
    - Switch language to Filipino → verify all strings update
    - _Requirements: 13.4_

  - [ ] 10.17 Manual end-to-end test — existing user migration
    - Existing user (Sprint 1-3 data) opens app → migration runs
    - User sees "Home" property as active → views history (all old data present)
    - Create new property "Office" → switch → add readings → switch back to
      "Home" → verify original data
    - _Requirements: 13.4_

  - [ ] 10.18 Manual end-to-end test — payment reminder lifecycle
    - Create reminder: Electric, due day 15, remind 3 days before
    - Verify notification scheduled for correct date/time
    - Edit reminder → verify old notification cancelled, new one scheduled
    - Delete reminder → verify notification cancelled immediately
    - _Requirements: 13.4_

- [ ] 11. Checkpoint — Full verification pass
  - Ensure all tests pass (`flutter test` zero failures)
  - Ensure `flutter analyze` produces zero errors
  - Verify release APK installs and runs on physical device
  - Ask the user if questions arise

## Notes

- Tasks marked with `*` are optional (property-based tests and integration tests).
  They can be skipped for a faster MVP, but are strongly recommended before release.
- Property tests require at least 100 iterations each per the design spec.
- The design language is Dart/Flutter. All implementation uses Dart.
- **⚠️ USER ACTION REQUIRED** tasks (Firebase Console, Terminal) cannot be automated
  and must be performed manually before the tasks that depend on them.
- Data migration (task 2.1) must succeed before any property-scoped feature is
  used in production. The idempotency token (`migration_status/sprint4`) ensures
  the migration never runs twice.
- `PropertyProvider` must be added to `MultiProvider` (task 6.1) before any
  widget that reads from it (tasks 6.2–6.5).
- `MeterService` and `BudgetService` updates (tasks 5.4, 5.6) must land before
  any screen that invokes them with the new signatures (tasks 6.2, 6.4, 6.5).
- Localization setup (tasks 1.1–1.3, 6.1) must be complete before replacing
  strings in screens (tasks 8.1–8.4).
- All currency displays must use `intl.NumberFormat.currency(locale: 'en_PH', symbol: '₱')`.
- `debugShowCheckedModeBanner: false` is already set in `main.dart`; verify it
  remains so after wiring changes.
- Checkpoints at tasks 7 and 11 include manual verification steps.
- Play Store assets (screenshots, feature graphic, descriptions) are not coding
  tasks and are excluded from this plan per workflow constraints.

## Task Dependency Graph

```json
{
  "waves": [
    {
      "id": 0,
      "tasks": ["1.1", "1.2", "1.3", "1.4"]
    },
    {
      "id": 1,
      "tasks": ["2.1", "3.1", "4.1", "5.1"]
    },
    {
      "id": 2,
      "tasks": ["2.2", "2.3", "3.2", "3.4", "4.2", "5.2"]
    },
    {
      "id": 3,
      "tasks": ["3.3", "3.5", "4.3", "5.3", "5.4", "5.6", "5.8"]
    },
    {
      "id": 4,
      "tasks": ["3.6", "4.4", "4.5", "5.5", "5.7", "5.9", "5.10", "5.11", "5.12"]
    },
    {
      "id": 5,
      "tasks": ["3.7", "5.13", "5.14", "6.1"]
    },
    {
      "id": 6,
      "tasks": ["6.2", "6.3", "6.4", "6.5"]
    },
    {
      "id": 7,
      "tasks": ["8.1", "8.2", "8.3"]
    },
    {
      "id": 8,
      "tasks": ["8.4", "9.1", "9.2", "9.3"]
    },
    {
      "id": 9,
      "tasks": ["9.4", "9.5", "9.6", "9.7"]
    },
    {
      "id": 10,
      "tasks": ["9.8", "10.1", "10.2", "10.3", "10.4", "10.5", "10.6", "10.7"]
    },
    {
      "id": 11,
      "tasks": ["10.8", "10.9", "10.10", "10.11", "10.12", "10.13"]
    },
    {
      "id": 12,
      "tasks": ["10.14", "10.15", "10.16", "10.17", "10.18"]
    }
  ]
}
```
