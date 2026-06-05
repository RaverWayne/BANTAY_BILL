import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'logging_service.dart';

/// Service responsible for scheduling and dispatching local push notifications
/// via the `flutter_local_notifications` package.
///
/// Handles:
/// - Android notification channel creation (Req 5.5)
/// - Permission requests and checks (Req 5.2, 5.3)
/// - Budget threshold alert dispatch (Req 5.1)
/// - In-memory deduplication to prevent duplicate notifications (Req 5.4)
class NotificationService {
  static const String _channelId = 'bantaybill_budget_alerts';
  static const String _channelName = 'BantayBill Budget Alerts';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // In-memory deduplication: key = '{YYYY-MM}_{meterType}_{threshold}'
  final Map<String, bool> _shownNotifications = {};

  /// Initialises the `FlutterLocalNotificationsPlugin` and creates the Android
  /// notification channel with high importance.
  Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(initSettings);

    // Create the Android notification channel with high importance (Req 5.5)
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      importance: Importance.high,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Requests notification permissions from the OS.
  ///
  /// On Android 13+ this triggers the POST_NOTIFICATIONS runtime permission
  /// dialog. On iOS this triggers the standard permission request sheet.
  Future<void> requestPermissions() async {
    try {
      // Android 13+ (API 33+)
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      // iOS
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to request notification permissions',
        source: 'NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Returns `true` if the app currently has permission to display
  /// notifications, `false` otherwise.
  Future<bool> hasPermission() async {
    try {
      // Android
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final bool? granted =
            await androidImpl.areNotificationsEnabled();
        return granted ?? false;
      }

      // iOS
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (iosImpl != null) {
        final NotificationsEnabledOptions? permissions =
            await iosImpl.checkPermissions();
        return permissions?.isEnabled ?? false;
      }

      // Fallback for other platforms — assume permitted
      return true;
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to check notification permission status',
        source: 'NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Dispatches a local budget alert notification.
  ///
  /// Builds a deduplication key `'{month}_{meterType}_{thresholdPercent}'`
  /// and skips dispatch if the key is already in [_shownNotifications].
  /// Otherwise, shows the notification and marks the key as shown (Req 5.4).
  Future<void> showBudgetAlert({
    required String meterType,
    required int thresholdPercent,
    required double spending,
    required String month,
  }) async {
    final String dedupKey = '${month}_${meterType}_$thresholdPercent';

    // Skip if already shown for this month/type/threshold (Req 5.4)
    if (_shownNotifications[dedupKey] == true) {
      return;
    }

    try {
      final String utilityLabel =
          meterType == 'electric' ? 'Electric' : 'Water';
      final String title =
          '$utilityLabel budget $thresholdPercent% reached';
      final String body =
          '₱${spending.toStringAsFixed(2)} spent — $thresholdPercent% of your $utilityLabel budget.';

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

      // Use a stable notification ID derived from the dedup key components
      final int notificationId =
          dedupKey.hashCode.abs() % 100000;

      await _plugin.show(
        notificationId,
        title,
        body,
        notificationDetails,
      );

      // Mark as shown only after successful dispatch
      _shownNotifications[dedupKey] = true;
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to show budget alert notification for '
        'meterType=$meterType, threshold=$thresholdPercent%, month=$month',
        source: 'NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Populates [_shownNotifications] from already-triggered thresholds loaded
  /// from Firestore, so that notifications are not re-sent after an app
  /// restart (Req 5.4).
  ///
  /// Called during `BudgetProvider.loadBudgetData` after fetching
  /// `getTriggeredThresholdsForMonth`.
  ///
  /// [triggeredThresholds] — map of `meterType → [thresholdPercent, ...]`
  /// [month] — the current calendar month in `YYYY-MM` format
  void seedShownNotifications(
    Map<String, List<int>> triggeredThresholds,
    String month,
  ) {
    triggeredThresholds.forEach((meterType, thresholds) {
      for (final int threshold in thresholds) {
        final String dedupKey = '${month}_${meterType}_$threshold';
        _shownNotifications[dedupKey] = true;
      }
    });
  }
}
