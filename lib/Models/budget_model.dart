import 'package:cloud_firestore/cloud_firestore.dart';

class BudgetModel {
  final String id; // YYYY-MM (document ID)
  final String uid;
  final double electricBudget;
  final double waterBudget;
  final String month; // YYYY-MM
  final DateTime createdAt;
  final DateTime updatedAt;

  BudgetModel({
    required this.id,
    required this.uid,
    required this.electricBudget,
    required this.waterBudget,
    required this.month,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'electricBudget': electricBudget,
      'waterBudget': waterBudget,
      'month': month,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory BudgetModel.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return BudgetModel(
      id: id,
      uid: data['uid'] ?? '',
      electricBudget: (data['electricBudget'] ?? 0.0).toDouble(),
      waterBudget: (data['waterBudget'] ?? 0.0).toDouble(),
      month: data['month'] ?? '',
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
