import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a payment reminder stored at:
/// Firestore path: users/{uid}/reminders/{reminderId}
class ReminderModel {
  final String id;
  final String uid;
  final String propertyId;
  final String meterType;         // 'electric' | 'water'
  final int dueDay;               // 1–28
  final int advanceDays;          // 1, 3, 5, or 7
  final DateTime createdAt;
  final DateTime? nextReminderDate;

  ReminderModel({
    required this.id,
    required this.uid,
    required this.propertyId,
    required this.meterType,
    required this.dueDay,
    required this.advanceDays,
    required this.createdAt,
    this.nextReminderDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'propertyId': propertyId,
      'meterType': meterType,
      'dueDay': dueDay,
      'advanceDays': advanceDays,
      'createdAt': Timestamp.fromDate(createdAt),
      'nextReminderDate': nextReminderDate != null
          ? Timestamp.fromDate(nextReminderDate!)
          : null,
    };
  }

  factory ReminderModel.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return ReminderModel(
      id: id,
      uid: data['uid'] ?? '',
      propertyId: data['propertyId'] ?? '',
      meterType: data['meterType'] ?? '',
      dueDay: (data['dueDay'] ?? 1) as int,
      advanceDays: (data['advanceDays'] ?? 1) as int,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      nextReminderDate: data['nextReminderDate'] is Timestamp
          ? (data['nextReminderDate'] as Timestamp).toDate()
          : null,
    );
  }
}
