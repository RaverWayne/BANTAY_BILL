import 'package:cloud_firestore/cloud_firestore.dart';

class BudgetHistoryLogModel {
  final String id; // Firestore auto-generated
  final String uid;
  final String meterType; // 'electric' | 'water'
  final int thresholdPercent; // 75 | 90 | 100
  final double budgetAmount;
  final double spendingAtTrigger;
  final String month; // YYYY-MM
  final DateTime triggeredAt;

  BudgetHistoryLogModel({
    required this.id,
    required this.uid,
    required this.meterType,
    required this.thresholdPercent,
    required this.budgetAmount,
    required this.spendingAtTrigger,
    required this.month,
    required this.triggeredAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'meterType': meterType,
      'thresholdPercent': thresholdPercent,
      'budgetAmount': budgetAmount,
      'spendingAtTrigger': spendingAtTrigger,
      'month': month,
      'triggeredAt': Timestamp.fromDate(triggeredAt),
    };
  }

  factory BudgetHistoryLogModel.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return BudgetHistoryLogModel(
      id: id,
      uid: data['uid'] ?? '',
      meterType: data['meterType'] ?? '',
      thresholdPercent: (data['thresholdPercent'] ?? 0) as int,
      budgetAmount: (data['budgetAmount'] ?? 0.0).toDouble(),
      spendingAtTrigger: (data['spendingAtTrigger'] ?? 0.0).toDouble(),
      month: data['month'] ?? '',
      triggeredAt: data['triggeredAt'] is Timestamp
          ? (data['triggeredAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
