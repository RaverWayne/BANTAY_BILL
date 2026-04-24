import 'package:cloud_firestore/cloud_firestore.dart';

class MeterReadingModel {
  final String id;
  final String uid;
  final String meterType;
  final double reading;
  final double previousReading;
  final double consumption;
  final double rate;
  final double estimatedBill;
  final String source;
  final bool isReset;
  final String? resetReason;
  final DateTime createdAt;

  MeterReadingModel({
    required this.id,
    required this.uid,
    required this.meterType,
    required this.reading,
    required this.previousReading,
    required this.consumption,
    required this.rate,
    required this.estimatedBill,
    required this.source,
    required this.isReset,
    required this.resetReason,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'meterType': meterType,
      'reading': reading,
      'previousReading': previousReading,
      'consumption': consumption,
      'rate': rate,
      'estimatedBill': estimatedBill,
      'source': source,
      'isReset': isReset,
      'resetReason': resetReason,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory MeterReadingModel.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return MeterReadingModel(
      id: id,
      uid: data['uid'] ?? '',
      meterType: data['meterType'] ?? '',
      reading: (data['reading'] ?? 0).toDouble(),
      previousReading: (data['previousReading'] ?? 0).toDouble(),
      consumption: (data['consumption'] ?? 0).toDouble(),
      rate: (data['rate'] ?? 0).toDouble(),
      estimatedBill: (data['estimatedBill'] ?? 0).toDouble(),
      source: data['source'] ?? 'manual',
      isReset: data['isReset'] ?? false,
      resetReason: data['resetReason'],
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}