// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BantayBill';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get electricLabel => 'Electric';

  @override
  String get waterLabel => 'Water';

  @override
  String get addReading => 'Add Reading';

  @override
  String get savingTips => 'Saving Tips';

  @override
  String get reminders => 'Reminders';

  @override
  String get properties => 'Properties';

  @override
  String get budget => 'Budget';

  @override
  String get todaysTip => 'Today\'s Tip';

  @override
  String get basedOnYourUsage => 'Based on Your Usage';

  @override
  String get noRemindersSet => 'No reminders set. Tap + to add one.';

  @override
  String get paymentRemindersDue => 'Payment Reminders';

  @override
  String get myProperties => 'My Properties';

  @override
  String get noProperties =>
      'No properties yet. Tap + to add your first property.';

  @override
  String get maxPropertiesReached =>
      'You have reached the maximum of 5 properties.';

  @override
  String get setUpBudget => 'Set Up Budget';

  @override
  String get checkBackSoon => 'Check back soon for saving tips.';

  @override
  String get addMoreReadings => 'Add more readings to get personalized tips.';

  @override
  String get requestTimedOut => 'Request timed out. Please try again.';

  @override
  String get thisMonth => 'This Month';

  @override
  String get budgetStatus => 'Budget Status';

  @override
  String get addMeterReading => 'Add Meter Reading';

  @override
  String get consumptionHistory => 'Consumption History';

  @override
  String get electricHistory => 'Electric History';

  @override
  String get waterHistory => 'Water History';

  @override
  String get scanElectricMeter => 'Scan Electric Meter';

  @override
  String get scanWaterMeter => 'Scan Water Meter';

  @override
  String get manualInput => 'Manual input';

  @override
  String get cameraOcr => 'Camera OCR';

  @override
  String get viewUsage => 'View usage';

  @override
  String get noBudgetSet => 'No Budget Set';

  @override
  String get setBudgetPrompt =>
      'Set a monthly budget to track your spending limits.';

  @override
  String get profile => 'Profile';

  @override
  String get utilityRates => 'Utility Rates';

  @override
  String get aboutApp => 'About App';

  @override
  String get logout => 'Logout';

  @override
  String get manualMeterInput => 'Manual Meter Input';

  @override
  String get electricMeter => 'Electric Meter';

  @override
  String get waterMeter => 'Water Meter';

  @override
  String get enterLatestElectricReading =>
      'Enter your latest electric meter reading.';

  @override
  String get enterLatestWaterReading =>
      'Enter your latest water meter reading.';

  @override
  String get saveReading => 'Save Reading';

  @override
  String get saving => 'Saving...';

  @override
  String get lastReading => 'Last reading';

  @override
  String get noPreviousReading => 'No previous reading yet';

  @override
  String get currentRate => 'Current rate';

  @override
  String get pleaseEnterMeterReading => 'Please enter a meter reading';

  @override
  String get pleaseEnterValidNumber => 'Please enter a valid number';

  @override
  String get readingCannotBeNegative => 'Reading cannot be negative';

  @override
  String get newMeterCycle => 'New Meter Cycle?';

  @override
  String get newMeterCycleMessage =>
      'This reading is lower than your previous reading.\n\nOnly continue if your meter was replaced, reset, or you are starting a new cycle.';

  @override
  String get saveAsReset => 'Save as Reset';

  @override
  String get cancel => 'Cancel';

  @override
  String get readingSaved => 'Reading Saved';

  @override
  String get done => 'Done';

  @override
  String get savedAsNewMeterCycle => 'Saved as a new meter cycle.';

  @override
  String get noReadingsYet => 'No readings yet';

  @override
  String get noReadingsMessage =>
      'Scan or manually add your first meter reading to start building your usage history.';

  @override
  String get readingRecords => 'Reading Records';

  @override
  String get usageTrend => 'Usage Trend';

  @override
  String get latestEstimatedBill => 'Latest Estimated Bill';

  @override
  String get totalUsage => 'Total usage';

  @override
  String get averagePerReading => 'Average per reading';

  @override
  String get totalEstimatedCost => 'Total estimated cost';

  @override
  String get daily => 'Daily';

  @override
  String get weekly => 'Weekly';

  @override
  String get monthly => 'Monthly';

  @override
  String get spike => 'Spike';

  @override
  String get myProfile => 'My Profile';

  @override
  String get personalInformation => 'Personal Information';

  @override
  String get displayName => 'Display Name';

  @override
  String get pleaseEnterDisplayName => 'Please enter your display name';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get profileUpdatedSuccessfully => 'Profile updated successfully!';

  @override
  String get testingTools => 'Testing Tools';

  @override
  String get resetTestReadings => 'Reset Test Readings';

  @override
  String get resetReadingsDescription =>
      'Deletes saved meter readings only. Your profile and utility rates will stay unchanged.';

  @override
  String get resetReadings => 'Reset Readings';

  @override
  String get resetting => 'Resetting...';

  @override
  String get resetMeterReadingsTitle => 'Reset meter readings?';

  @override
  String get resetMeterReadingsMessage =>
      'This will remove all saved electric and water readings used for testing.\n\nYour utility rates and profile will not be deleted.\n\nThis action cannot be undone.';

  @override
  String get reset => 'Reset';

  @override
  String get testReadingsResetSuccessfully =>
      'Test readings reset successfully.';

  @override
  String get budgetAlertsHistory => 'Budget Alerts History';

  @override
  String get noThresholdEvents => 'No threshold events recorded yet.';

  @override
  String get failedToLoadHistory => 'Failed to load history. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String get viewHistory => 'View History';

  @override
  String get monthlyBudget => 'Monthly budget';

  @override
  String get electricBudget => 'Electric Budget';

  @override
  String get waterBudget => 'Water Budget';

  @override
  String get currentSpending => 'Current spending';

  @override
  String get saveBudget => 'Save Budget';

  @override
  String get budgetSavedSuccessfully => 'Budget saved successfully!';

  @override
  String get enterValidNumber => 'Enter a valid number';

  @override
  String get amountMustBeAtLeast => 'Amount must be at least ₱1.00';

  @override
  String get alertThresholdsInfo => 'You\'ll be alerted when spending reaches:';

  @override
  String get threshold75Label => 'Warning — approaching your limit';

  @override
  String get threshold90Label => 'High Warning — near your limit';

  @override
  String get threshold100Label => 'Over Budget — limit exceeded';

  @override
  String get notificationsDisabledBanner =>
      'Push notifications are disabled. Budget alerts will only appear in-app. Enable notifications in your device settings to receive push alerts.';

  @override
  String get paymentReminders => 'Payment Reminders';

  @override
  String get newReminder => 'New Reminder';

  @override
  String get editReminder => 'Edit Reminder';

  @override
  String get utilityType => 'Utility Type';

  @override
  String get dueDay => 'Due Day';

  @override
  String get advanceNotice => 'Advance Notice';

  @override
  String get saveReminder => 'Save';

  @override
  String get invalidDueDayMessage =>
      'Please choose a due date between 1 and 28 to ensure reminders fire every month.';

  @override
  String get billPaymentDueSoon => 'Bill Payment Due Soon';

  @override
  String electricDueInDays(int days) {
    return 'Your Electric bill is due in $days day(s).';
  }

  @override
  String waterDueInDays(int days) {
    return 'Your Water bill is due in $days day(s).';
  }

  @override
  String get deleteReminderConfirmTitle => 'Delete Reminder?';

  @override
  String get deleteReminderConfirmMessage =>
      'This reminder and its scheduled notification will be permanently removed.';

  @override
  String get delete => 'Delete';

  @override
  String get notificationPermissionRequired =>
      'Notification permission is required for reminders to work.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get newProperty => 'New Property';

  @override
  String get editProperty => 'Edit Property';

  @override
  String get propertyName => 'Property Name';

  @override
  String get propertyNameValidationError =>
      'Property name must be 1–40 characters.';

  @override
  String get save => 'Save';

  @override
  String get cannotDeleteDefaultProperty =>
      'You cannot delete your default property. Set another property as default first.';

  @override
  String get deletePropertyConfirmTitle => 'Delete Property?';

  @override
  String get deletePropertyConfirmMessage =>
      'All meter readings and budgets for this property will be permanently deleted. This action cannot be undone.';

  @override
  String get defaultBadge => 'Default';

  @override
  String get setAsDefault => 'Set as Default';

  @override
  String get edit => 'Edit';

  @override
  String get createFirstProperty =>
      'Create your first property to start tracking utility usage.';

  @override
  String get allTips => 'All Tips';

  @override
  String get electric => 'Electric';

  @override
  String get water => 'Water';

  @override
  String get general => 'General';

  @override
  String get checkBackSoonTips => 'Check back soon for saving tips.';

  @override
  String get failedToLoadReadings =>
      'Failed to load readings. Please try again.';

  @override
  String get noLoggedInUser => 'No logged-in user found.';

  @override
  String get notAuthenticated => 'Not authenticated.';

  @override
  String get noUserDataFound => 'No user data found.';

  @override
  String get googleProfilePhotoConnected => 'Google profile photo connected';

  @override
  String get usingDefaultAvatar => 'Using default profile avatar';

  @override
  String get failedToResetReadings => 'Failed to reset readings.';

  @override
  String get scanElectric => 'Scan Electric';

  @override
  String get scanWater => 'Scan Water';

  @override
  String get daysBefore => 'days before';

  @override
  String get confirm => 'Confirm';

  @override
  String get dueDayValidationError =>
      'Please choose a due date between 1 and 28 to ensure reminders fire every month.';

  @override
  String get deletePropertyWarning =>
      'All meter readings and budgets for this property will be permanently deleted.';

  @override
  String get monthlyEstimate => 'Monthly Estimate';

  @override
  String get consumption => 'Consumption';

  @override
  String get estimatedBill => 'Estimated Bill';

  @override
  String get history => 'History';

  @override
  String get meterReading => 'Meter Reading';

  @override
  String get previousReading => 'Previous Reading';

  @override
  String get signOut => 'Sign Out';

  @override
  String get signIn => 'Sign In';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get savingTipsTitle => 'Saving Tips';

  @override
  String get next => 'Next';

  @override
  String remindDaysBefore(int days) {
    return 'Remind $days days before';
  }

  @override
  String electricDueDayTitle(int day) {
    return 'Electric — Due day $day';
  }

  @override
  String waterDueDayTitle(int day) {
    return 'Water — Due day $day';
  }

  @override
  String get loading => 'Loading...';

  @override
  String get error => 'Error';

  @override
  String get budgetSetup => 'Budget Setup';

  @override
  String get currentReading => 'Current Reading';

  @override
  String get submitReading => 'Submit Reading';

  @override
  String get readingSubmitted => 'Reading submitted successfully.';

  @override
  String get confirmReset => 'Confirm Reset';

  @override
  String get resetWarning =>
      'All readings will be permanently deleted. This cannot be undone.';
}
