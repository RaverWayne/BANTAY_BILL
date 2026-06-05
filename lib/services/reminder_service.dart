import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

import '../Models/reminder_model.dart';
import 'logging_service.dart';

/// Service responsible for CRUD operations on payment reminders and
/// scheduling/cancelling their local notifications.
///
/// Firestore path: users/{uid}/reminders/{reminderId}
///
/// Requirements: 4.2, 4.3, 4.4, 4.5, 4.6, 4.7, 5.1, 5.2, 5.3, 5.4, 5.5, 5.6
class ReminderService {
  static const String _channelId = 'bantaybill_budget_alerts';
  static const String _channelName = 'BantayBill Budget Alerts';

  final FirebaseFirestore _firestore;
  final FlutterLocalNotificationsPlugin _notifications;

  ReminderService({
    FirebaseFirestore? firestore,
    FlutterLocalNotificationsPlugin? notifications,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  /// Wraps a Firestore [future] in a 10-second timeout.
  ///
  /// Operations completing at exactly 10 seconds are allowed; only operations
  /// that *exceed* 10 seconds throw a [TimeoutException]. (Req 12.6)
  Future<T> _withTimeout<T>(Future<T> future) =>
      future.timeout(const Duration(seconds: 10));

  // ---------------------------------------------------------------------------
  // Validation helpers
  // ---------------------------------------------------------------------------

  /// Returns `true` if [dueDay] is in the valid range [1, 28].
  ///
  /// Due dates are capped at 28 to guarantee the reminder fires every month,
  /// including February. (Req 4.6)
  static bool isValidDueDay(int dueDay) => dueDay >= 1 && dueDay <= 28;

  // ---------------------------------------------------------------------------
  // Date calculation
  // ---------------------------------------------------------------------------

  /// Computes the next date on which a reminder notification should fire.
  ///
  /// Algorithm:
  ///   targetDay = dueDay - advanceDays
  ///   thisMonthTarget = DateTime(today.year, today.month, targetDay, 08:00)
  ///   if thisMonthTarget.isAfter(today) → return thisMonthTarget
  ///   else → return DateTime(today.year, today.month + 1, targetDay, 08:00)
  ///
  /// The returned [DateTime] is always in local time at 08:00. (Req 4.4)
  static DateTime computeNextReminderDate({
    required int dueDay,
    required int advanceDays,
    required DateTime today,
  }) {
    final int targetDay = dueDay - advanceDays;

    final DateTime thisMonthTarget =
        DateTime(today.year, today.month, targetDay, 8, 0);

    if (thisMonthTarget.isAfter(today)) {
      return thisMonthTarget;
    }

    // Schedule for next month; Dart handles month overflow automatically
    // e.g. DateTime(2024, 13, 5) → January 5, 2025
    return DateTime(today.year, today.month + 1, targetDay, 8, 0);
  }

  // ---------------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------------

  /// Creates a new reminder, persists it to Firestore, and schedules a
  /// local notification.
  ///
  /// Throws [ArgumentError] if [dueDay] is outside [1, 28]. (Req 4.6)
  Future<ReminderModel> createReminder({
    required String uid,
    required String propertyId,
    required String meterType,
    required int dueDay,
    required int advanceDays,
  }) async {
    if (!isValidDueDay(dueDay)) {
      throw ArgumentError(
        'Please choose a due date between 1 and 28 to ensure reminders fire every month.',
      );
    }

    final DateTime nextReminderDate = computeNextReminderDate(
      dueDay: dueDay,
      advanceDays: advanceDays,
      today: DateTime.now(),
    );

    final DocumentReference docRef =
        _firestore.collection('users').doc(uid).collection('reminders').doc();

    final ReminderModel reminder = ReminderModel(
      id: docRef.id,
      uid: uid,
      propertyId: propertyId,
      meterType: meterType,
      dueDay: dueDay,
      advanceDays: advanceDays,
      createdAt: DateTime.now(),
      nextReminderDate: nextReminderDate,
    );

    try {
      await _withTimeout(docRef.set(reminder.toMap()));
      LoggingService.info(
        'Reminder created: ${reminder.id}',
        source: 'ReminderService',
      );
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to save reminder to Firestore',
        source: 'ReminderService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }

    await _scheduleNotification(reminder);
    return reminder;
  }

  /// Updates an existing reminder: cancels the old notification, writes the
  /// updated document to Firestore, and schedules a new notification.
  /// (Req 6.4 — must complete within 2 seconds)
  Future<void> updateReminder({
    required ReminderModel existing,
    required int dueDay,
    required int advanceDays,
  }) async {
    if (!isValidDueDay(dueDay)) {
      throw ArgumentError(
        'Please choose a due date between 1 and 28 to ensure reminders fire every month.',
      );
    }

    // Cancel the previously scheduled notification first
    await _cancelNotification(existing);

    final DateTime nextReminderDate = computeNextReminderDate(
      dueDay: dueDay,
      advanceDays: advanceDays,
      today: DateTime.now(),
    );

    final ReminderModel updated = ReminderModel(
      id: existing.id,
      uid: existing.uid,
      propertyId: existing.propertyId,
      meterType: existing.meterType,
      dueDay: dueDay,
      advanceDays: advanceDays,
      createdAt: existing.createdAt,
      nextReminderDate: nextReminderDate,
    );

    try {
      await _withTimeout(_firestore
          .collection('users')
          .doc(existing.uid)
          .collection('reminders')
          .doc(existing.id)
          .set(updated.toMap()));

      LoggingService.info(
        'Reminder updated: ${existing.id}',
        source: 'ReminderService',
      );
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to update reminder in Firestore',
        source: 'ReminderService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }

    await _scheduleNotification(updated);
  }

  /// Cancels the scheduled notification and deletes the Firestore document.
  /// (Req 5.5, 6.5 — notification must be cancelled within 1 second)
  Future<void> deleteReminder(ReminderModel reminder) async {
    await _cancelNotification(reminder);

    try {
      await _withTimeout(_firestore
          .collection('users')
          .doc(reminder.uid)
          .collection('reminders')
          .doc(reminder.id)
          .delete());

      LoggingService.info(
        'Reminder deleted: ${reminder.id}',
        source: 'ReminderService',
      );
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to delete reminder from Firestore',
        source: 'ReminderService',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Returns all active reminders for the given [uid] and [propertyId].
  /// (Req 6.1)
  Future<List<ReminderModel>> getReminders({
    required String uid,
    required String propertyId,
  }) async {
    try {
      final QuerySnapshot snapshot = await _withTimeout(_firestore
          .collection('users')
          .doc(uid)
          .collection('reminders')
          .where('propertyId', isEqualTo: propertyId)
          .get());

      return snapshot.docs
          .map((doc) => ReminderModel.fromMap(
                id: doc.id,
                data: doc.data() as Map<String, dynamic>,
              ))
          .toList();
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to fetch reminders from Firestore',
        source: 'ReminderService',
        error: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  /// Reschedules all active reminders for [uid].
  ///
  /// Called exclusively on device restart via the BOOT_COMPLETED broadcast
  /// receiver. Must not be called during normal app launches. (Req 5.6)
  Future<void> rescheduleAllReminders(String uid) async {
    try {
      final QuerySnapshot snapshot = await _withTimeout(_firestore
          .collection('users')
          .doc(uid)
          .collection('reminders')
          .where('uid', isEqualTo: uid)
          .get());

      final List<ReminderModel> reminders = snapshot.docs
          .map((doc) => ReminderModel.fromMap(
                id: doc.id,
                data: doc.data() as Map<String, dynamic>,
              ))
          .toList();

      for (final reminder in reminders) {
        await _scheduleNotification(reminder);
      }

      LoggingService.info(
        'Rescheduled ${reminders.length} reminder(s) after device restart',
        source: 'ReminderService',
      );
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to reschedule reminders after device restart',
        source: 'ReminderService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Private notification helpers
  // ---------------------------------------------------------------------------

  /// Schedules a zonedSchedule notification for the given [reminder].
  ///
  /// - Title:   "Bill Payment Due Soon" (Req 5.1)
  /// - Body:    "Your {Electric|Water} bill is due in {advanceDays} day(s)."
  /// - Channel: bantaybill_budget_alerts (Req 5.2)
  /// - ID:      reminder.id.hashCode.abs() % 100000
  Future<void> _scheduleNotification(ReminderModel reminder) async {
    if (reminder.nextReminderDate == null) {
      LoggingService.warning(
        'Cannot schedule notification: nextReminderDate is null for ${reminder.id}',
        source: 'ReminderService',
      );
      return;
    }

    try {
      // Initialise timezone database (safe to call multiple times)
      tz.initializeTimeZones();
      final tz.Location localLocation = tz.local;

      final tz.TZDateTime scheduledDate = tz.TZDateTime.from(
        reminder.nextReminderDate!,
        localLocation,
      );

      // Skip scheduling if the date is in the past
      if (scheduledDate.isBefore(tz.TZDateTime.now(localLocation))) {
        LoggingService.warning(
          'Notification date is in the past for reminder ${reminder.id}; skipping.',
          source: 'ReminderService',
        );
        return;
      }

      final String utilityLabel =
          reminder.meterType == 'electric' ? 'Electric' : 'Water';
      final String title = 'Bill Payment Due Soon';
      final String body =
          'Your $utilityLabel bill is due in ${reminder.advanceDays} day(s).';

      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        _channelId,
        _channelName,
        importance: Importance.high,
        priority: Priority.high,
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails();

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final int notificationId = reminder.id.hashCode.abs() % 100000;

      await _notifications.zonedSchedule(
        notificationId,
        title,
        body,
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      LoggingService.info(
        'Notification scheduled for reminder ${reminder.id} at $scheduledDate',
        source: 'ReminderService',
      );
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to schedule notification for reminder ${reminder.id}',
        source: 'ReminderService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Cancels the scheduled notification associated with [reminder].
  Future<void> _cancelNotification(ReminderModel reminder) async {
    try {
      final int notificationId = reminder.id.hashCode.abs() % 100000;
      await _notifications.cancel(notificationId);

      LoggingService.info(
        'Notification cancelled for reminder ${reminder.id}',
        source: 'ReminderService',
      );
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to cancel notification for reminder ${reminder.id}',
        source: 'ReminderService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}
