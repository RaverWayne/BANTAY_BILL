# Requirements Document

## Introduction

Sprint 4 is the final sprint of BantayBill — a Flutter-based utility monitoring app for Android (primary) and iOS (secondary) that uses Firebase Auth, Cloud Firestore, and Provider state management. Sprints 1–3 delivered authentication, OCR meter scanning, manual meter input, bill estimation, consumption history, a dashboard, and a budget system with local push notifications via `flutter_local_notifications`.

Sprint 4 completes the app with four feature areas:

1. **Energy & Water Saving Tips** — a curated tips library, a daily tip widget on the dashboard, and personalized recommendations derived from the user's actual consumption data.
2. **Payment Reminder System** — due-date configuration, scheduled local notifications for payment reminders, and full reminder management (view, edit, delete).
3. **Multiple Meter Management** — support for multiple named properties/locations per user, property switching, and isolated budgets and readings per property.
4. **Deployment & Optimization** — full test pass, bug fixing, performance optimization, English + Filipino localization, release APK preparation, and Play Store asset creation.

All features must be easy to navigate and use. Firebase console changes (Firestore indexes, security rules) are flagged as manual steps.

---

## Glossary

- **App**: The BantayBill Flutter application.
- **User**: An authenticated BantayBill account holder.
- **Dashboard**: The main home screen (`DashboardScreen`) showing monthly totals, budget status, and quick-action buttons.
- **Tip**: A single piece of energy- or water-saving advice stored in the app.
- **Tips_Library**: The in-app collection of all saving tips, bundled as static data (no network call required).
- **Daily_Tip_Widget**: A card on the Dashboard that surfaces one tip per calendar day.
- **Tips_Screen**: A dedicated full-screen view listing all available tips.
- **Recommendation_Engine**: The component that selects personalized tips based on the User's consumption history.
- **Reminder**: A scheduled local notification that alerts the User about an upcoming or overdue utility bill payment.
- **Reminder_Service**: The service layer responsible for scheduling, updating, and cancelling Reminders via `flutter_local_notifications`.
- **Reminders_Screen**: The screen where the User views, edits, and deletes their configured Reminders.
- **Property**: A named location (e.g., "Home", "Office") that groups meter readings and budgets for one physical address.
- **Active_Property**: The Property currently selected by the User; all meter reads, bill estimates, and budget operations apply to it.
- **Property_Provider**: The Provider-based state manager that holds the list of Properties and the Active_Property.
- **Property_Service**: The Firestore service layer for CRUD operations on Property documents.
- **Localization_Delegate**: The Flutter `LocalizationsDelegate` that supplies translated strings for English (`en`) and Filipino (`fil`).
- **ARB_File**: An Application Resource Bundle file (`.arb`) used by Flutter's `gen-l10n` tool to generate typed localization classes.
- **Release_APK**: A signed, minified Android application package ready for distribution.
- **Play_Store_Assets**: Screenshots, feature graphic, short description, and full description required for a Google Play Store listing.

---

## Requirements

### Requirement 1: Tips Library

**User Story:** As a User, I want to browse a library of energy and water saving tips, so that I can learn practical ways to reduce my utility bills.

#### Acceptance Criteria

1. THE Tips_Library SHALL contain at least 20 distinct tips covering both electric and water conservation.
2. WHEN the User navigates to the Tips_Screen, THE App SHALL display all tips grouped by category (e.g., "Electric", "Water", "General").
3. THE Tips_Screen SHALL display each tip as a card showing a title, a short description of no more than 120 characters, and a category label.
4. WHEN the User taps a tip card, THE App SHALL display the full tip detail including title, full description, and applicable utility type.
5. THE Tips_Library SHALL be bundled as static data within the app so that tips are available without a network connection.
6. WHEN the Tips_Library contains zero tips for any reason (data loading error or empty data), THE App SHALL display an informative message on the Tips_Screen; IF a data loading error occurred and cached tips from a previous session are available, THE App SHALL display the cached tips alongside the error message.

---

### Requirement 2: Daily Tip Widget

**User Story:** As a User, I want to see a saving tip on my dashboard every day, so that I am regularly reminded of ways to reduce consumption.

#### Acceptance Criteria

1. THE Dashboard SHALL display a Daily_Tip_Widget showing one tip per calendar day; THE Daily_Tip_Widget SHALL render both the widget container and the tip title so that the tip content is visible to the User.
2. WHEN the calendar date changes, THE Daily_Tip_Widget SHALL display a different tip from the Tips_Library.
3. THE Daily_Tip_Widget SHALL show the tip title and a truncated description of no more than 80 characters.
4. WHEN the User taps the Daily_Tip_Widget, THE App SHALL navigate to the Tips_Screen.
5. THE Daily_Tip_Widget SHALL select the daily tip deterministically using the day-of-year index modulo the total number of tips, so that the same tip is shown to all users on the same calendar date.
6. IF the Tips_Library is empty, THEN THE Daily_Tip_Widget SHALL display a fallback message of "Check back soon for saving tips."

---

### Requirement 3: Personalized Recommendations

**User Story:** As a User, I want to receive saving tips tailored to my actual consumption data, so that the advice is relevant to my usage patterns.

#### Acceptance Criteria

1. WHEN the User opens the Tips_Screen, THE Recommendation_Engine SHALL evaluate the User's last 3 months of meter readings to identify the utility type (electric or water) with the higher average monthly consumption; IF both utility types have equal average monthly consumption, THEN THE Recommendation_Engine SHALL default to electric as the higher-consumption utility.
2. THE Recommendation_Engine SHALL surface the top 3 personalized tips for the higher-consumption utility type at the top of the Tips_Screen, visually distinguished from the general tips list.
3. WHEN the User has fewer than 1 month of meter readings, THE Recommendation_Engine SHALL display a message stating "Add more readings to get personalized tips" in place of personalized recommendations.
4. THE Recommendation_Engine SHALL re-evaluate recommendations each time the Tips_Screen is opened, so that recommendations reflect the most recent consumption data.
5. IF the Recommendation_Engine encounters an error reading consumption data, THEN THE App SHALL display the general tips list without personalized recommendations and SHALL log the error via `LoggingService`.

---

### Requirement 4: Payment Reminder Setup

**User Story:** As a User, I want to set a billing due date for each utility, so that the app can remind me before my payment is due.

#### Acceptance Criteria

1. THE App SHALL provide a Reminder setup interface accessible from the Dashboard navigation or Settings.
2. WHEN the User creates a Reminder, THE App SHALL require the User to specify: utility type (electric or water), day-of-month due date (1–28), and advance notice period in days (1, 3, 5, or 7 days before due date).
3. THE App SHALL allow the User to create at most one active Reminder per utility type per property.
4. WHEN the User saves a Reminder, THE Reminder_Service SHALL schedule a recurring local notification to fire at 08:00 local time on the calculated reminder date each month.
5. WHEN the User saves a Reminder, THE App SHALL persist the Reminder configuration to Firestore under `users/{uid}/reminders/{reminderId}`.
6. IF the User selects a due date of 29, 30, or 31, THEN THE App SHALL block the save operation entirely and display a validation message stating "Please choose a due date between 1 and 28 to ensure reminders fire every month."
7. WHEN the User grants notification permission, THE Reminder_Service SHALL schedule the Reminder immediately after the User saves it.
8. IF the User has not granted notification permission, THEN THE App SHALL display a prompt explaining that notification permission is required for reminders to work, and SHALL provide a button to open the system permission settings.

---

### Requirement 5: Payment Reminder Notifications

**User Story:** As a User, I want to receive a local notification before my bill is due, so that I never miss a payment deadline.

#### Acceptance Criteria

1. WHEN a scheduled Reminder fires, THE Reminder_Service SHALL display a local notification with a title of "Bill Payment Due Soon" and a body stating the utility type and the number of days remaining until the due date.
2. THE Reminder_Service SHALL use the existing `bantaybill_budget_alerts` notification channel for Android reminder notifications.
3. WHEN a Reminder notification is tapped, THE App SHALL open to the Dashboard.
4. THE Reminder_Service SHALL schedule reminders using `flutter_local_notifications` periodic or exact scheduling so that the notification recurs monthly without requiring the app to be open.
5. WHEN the User deletes a Reminder, THE Reminder_Service SHALL cancel the corresponding scheduled notification within 1 second of deletion confirmation.
6. WHEN the App launches after a device restart, THE Reminder_Service SHALL reschedule all active Reminders that were cancelled by the OS during the restart; THE Reminder_Service SHALL NOT reschedule reminders during normal app launches when no device restart occurred.

---

### Requirement 6: Reminder Management

**User Story:** As a User, I want to view, edit, and delete my payment reminders, so that I can keep my reminder schedule up to date.

#### Acceptance Criteria

1. THE App SHALL provide a Reminders_Screen listing all active Reminders for the current Active_Property.
2. THE Reminders_Screen SHALL display each Reminder showing: utility type icon, due date (day of month), advance notice period, and next scheduled notification date.
3. WHEN the User taps a Reminder, THE App SHALL open an edit form pre-populated with the existing Reminder values.
4. WHEN the User saves an edited Reminder, THE Reminder_Service SHALL cancel the previously scheduled notification and schedule a new one with the updated values within 2 seconds.
5. WHEN the User deletes a Reminder, THE App SHALL display a confirmation dialog before deletion.
6. AFTER the User confirms deletion, THE App SHALL remove the Reminder from Firestore and cancel the scheduled notification.
7. IF the Reminders_Screen has no active Reminders, THE App SHALL display an empty-state message of "No reminders set. Tap + to add one."

---

### Requirement 7: Multiple Property Management

**User Story:** As a User, I want to manage multiple properties (e.g., home and office), so that I can track utility usage separately for each location.

#### Acceptance Criteria

1. THE App SHALL allow the User to create up to 5 Properties per account.
2. WHEN the User creates a Property, THE App SHALL require a non-empty property name of at most 40 characters.
3. THE Property_Service SHALL store each Property as a Firestore document under `users/{uid}/properties/{propertyId}` containing: name, createdAt, and isDefault fields.
4. WHEN the User creates their first Property, THE App SHALL automatically set it as the Active_Property and mark it as the default.
5. THE App SHALL display the Active_Property name in the Dashboard header so the User always knows which property is selected.
6. WHEN the User has reached the 5-property limit and attempts to create another, THE App SHALL display a message stating "You have reached the maximum of 5 properties."
7. IF the User has no Properties, THEN THE App SHALL prompt the User to create a Property before accessing meter input or budget features.

---

### Requirement 8: Property Switching

**User Story:** As a User, I want to switch between my properties, so that I can view and manage each location's data independently.

#### Acceptance Criteria

1. THE Dashboard SHALL provide a property selector control (e.g., a dropdown or chip row) that lists all of the User's Properties.
2. WHEN the User selects a different Property from the selector, THE Property_Provider SHALL update the Active_Property and THE Dashboard SHALL reload meter readings and budget data for the newly selected Property within 3 seconds.
3. WHILE a property switch is in progress, THE App SHALL display a loading indicator on the Dashboard.
4. THE App SHALL persist the last Active_Property selection to local device storage so that the same Property is restored on the next app launch.
5. WHEN the User switches properties, THE App SHALL update the budget status cards, monthly totals, and consumption overview to reflect the Active_Property's data.
6. IF the previously persisted Active_Property no longer exists (e.g., it was deleted), THEN THE App SHALL fall back to the default Property.

---

### Requirement 9: Per-Property Data Isolation

**User Story:** As a User, I want each property to have its own meter readings and budget, so that data from different locations does not mix.

#### Acceptance Criteria

1. THE MeterService SHALL scope all meter reading reads and writes to the Active_Property using the path `users/{uid}/properties/{propertyId}/meter_readings/{readingId}`.
2. THE BudgetService SHALL scope all budget reads and writes to the Active_Property using the path `users/{uid}/properties/{propertyId}/budgets/{month}`.
3. WHEN the User adds a meter reading, THE App SHALL save it under the Active_Property's Firestore path.
4. WHEN the User views consumption history, THE App SHALL display only the readings belonging to the Active_Property.
5. WHEN the User sets or edits a budget, THE App SHALL save it under the Active_Property's Firestore path.
6. THE App SHALL display the Active_Property name on the history screen and budget setup screen so the User can confirm which property they are editing.

---

### Requirement 10: Property Editing and Deletion

**User Story:** As a User, I want to rename or delete a property, so that I can keep my property list accurate.

#### Acceptance Criteria

1. THE App SHALL allow the User to rename any Property to a non-empty name of at most 40 characters.
2. WHEN the User renames a Property, THE Property_Service SHALL update the name field in Firestore within 3 seconds.
3. THE App SHALL allow the User to delete any non-default Property.
4. WHEN the User attempts to delete a Property, THE App SHALL display a confirmation dialog warning that all meter readings and budgets for that Property will be permanently deleted.
5. AFTER the User confirms deletion, THE Property_Service SHALL delete the Property document and all sub-collections (`meter_readings`, `budgets`, `budget_history`) from Firestore.
6. IF the User attempts to delete the default Property, THEN THE App SHALL display a message stating "You cannot delete your default property. Set another property as default first."
7. WHEN the User deletes the Active_Property, THE App SHALL automatically switch to the default Property.

---

### Requirement 11: Localization — English and Filipino

**User Story:** As a User, I want to use the app in either English or Filipino, so that I can interact with it in my preferred language.

#### Acceptance Criteria

1. THE App SHALL support two locales: English (`en`) and Filipino (`fil`).
2. THE App SHALL use Flutter's `gen-l10n` tooling with ARB_Files (`app_en.arb` and `app_fil.arb`) as the single source of truth for all user-visible strings.
3. WHEN the device locale is set to Filipino (`fil`), THE App SHALL display all UI strings in Filipino.
4. WHEN the device locale is set to any locale other than Filipino, THE App SHALL display all UI strings in English as the default fallback.
5. THE Localization_Delegate SHALL cover all user-visible strings in the following screens: Dashboard, Tips_Screen, Reminders_Screen, property management screens, budget screens, meter input screens, history screen, profile screen, and settings screen.
6. IF a string key is present in `app_en.arb` but missing from `app_fil.arb`, THEN THE App SHALL fall back to the English string for that key without crashing.
7. THE App SHALL localize all date and currency displays using the `intl` package already present in `pubspec.yaml`, formatting currency as Philippine Peso (₱) in both locales.

---

### Requirement 12: Performance Optimization

**User Story:** As a User, I want the app to load quickly and respond smoothly, so that I can check my bills without frustration.

#### Acceptance Criteria

1. THE Dashboard SHALL complete its initial data load and render the meter overview cards within 3 seconds on a standard Android device with a stable internet connection.
2. THE App SHALL not display a blank white screen for more than 500 milliseconds during any screen transition.
3. WHEN the User pulls to refresh the Dashboard, THE App SHALL complete the refresh and update all visible data within 3 seconds.
4. THE App SHALL cache the most recent meter readings and budget data in memory via the Provider layer so that navigating back to the Dashboard does not trigger a redundant Firestore read within the same app session.
5. THE App SHALL not perform Firestore reads on the UI thread in a way that causes a frame drop below 60 fps; all Firestore calls SHALL be made in async functions and awaited outside the `build` method.
6. IF a Firestore read takes longer than 10 seconds, THEN THE App SHALL allow the operation to complete if it finishes at exactly 10 seconds; WHEN a Firestore read exceeds 10 seconds, THE App SHALL forcibly terminate the operation and display a timeout error message to the User.

---

### Requirement 13: Testing and Bug Fixing

**User Story:** As a developer, I want a full test pass before release, so that known bugs are resolved and critical paths are verified.

#### Acceptance Criteria

1. THE App SHALL have widget tests covering the following critical screens: Dashboard, Tips_Screen, Reminders_Screen, property selector, budget setup, and manual meter input.
2. THE App SHALL have unit tests covering: `Recommendation_Engine` tip selection logic, `Reminder_Service` scheduling and cancellation logic, `Property_Provider` property switching logic, and the existing `computeNewThresholds` function.
3. WHEN all tests are run via `flutter test`, THE App SHALL produce zero failing tests.
4. THE App SHALL have no unhandled exceptions on the following user flows: sign-in, add meter reading, switch property, set reminder, view tips, and set budget.
5. IF a runtime error occurs in any service layer, THEN THE App SHALL catch the error, log it via `LoggingService`, and display a user-friendly error message without crashing; THE error handling code itself SHALL never cause a crash regardless of the runtime error state.

---

### Requirement 14: Release APK Preparation

**User Story:** As a developer, I want a signed release APK, so that the app can be distributed via the Google Play Store.

#### Acceptance Criteria

1. THE App SHALL be built with `flutter build apk --release` producing a valid, installable APK file.
2. THE Release_APK SHALL be signed with a keystore file; the keystore password and key alias SHALL be stored in a `key.properties` file excluded from version control via `.gitignore`.
3. THE App SHALL set `minSdkVersion` to 22 and `targetSdkVersion` to 34 in `android/app/build.gradle`.
4. THE Release_APK SHALL have `debugShowCheckedModeBanner` set to `false` in `MaterialApp`.
5. THE App version in `pubspec.yaml` SHALL follow semantic versioning in the format `MAJOR.MINOR.PATCH+BUILD` (e.g., `1.0.0+1`).
6. THE Release_APK SHALL not include any debug symbols, test files, or development-only dependencies in the compiled output.

---

### Requirement 15: Play Store Assets

**User Story:** As a developer, I want complete Play Store listing assets, so that the app can be submitted for review.

#### Acceptance Criteria

1. THE Play_Store_Assets SHALL include at least 4 screenshots at 1080×1920 px (portrait) showing: Dashboard, Tips_Screen, Reminders_Screen, and the property selector.
2. THE Play_Store_Assets SHALL include a feature graphic at 1024×500 px.
3. THE Play_Store_Assets SHALL include a short description of at most 80 characters in both English and Filipino.
4. THE Play_Store_Assets SHALL include a full description of at most 4000 characters in both English and Filipino covering the app's key features.
5. THE App SHALL declare the `INTERNET`, `RECEIVE_BOOT_COMPLETED`, `POST_NOTIFICATIONS`, `CAMERA`, and `USE_EXACT_ALARM` permissions in `AndroidManifest.xml` with justifications documented in the Play Store listing.
