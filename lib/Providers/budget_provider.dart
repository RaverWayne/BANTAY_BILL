import 'package:flutter/material.dart';

import '../Models/budget_model.dart';
import '../services/budget_service.dart';
import '../services/logging_service.dart';
import '../services/meter_service.dart';
import '../services/notification_service.dart';

/// Computes the set of thresholds (from [75, 90, 100]) that are newly
/// triggered given [spending], [budget], and the set of [alreadyTriggered]
/// thresholds for the current month.
///
/// Extracted as a pure function to enable property-based testing without
/// mocking Firestore (see test/threshold_logic_test.dart).
///
/// Returns an empty list when [budget] is zero to guard against division by
/// zero.
List<int> computeNewThresholds({
  required double spending,
  required double budget,
  required List<int> alreadyTriggered,
}) {
  if (budget <= 0) return [];

  const List<int> thresholds = [75, 90, 100];
  final double percent = (spending / budget) * 100;
  final List<int> newThresholds = [];

  for (final int threshold in thresholds) {
    if (percent >= threshold && !alreadyTriggered.contains(threshold)) {
      newThresholds.add(threshold);
    }
  }

  return newThresholds;
}

/// Rounds [value] to one decimal place using the same formula as the
/// spending-percentage display.
///
/// Extracted as a pure function to enable property-based testing
/// (see test/budget_provider_test.dart, Property 12).
double roundToOneDecimal(double value) {
  return double.parse(value.toStringAsFixed(1));
}

class BudgetProvider with ChangeNotifier {
  final BudgetService _budgetService = BudgetService();
  final MeterService _meterService = MeterService();
  final NotificationService _notificationService = NotificationService();

  // ── State fields ──────────────────────────────────────────────────────────

  BudgetModel? _currentBudget;
  double _electricSpending = 0.0;
  double _waterSpending = 0.0;
  bool _isLoading = false;
  String _errorMessage = '';

  // ── Getters ───────────────────────────────────────────────────────────────

  BudgetModel? get currentBudget => _currentBudget;
  double get electricSpending => _electricSpending;
  double get waterSpending => _waterSpending;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  /// Spending as a percentage of the electric budget, rounded to 1 decimal.
  /// Returns 0.0 when no budget is set or the budget is zero (guards against
  /// division by zero — Req 2.2).
  double get electricSpendingPercent {
    final double budget = _currentBudget?.electricBudget ?? 0.0;
    if (budget <= 0) return 0.0;
    return roundToOneDecimal((_electricSpending / budget) * 100);
  }

  /// Spending as a percentage of the water budget, rounded to 1 decimal.
  /// Returns 0.0 when no budget is set or the budget is zero (guards against
  /// division by zero — Req 2.2).
  double get waterSpendingPercent {
    final double budget = _currentBudget?.waterBudget ?? 0.0;
    if (budget <= 0) return 0.0;
    return roundToOneDecimal((_waterSpending / budget) * 100);
  }

  // ── Public methods ────────────────────────────────────────────────────────

  /// Loads budget and spending data for [uid] and [propertyId] for the current
  /// calendar month, runs threshold detection, and dispatches notifications for
  /// any newly crossed thresholds.
  ///
  /// Satisfies Req 2.1, 2.4, 2.5, 3.1–3.5, 5.4.
  Future<void> loadBudgetData(
    String uid, {
    required String propertyId,
  }) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final DateTime now = DateTime.now();
      final String currentMonth =
          '${now.year}-${now.month.toString().padLeft(2, '0')}';

      // 1. Fetch budget document for the current month
      _currentBudget = await _budgetService.getBudget(
        uid: uid,
        propertyId: propertyId,
        month: currentMonth,
      );

      // 2. Fetch monthly estimated bills for both utility types
      _electricSpending = await _meterService.getMonthlyEstimatedBill(
        uid: uid,
        propertyId: propertyId,
        meterType: 'electric',
        month: now,
      );

      _waterSpending = await _meterService.getMonthlyEstimatedBill(
        uid: uid,
        propertyId: propertyId,
        meterType: 'water',
        month: now,
      );

      // 3. Fetch already-triggered thresholds for the current month
      final Map<String, List<int>> triggeredMap =
          await _budgetService.getTriggeredThresholdsForMonth(
        uid: uid,
        propertyId: propertyId,
        month: currentMonth,
      );

      // 4. Seed the notification service so it won't re-send already-shown
      //    notifications after an app restart (Req 5.4)
      _notificationService.seedShownNotifications(triggeredMap, currentMonth);

      // 5. Run threshold detection for each utility type
      if (_currentBudget != null) {
        final Map<String, double> budgets = {
          'electric': _currentBudget!.electricBudget,
          'water': _currentBudget!.waterBudget,
        };
        final Map<String, double> spendings = {
          'electric': _electricSpending,
          'water': _waterSpending,
        };

        for (final String meterType in ['electric', 'water']) {
          final double budget = budgets[meterType]!;
          final double spending = spendings[meterType]!;
          final List<int> alreadyTriggered =
              triggeredMap[meterType] ?? [];

          final List<int> newThresholds = computeNewThresholds(
            spending: spending,
            budget: budget,
            alreadyTriggered: alreadyTriggered,
          );

          for (final int threshold in newThresholds) {
            // Log the threshold event to Firestore (Req 3.6, 7.1)
            await _budgetService.logThresholdEvent(
              uid: uid,
              propertyId: propertyId,
              meterType: meterType,
              thresholdPercent: threshold,
              budgetAmount: budget,
              spendingAtTrigger: spending,
              month: currentMonth,
            );

            // Dispatch local push notification (Req 5.1)
            await _notificationService.showBudgetAlert(
              meterType: meterType,
              thresholdPercent: threshold,
              spending: spending,
              month: currentMonth,
            );
          }
        }
      }
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to load budget data for uid=$uid, propertyId=$propertyId',
        source: 'BudgetProvider',
        error: e,
        stackTrace: stackTrace,
      );
      _errorMessage = 'Failed to load budget data. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Saves a budget for [uid] and [propertyId], then reloads all budget data.
  ///
  /// Satisfies Req 1.4, 1.6.
  Future<void> saveBudget({
    required String uid,
    required String propertyId,
    required double electricBudget,
    required double waterBudget,
    required String month,
  }) async {
    try {
      await _budgetService.saveBudget(
        uid: uid,
        propertyId: propertyId,
        electricBudget: electricBudget,
        waterBudget: waterBudget,
        month: month,
      );
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to save budget for uid=$uid, propertyId=$propertyId, month=$month',
        source: 'BudgetProvider',
        error: e,
        stackTrace: stackTrace,
      );
      _errorMessage = 'Failed to save budget. Please try again.';
      notifyListeners();
      return;
    }

    // Reload to reflect the newly saved budget and re-run threshold detection
    await loadBudgetData(uid, propertyId: propertyId);
  }

  /// Alias for [loadBudgetData]. Refreshes spending and budget state for [uid].
  ///
  /// Satisfies Req 2.4.
  Future<void> refreshSpending(
    String uid, {
    required String propertyId,
  }) async {
    await loadBudgetData(uid, propertyId: propertyId);
  }

  /// Clears any displayed error message.
  void clearError() {
    _errorMessage = '';
    notifyListeners();
  }
}
