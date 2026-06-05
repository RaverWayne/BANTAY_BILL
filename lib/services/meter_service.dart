import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../Models/meter_reading_model.dart';
import 'utility_rate_service.dart';

class MeterService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UtilityRateService _utilityRateService = UtilityRateService();

  /// Wraps a Firestore [future] in a 10-second timeout.
  ///
  /// Operations completing at exactly 10 seconds are allowed; only operations
  /// that *exceed* 10 seconds throw a [TimeoutException]. (Req 12.6)
  Future<T> _withTimeout<T>(Future<T> future) =>
      future.timeout(const Duration(seconds: 10));

  double getRateForMeterType(String meterType) {
    switch (meterType) {
      case 'electric':
        return 12.0;
      case 'water':
        return 40.0;
      default:
        return 0.0;
    }
  }

  // ignore: unused_element
  String _dailyDocId(String meterType, DateTime date) {
    return '${meterType}_${date.year}_${date.month}_${date.day}';
  }

  /// Returns the Firestore collection path for meter readings scoped to a property.
  String collectionPath(String uid, String propertyId) =>
      'users/$uid/properties/$propertyId/meter_readings';

  Future<void> resetAllReadings(String uid, {required String propertyId}) async {
    final collection = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('meter_readings');

    final snapshot = await _withTimeout(collection.get());

    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await _withTimeout(batch.commit());
  }

  Future<MeterReadingModel?> getLatestReading({
    required String uid,
    required String propertyId,
    required String meterType,
  }) async {
    final query = await _withTimeout(_firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('meter_readings')
        .where('meterType', isEqualTo: meterType)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .get());

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;

    return MeterReadingModel.fromMap(
      id: doc.id,
      data: doc.data(),
    );
  }

  Future<MeterReadingModel?> getPreviousReadingBeforeToday({
    required String uid,
    required String propertyId,
    required String meterType,
    required DateTime today,
  }) async {
    final startOfDay = DateTime(today.year, today.month, today.day);

    final query = await _withTimeout(_firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('meter_readings')
        .where('meterType', isEqualTo: meterType)
        .where('createdAt', isLessThan: Timestamp.fromDate(startOfDay))
        .orderBy('createdAt', descending: true)
        .limit(1)
        .get());

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;

    return MeterReadingModel.fromMap(
      id: doc.id,
      data: doc.data(),
    );
  }

  Future<List<MeterReadingModel>> getAllReadings({
    required String uid,
    required String propertyId,
    required String meterType,
  }) async {
    final query = await _withTimeout(_firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('meter_readings')
        .where('meterType', isEqualTo: meterType)
        .orderBy('createdAt', descending: true)
        .get());

    return query.docs.map((doc) {
      return MeterReadingModel.fromMap(
        id: doc.id,
        data: doc.data(),
      );
    }).toList();
  }

  Future<double> getMonthlyEstimatedBill({
    required String uid,
    required String propertyId,
    required String meterType,
    required DateTime month,
  }) async {
    final startOfMonth = DateTime(month.year, month.month, 1);
    final startOfNextMonth = DateTime(month.year, month.month + 1, 1);

    final query = await _withTimeout(_firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('meter_readings')
        .where('meterType', isEqualTo: meterType)
        .where(
          'createdAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth),
        )
        .where(
          'createdAt',
          isLessThan: Timestamp.fromDate(startOfNextMonth),
        )
        .get());

    double total = 0;

    for (final doc in query.docs) {
      final data = doc.data();
      final bill = data['estimatedBill'];

      if (bill is int) {
        total += bill.toDouble();
      } else if (bill is double) {
        total += bill;
      }
    }

    return total;
  }

  Future<MeterReadingModel> saveManualReading({
    required String uid,
    required String propertyId,
    required String meterType,
    required double reading,
    bool allowReset = false,
    String? resetReason,
  }) async {
    final now = DateTime.now();

    final previousReadingBeforeToday = await getPreviousReadingBeforeToday(
      uid: uid,
      propertyId: propertyId,
      meterType: meterType,
      today: now,
    );

    final previousValue = previousReadingBeforeToday?.reading ?? 0.0;
    final bool isLowerThanPrevious =
        previousReadingBeforeToday != null && reading < previousValue;

    if (isLowerThanPrevious && !allowReset) {
      throw 'LOWER_THAN_PREVIOUS';
    }

    final bool isReset = isLowerThanPrevious && allowReset;

    final previousReading = isReset ? 0.0 : previousValue;
    final consumption = reading - previousReading;

    if (consumption < 0) {
      throw 'Current reading cannot be lower than previous reading.';
    }

    double rate;

    try {
      rate = await _utilityRateService.getRate(meterType);
    } catch (_) {
      rate = getRateForMeterType(meterType);
    }

    final estimatedBill = consumption * rate;

    // final docId = _dailyDocId(meterType, now); // For Normal App
    final docId = '${meterType}_${now.millisecondsSinceEpoch}'; // For Testing to allow multiple entries per day

    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId)
        .collection('meter_readings')
        .doc(docId);

    final meterReading = MeterReadingModel(
      id: docRef.id,
      uid: uid,
      meterType: meterType,
      reading: reading,
      previousReading: previousReading,
      consumption: consumption,
      rate: rate,
      estimatedBill: estimatedBill,
      source: 'manual',
      isReset: isReset,
      resetReason: isReset ? (resetReason ?? 'meter_reset') : null,
      createdAt: now,
    );

    await _withTimeout(docRef.set(meterReading.toMap(), SetOptions(merge: true)));

    return meterReading;
  }
}
