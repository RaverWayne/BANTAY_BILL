import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../Models/budget_model.dart';
import '../Models/budget_history_log_model.dart';
import 'logging_service.dart';

class BudgetService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Wraps a Firestore [future] in a 10-second timeout.
  ///
  /// Operations completing at exactly 10 seconds are allowed; only operations
  /// that *exceed* 10 seconds throw a [TimeoutException]. (Req 12.6)
  Future<T> _withTimeout<T>(Future<T> future) =>
      future.timeout(const Duration(seconds: 10));

  /// Returns the Firestore collection path for budgets scoped to a property.
  ///
  /// Example: `'users/uid123/properties/prop456/budgets'`
  String collectionPath(String uid, String propertyId) =>
      'users/$uid/properties/$propertyId/budgets';

  /// Saves (or updates) a monthly budget for the given user and property.
  ///
  /// Throws [ArgumentError] if [electricBudget] or [waterBudget] is negative.
  /// Uses `set` with `merge: true` so existing fields are preserved.
  Future<void> saveBudget({
    required String uid,
    required String propertyId,
    required double electricBudget,
    required double waterBudget,
    required String month, // YYYY-MM
  }) async {
    if (electricBudget < 0) {
      throw ArgumentError.value(
        electricBudget,
        'electricBudget',
        'electricBudget must be non-negative',
      );
    }
    if (waterBudget < 0) {
      throw ArgumentError.value(
        waterBudget,
        'waterBudget',
        'waterBudget must be non-negative',
      );
    }

    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('budgets')
        .doc(month);

    await _withTimeout(docRef.set(
      {
        'uid': uid,
        'electricBudget': electricBudget,
        'waterBudget': waterBudget,
        'month': month,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    ));
  }

  /// Returns the [BudgetModel] for the given user, property, and month, or
  /// `null` if no document exists.
  Future<BudgetModel?> getBudget({
    required String uid,
    required String propertyId,
    required String month,
  }) async {
    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('budgets')
        .doc(month);

    final snapshot = await _withTimeout(docRef.get());

    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }

    return BudgetModel.fromMap(
      id: snapshot.id,
      data: snapshot.data()!,
    );
  }

  /// Writes a new threshold-crossing event to
  /// `users/{uid}/properties/{propertyId}/budget_history/`
  /// using `add()` (auto-generated ID — never upserts).
  ///
  /// Errors are caught and logged via [LoggingService.error]; they are NOT
  /// rethrown so that normal operation continues.
  Future<void> logThresholdEvent({
    required String uid,
    required String propertyId,
    required String meterType,
    required int thresholdPercent,
    required double budgetAmount,
    required double spendingAtTrigger,
    required String month,
  }) async {
    try {
      final collectionRef = _firestore
          .collection('users')
          .doc(uid)
          .collection('properties')
          .doc(propertyId)
          .collection('budget_history');

      await _withTimeout(collectionRef.add({
        'uid': uid,
        'meterType': meterType,
        'thresholdPercent': thresholdPercent,
        'budgetAmount': budgetAmount,
        'spendingAtTrigger': spendingAtTrigger,
        'month': month,
        'triggeredAt': FieldValue.serverTimestamp(),
      }));
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to log threshold event for uid=$uid, propertyId=$propertyId, '
        'meterType=$meterType, threshold=$thresholdPercent%, month=$month',
        source: 'BudgetService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Returns all [BudgetHistoryLogModel] entries for the given user and
  /// property, ordered by `triggeredAt` descending (most recent first).
  Future<List<BudgetHistoryLogModel>> getAlertHistory({
    required String uid,
    required String propertyId,
  }) async {
    final query = await _withTimeout(_firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('budget_history')
        .orderBy('triggeredAt', descending: true)
        .get());

    return query.docs.map((doc) {
      return BudgetHistoryLogModel.fromMap(
        id: doc.id,
        data: doc.data(),
      );
    }).toList();
  }

  /// Returns a map of `meterType → [thresholdPercent, ...]` for all threshold
  /// events that have already been triggered for the given user, property, and
  /// month.
  ///
  /// Example: `{'electric': [75, 90], 'water': [75]}`
  Future<Map<String, List<int>>> getTriggeredThresholdsForMonth({
    required String uid,
    required String propertyId,
    required String month,
  }) async {
    final query = await _withTimeout(_firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('budget_history')
        .where('uid', isEqualTo: uid)
        .where('month', isEqualTo: month)
        .get());

    final Map<String, List<int>> result = {};

    for (final doc in query.docs) {
      final data = doc.data();
      final meterType = (data['meterType'] ?? '') as String;
      final thresholdPercent = (data['thresholdPercent'] ?? 0) as int;

      if (meterType.isNotEmpty) {
        result.putIfAbsent(meterType, () => []);
        result[meterType]!.add(thresholdPercent);
      }
    }

    return result;
  }
}
