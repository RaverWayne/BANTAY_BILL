import 'package:cloud_firestore/cloud_firestore.dart';

class PropertyModel {
  final String id;
  final String uid;
  final String name; // max 40 chars, non-empty
  final bool isDefault;
  final DateTime createdAt;

  PropertyModel({
    required this.id,
    required this.uid,
    required this.name,
    required this.isDefault,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'isDefault': isDefault,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory PropertyModel.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return PropertyModel(
      id: id,
      uid: data['uid'] ?? '',
      name: data['name'] ?? '',
      isDefault: data['isDefault'] ?? false,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  PropertyModel copyWith({String? name, bool? isDefault}) {
    return PropertyModel(
      id: id,
      uid: uid,
      name: name ?? this.name,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt,
    );
  }
}
