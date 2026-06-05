import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fil.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fil')
  ];

  /// The title of the application
  ///
  /// In en, this message translates to:
  /// **'BantayBill'**
  String get appTitle;

  /// Dashboard screen title and nav label
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// Label for electric utility type
  ///
  /// In en, this message translates to:
  /// **'Electric'**
  String get electricLabel;

  /// Label for water utility type
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get waterLabel;

  /// Button label to add a meter reading
  ///
  /// In en, this message translates to:
  /// **'Add Reading'**
  String get addReading;

  /// Nav label and screen title for the tips screen
  ///
  /// In en, this message translates to:
  /// **'Saving Tips'**
  String get savingTips;

  /// Nav label and screen title for the reminders screen
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// Nav label and screen title for the properties screen
  ///
  /// In en, this message translates to:
  /// **'Properties'**
  String get properties;

  /// Nav label and screen title for the budget screen
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budget;

  /// Header label on the daily tip card
  ///
  /// In en, this message translates to:
  /// **'Today\'s Tip'**
  String get todaysTip;

  /// Header for personalized recommendations section on TipsScreen
  ///
  /// In en, this message translates to:
  /// **'Based on Your Usage'**
  String get basedOnYourUsage;

  /// Empty state message on RemindersScreen
  ///
  /// In en, this message translates to:
  /// **'No reminders set. Tap + to add one.'**
  String get noRemindersSet;

  /// AppBar title on RemindersScreen
  ///
  /// In en, this message translates to:
  /// **'Payment Reminders'**
  String get paymentRemindersDue;

  /// AppBar title on PropertiesScreen
  ///
  /// In en, this message translates to:
  /// **'My Properties'**
  String get myProperties;

  /// Empty state message on PropertiesScreen
  ///
  /// In en, this message translates to:
  /// **'No properties yet. Tap + to add your first property.'**
  String get noProperties;

  /// Message shown when user tries to exceed 5 properties
  ///
  /// In en, this message translates to:
  /// **'You have reached the maximum of 5 properties.'**
  String get maxPropertiesReached;

  /// Button label on dashboard budget prompt card
  ///
  /// In en, this message translates to:
  /// **'Set Up Budget'**
  String get setUpBudget;

  /// Fallback message shown in DailyTipCard when tips list is empty
  ///
  /// In en, this message translates to:
  /// **'Check back soon for saving tips.'**
  String get checkBackSoon;

  /// Message on TipsScreen when user has fewer than 1 month of data
  ///
  /// In en, this message translates to:
  /// **'Add more readings to get personalized tips.'**
  String get addMoreReadings;

  /// Error message shown when a Firestore request exceeds 10 seconds
  ///
  /// In en, this message translates to:
  /// **'Request timed out. Please try again.'**
  String get requestTimedOut;

  /// Section header on Dashboard for monthly totals
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// Section header on Dashboard for budget status
  ///
  /// In en, this message translates to:
  /// **'Budget Status'**
  String get budgetStatus;

  /// Section header on Dashboard for add meter reading actions
  ///
  /// In en, this message translates to:
  /// **'Add Meter Reading'**
  String get addMeterReading;

  /// Section header on Dashboard for history links
  ///
  /// In en, this message translates to:
  /// **'Consumption History'**
  String get consumptionHistory;

  /// Button/screen label for electric meter history
  ///
  /// In en, this message translates to:
  /// **'Electric History'**
  String get electricHistory;

  /// Button/screen label for water meter history
  ///
  /// In en, this message translates to:
  /// **'Water History'**
  String get waterHistory;

  /// Bottom sheet option to scan electric meter via camera
  ///
  /// In en, this message translates to:
  /// **'Scan Electric Meter'**
  String get scanElectricMeter;

  /// Bottom sheet option to scan water meter via camera
  ///
  /// In en, this message translates to:
  /// **'Scan Water Meter'**
  String get scanWaterMeter;

  /// Subtitle on dashboard action buttons for manual meter entry
  ///
  /// In en, this message translates to:
  /// **'Manual input'**
  String get manualInput;

  /// Subtitle on dashboard action buttons for camera scan
  ///
  /// In en, this message translates to:
  /// **'Camera OCR'**
  String get cameraOcr;

  /// Subtitle on dashboard history buttons
  ///
  /// In en, this message translates to:
  /// **'View usage'**
  String get viewUsage;

  /// Title in budget prompt card when no budget is configured
  ///
  /// In en, this message translates to:
  /// **'No Budget Set'**
  String get noBudgetSet;

  /// Description in budget prompt card
  ///
  /// In en, this message translates to:
  /// **'Set a monthly budget to track your spending limits.'**
  String get setBudgetPrompt;

  /// Menu item label for Profile
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// Menu item label and screen title for Utility Rates settings
  ///
  /// In en, this message translates to:
  /// **'Utility Rates'**
  String get utilityRates;

  /// Menu item label for About App dialog
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get aboutApp;

  /// Menu item label for logout action
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// AppBar title for ManualMeterInputScreen
  ///
  /// In en, this message translates to:
  /// **'Manual Meter Input'**
  String get manualMeterInput;

  /// Header on manual input screen for electric meter
  ///
  /// In en, this message translates to:
  /// **'Electric Meter'**
  String get electricMeter;

  /// Header on manual input screen for water meter
  ///
  /// In en, this message translates to:
  /// **'Water Meter'**
  String get waterMeter;

  /// Subtitle on manual input header card for electric
  ///
  /// In en, this message translates to:
  /// **'Enter your latest electric meter reading.'**
  String get enterLatestElectricReading;

  /// Subtitle on manual input header card for water
  ///
  /// In en, this message translates to:
  /// **'Enter your latest water meter reading.'**
  String get enterLatestWaterReading;

  /// Button label to save a meter reading
  ///
  /// In en, this message translates to:
  /// **'Save Reading'**
  String get saveReading;

  /// Loading state label on save button
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// Label for previous reading info row
  ///
  /// In en, this message translates to:
  /// **'Last reading'**
  String get lastReading;

  /// Placeholder when no prior reading exists
  ///
  /// In en, this message translates to:
  /// **'No previous reading yet'**
  String get noPreviousReading;

  /// Label for current utility rate info row
  ///
  /// In en, this message translates to:
  /// **'Current rate'**
  String get currentRate;

  /// Validation error when meter reading field is empty
  ///
  /// In en, this message translates to:
  /// **'Please enter a meter reading'**
  String get pleaseEnterMeterReading;

  /// Validation error when input is not a valid number
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid number'**
  String get pleaseEnterValidNumber;

  /// Validation error when reading value is negative
  ///
  /// In en, this message translates to:
  /// **'Reading cannot be negative'**
  String get readingCannotBeNegative;

  /// Dialog title for meter reset confirmation
  ///
  /// In en, this message translates to:
  /// **'New Meter Cycle?'**
  String get newMeterCycle;

  /// Dialog message explaining meter reset scenario
  ///
  /// In en, this message translates to:
  /// **'This reading is lower than your previous reading.\n\nOnly continue if your meter was replaced, reset, or you are starting a new cycle.'**
  String get newMeterCycleMessage;

  /// Dialog confirm button for meter reset
  ///
  /// In en, this message translates to:
  /// **'Save as Reset'**
  String get saveAsReset;

  /// Generic cancel button label
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Title of the success dialog after saving a reading
  ///
  /// In en, this message translates to:
  /// **'Reading Saved'**
  String get readingSaved;

  /// Button label to dismiss a success dialog
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Additional note in saved dialog when reading was a reset
  ///
  /// In en, this message translates to:
  /// **'Saved as a new meter cycle.'**
  String get savedAsNewMeterCycle;

  /// Empty state title on HistoryScreen
  ///
  /// In en, this message translates to:
  /// **'No readings yet'**
  String get noReadingsYet;

  /// Empty state body on HistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Scan or manually add your first meter reading to start building your usage history.'**
  String get noReadingsMessage;

  /// Section header above reading list on HistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Reading Records'**
  String get readingRecords;

  /// Chart section title on HistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Usage Trend'**
  String get usageTrend;

  /// Label in summary card on HistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Latest Estimated Bill'**
  String get latestEstimatedBill;

  /// Summary row label on HistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Total usage'**
  String get totalUsage;

  /// Summary row label on HistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Average per reading'**
  String get averagePerReading;

  /// Summary row label on HistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Total estimated cost'**
  String get totalEstimatedCost;

  /// Toggle label for daily view mode in history
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// Toggle label for weekly view mode in history
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// Toggle label for monthly view mode in history
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// Badge label for anomalous consumption spike in history
  ///
  /// In en, this message translates to:
  /// **'Spike'**
  String get spike;

  /// AppBar title on ProfileScreen
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get myProfile;

  /// Section header on ProfileScreen
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInformation;

  /// Label for display name text field on ProfileScreen
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get displayName;

  /// Validation error on ProfileScreen name field
  ///
  /// In en, this message translates to:
  /// **'Please enter your display name'**
  String get pleaseEnterDisplayName;

  /// Button label on ProfileScreen to save profile edits
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// SnackBar message after successful profile update
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully!'**
  String get profileUpdatedSuccessfully;

  /// Section header for testing tools on ProfileScreen
  ///
  /// In en, this message translates to:
  /// **'Testing Tools'**
  String get testingTools;

  /// Title for the reset readings section on ProfileScreen
  ///
  /// In en, this message translates to:
  /// **'Reset Test Readings'**
  String get resetTestReadings;

  /// Description for reset readings action on ProfileScreen
  ///
  /// In en, this message translates to:
  /// **'Deletes saved meter readings only. Your profile and utility rates will stay unchanged.'**
  String get resetReadingsDescription;

  /// Button label to trigger readings reset on ProfileScreen
  ///
  /// In en, this message translates to:
  /// **'Reset Readings'**
  String get resetReadings;

  /// Loading state label for reset readings button
  ///
  /// In en, this message translates to:
  /// **'Resetting...'**
  String get resetting;

  /// Confirmation dialog title for resetting readings
  ///
  /// In en, this message translates to:
  /// **'Reset meter readings?'**
  String get resetMeterReadingsTitle;

  /// Confirmation dialog body for resetting readings
  ///
  /// In en, this message translates to:
  /// **'This will remove all saved electric and water readings used for testing.\n\nYour utility rates and profile will not be deleted.\n\nThis action cannot be undone.'**
  String get resetMeterReadingsMessage;

  /// Confirm button in reset readings dialog
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// SnackBar message after successful readings reset
  ///
  /// In en, this message translates to:
  /// **'Test readings reset successfully.'**
  String get testReadingsResetSuccessfully;

  /// AppBar title on BudgetHistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Budget Alerts History'**
  String get budgetAlertsHistory;

  /// Empty state message on BudgetHistoryScreen
  ///
  /// In en, this message translates to:
  /// **'No threshold events recorded yet.'**
  String get noThresholdEvents;

  /// Error state message on BudgetHistoryScreen
  ///
  /// In en, this message translates to:
  /// **'Failed to load history. Please try again.'**
  String get failedToLoadHistory;

  /// Button label to retry loading on error states
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Action button on BudgetSetupScreen to open budget history
  ///
  /// In en, this message translates to:
  /// **'View History'**
  String get viewHistory;

  /// Label for budget amount text fields on BudgetSetupScreen
  ///
  /// In en, this message translates to:
  /// **'Monthly budget'**
  String get monthlyBudget;

  /// Card title for electric budget on BudgetSetupScreen
  ///
  /// In en, this message translates to:
  /// **'Electric Budget'**
  String get electricBudget;

  /// Card title for water budget on BudgetSetupScreen
  ///
  /// In en, this message translates to:
  /// **'Water Budget'**
  String get waterBudget;

  /// Label for current spending shown on budget cards
  ///
  /// In en, this message translates to:
  /// **'Current spending'**
  String get currentSpending;

  /// Button label to save budget on BudgetSetupScreen
  ///
  /// In en, this message translates to:
  /// **'Save Budget'**
  String get saveBudget;

  /// SnackBar message after budget is saved
  ///
  /// In en, this message translates to:
  /// **'Budget saved successfully!'**
  String get budgetSavedSuccessfully;

  /// Validation error for non-numeric budget input
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number'**
  String get enterValidNumber;

  /// Validation error when budget amount is below minimum
  ///
  /// In en, this message translates to:
  /// **'Amount must be at least ₱1.00'**
  String get amountMustBeAtLeast;

  /// Header text in thresholds info card on BudgetSetupScreen
  ///
  /// In en, this message translates to:
  /// **'You\'ll be alerted when spending reaches:'**
  String get alertThresholdsInfo;

  /// Description for 75% budget threshold
  ///
  /// In en, this message translates to:
  /// **'Warning — approaching your limit'**
  String get threshold75Label;

  /// Description for 90% budget threshold
  ///
  /// In en, this message translates to:
  /// **'High Warning — near your limit'**
  String get threshold90Label;

  /// Description for 100% budget threshold
  ///
  /// In en, this message translates to:
  /// **'Over Budget — limit exceeded'**
  String get threshold100Label;

  /// Banner shown when notification permission is denied on BudgetSetupScreen
  ///
  /// In en, this message translates to:
  /// **'Push notifications are disabled. Budget alerts will only appear in-app. Enable notifications in your device settings to receive push alerts.'**
  String get notificationsDisabledBanner;

  /// AppBar title on RemindersScreen
  ///
  /// In en, this message translates to:
  /// **'Payment Reminders'**
  String get paymentReminders;

  /// AppBar title when creating a new reminder
  ///
  /// In en, this message translates to:
  /// **'New Reminder'**
  String get newReminder;

  /// AppBar title when editing an existing reminder
  ///
  /// In en, this message translates to:
  /// **'Edit Reminder'**
  String get editReminder;

  /// Form field label for utility type selection in ReminderFormScreen
  ///
  /// In en, this message translates to:
  /// **'Utility Type'**
  String get utilityType;

  /// Form field label for due day in ReminderFormScreen
  ///
  /// In en, this message translates to:
  /// **'Due Day'**
  String get dueDay;

  /// Form field label for advance notice period in ReminderFormScreen
  ///
  /// In en, this message translates to:
  /// **'Advance Notice'**
  String get advanceNotice;

  /// Button label to save a reminder
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveReminder;

  /// Validation error when due day is outside [1, 28]
  ///
  /// In en, this message translates to:
  /// **'Please choose a due date between 1 and 28 to ensure reminders fire every month.'**
  String get invalidDueDayMessage;

  /// Title of the payment reminder push notification
  ///
  /// In en, this message translates to:
  /// **'Bill Payment Due Soon'**
  String get billPaymentDueSoon;

  /// Body of the electric payment reminder push notification
  ///
  /// In en, this message translates to:
  /// **'Your Electric bill is due in {days} day(s).'**
  String electricDueInDays(int days);

  /// Body of the water payment reminder push notification
  ///
  /// In en, this message translates to:
  /// **'Your Water bill is due in {days} day(s).'**
  String waterDueInDays(int days);

  /// Confirmation dialog title for deleting a reminder
  ///
  /// In en, this message translates to:
  /// **'Delete Reminder?'**
  String get deleteReminderConfirmTitle;

  /// Confirmation dialog body for deleting a reminder
  ///
  /// In en, this message translates to:
  /// **'This reminder and its scheduled notification will be permanently removed.'**
  String get deleteReminderConfirmMessage;

  /// Confirm button label for delete actions
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Message shown when notification permission is denied on ReminderFormScreen
  ///
  /// In en, this message translates to:
  /// **'Notification permission is required for reminders to work.'**
  String get notificationPermissionRequired;

  /// Button to open system permission settings
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// AppBar title when creating a new property
  ///
  /// In en, this message translates to:
  /// **'New Property'**
  String get newProperty;

  /// AppBar title when editing an existing property
  ///
  /// In en, this message translates to:
  /// **'Edit Property'**
  String get editProperty;

  /// Form field label for property name in PropertyFormScreen
  ///
  /// In en, this message translates to:
  /// **'Property Name'**
  String get propertyName;

  /// Validation error for invalid property name
  ///
  /// In en, this message translates to:
  /// **'Property name must be 1–40 characters.'**
  String get propertyNameValidationError;

  /// Generic save button label
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Error message when user tries to delete the default property
  ///
  /// In en, this message translates to:
  /// **'You cannot delete your default property. Set another property as default first.'**
  String get cannotDeleteDefaultProperty;

  /// Confirmation dialog title for deleting a property
  ///
  /// In en, this message translates to:
  /// **'Delete Property?'**
  String get deletePropertyConfirmTitle;

  /// Confirmation dialog body for deleting a property
  ///
  /// In en, this message translates to:
  /// **'All meter readings and budgets for this property will be permanently deleted. This action cannot be undone.'**
  String get deletePropertyConfirmMessage;

  /// Badge label shown on the default property tile
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultBadge;

  /// Popup menu option to set a property as default
  ///
  /// In en, this message translates to:
  /// **'Set as Default'**
  String get setAsDefault;

  /// Generic edit menu option label
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Prompt message shown on Dashboard when user has no properties
  ///
  /// In en, this message translates to:
  /// **'Create your first property to start tracking utility usage.'**
  String get createFirstProperty;

  /// Section header for the full tips list on TipsScreen
  ///
  /// In en, this message translates to:
  /// **'All Tips'**
  String get allTips;

  /// Category label for electric tips
  ///
  /// In en, this message translates to:
  /// **'Electric'**
  String get electric;

  /// Category label for water tips
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get water;

  /// Category label for general tips
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// Empty state message on TipsScreen when tips list is empty
  ///
  /// In en, this message translates to:
  /// **'Check back soon for saving tips.'**
  String get checkBackSoonTips;

  /// SnackBar error when reading data fails to load
  ///
  /// In en, this message translates to:
  /// **'Failed to load readings. Please try again.'**
  String get failedToLoadReadings;

  /// Error message when no authenticated user is found
  ///
  /// In en, this message translates to:
  /// **'No logged-in user found.'**
  String get noLoggedInUser;

  /// Error message when user is not authenticated
  ///
  /// In en, this message translates to:
  /// **'Not authenticated.'**
  String get notAuthenticated;

  /// Message shown on ProfileScreen when user data is missing
  ///
  /// In en, this message translates to:
  /// **'No user data found.'**
  String get noUserDataFound;

  /// Status text on ProfileScreen when Google photo is used
  ///
  /// In en, this message translates to:
  /// **'Google profile photo connected'**
  String get googleProfilePhotoConnected;

  /// Status text on ProfileScreen when no Google photo
  ///
  /// In en, this message translates to:
  /// **'Using default profile avatar'**
  String get usingDefaultAvatar;

  /// Error SnackBar when readings reset fails
  ///
  /// In en, this message translates to:
  /// **'Failed to reset readings.'**
  String get failedToResetReadings;

  /// Dashboard action button title for scanning electric meter
  ///
  /// In en, this message translates to:
  /// **'Scan Electric'**
  String get scanElectric;

  /// Dashboard action button title for scanning water meter
  ///
  /// In en, this message translates to:
  /// **'Scan Water'**
  String get scanWater;

  /// Suffix for advance notice option (e.g. '3 days before')
  ///
  /// In en, this message translates to:
  /// **'days before'**
  String get daysBefore;

  /// Generic confirm button label
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// Validation error message when user selects a due date outside [1, 28]
  ///
  /// In en, this message translates to:
  /// **'Please choose a due date between 1 and 28 to ensure reminders fire every month.'**
  String get dueDayValidationError;

  /// Warning shown in delete confirmation dialog for a property
  ///
  /// In en, this message translates to:
  /// **'All meter readings and budgets for this property will be permanently deleted.'**
  String get deletePropertyWarning;

  /// Label for monthly estimated bill on Dashboard
  ///
  /// In en, this message translates to:
  /// **'Monthly Estimate'**
  String get monthlyEstimate;

  /// Label for consumption value
  ///
  /// In en, this message translates to:
  /// **'Consumption'**
  String get consumption;

  /// Label for estimated bill amount
  ///
  /// In en, this message translates to:
  /// **'Estimated Bill'**
  String get estimatedBill;

  /// Navigation label for history screen
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// Label for meter reading value
  ///
  /// In en, this message translates to:
  /// **'Meter Reading'**
  String get meterReading;

  /// Label for previous meter reading value
  ///
  /// In en, this message translates to:
  /// **'Previous Reading'**
  String get previousReading;

  /// Button label to sign out
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// Button label to sign in
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// Label for email input field
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// Label for password input field
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// AppBar title on TipsScreen
  ///
  /// In en, this message translates to:
  /// **'Saving Tips'**
  String get savingTipsTitle;

  /// Label for next scheduled reminder date
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// Subtitle showing advance notice for a reminder
  ///
  /// In en, this message translates to:
  /// **'Remind {days} days before'**
  String remindDaysBefore(int days);

  /// Title for electric reminder list tile
  ///
  /// In en, this message translates to:
  /// **'Electric — Due day {day}'**
  String electricDueDayTitle(int day);

  /// Title for water reminder list tile
  ///
  /// In en, this message translates to:
  /// **'Water — Due day {day}'**
  String waterDueDayTitle(int day);

  /// Generic loading indicator label
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// Generic error label
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// AppBar title on BudgetSetupScreen
  ///
  /// In en, this message translates to:
  /// **'Budget Setup'**
  String get budgetSetup;

  /// Label for current meter reading input field
  ///
  /// In en, this message translates to:
  /// **'Current Reading'**
  String get currentReading;

  /// Button label to submit a meter reading
  ///
  /// In en, this message translates to:
  /// **'Submit Reading'**
  String get submitReading;

  /// Success message after submitting a meter reading
  ///
  /// In en, this message translates to:
  /// **'Reading submitted successfully.'**
  String get readingSubmitted;

  /// Title for reset confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Confirm Reset'**
  String get confirmReset;

  /// Warning message in reset confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'All readings will be permanently deleted. This cannot be undone.'**
  String get resetWarning;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fil'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fil':
      return AppLocalizationsFil();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
