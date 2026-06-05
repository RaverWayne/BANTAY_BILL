import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../Models/property_model.dart';

class PropertyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Wraps a Firestore [future] in a 10-second timeout.
  ///
  /// Operations completing at exactly 10 seconds are allowed; only operations
  /// that *exceed* 10 seconds throw a [TimeoutException]. (Req 12.6)
  Future<T> _withTimeout<T>(Future<T> future) =>
      future.timeout(const Duration(seconds: 10));

  // ---------------------------------------------------------------------------
  // Validation
  // ---------------------------------------------------------------------------

  /// Returns `true` if [name] is non-empty (after trimming) and at most 40 chars.
  static bool isValidPropertyName(String name) =>
      name.trim().isNotEmpty && name.trim().length <= 40;

  // ---------------------------------------------------------------------------
  // Path helpers
  // ---------------------------------------------------------------------------

  /// Returns the Firestore collection path for a property's meter readings.
  String meterReadingsPath(String uid, String propertyId) =>
      'users/$uid/properties/$propertyId/meter_readings';

  /// Returns the Firestore collection path for a property's budgets.
  String budgetsPath(String uid, String propertyId) =>
      'users/$uid/properties/$propertyId/budgets';

  // ---------------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------------

  /// Fetch all properties for [uid], ordered by creation time (ascending).
  Future<List<PropertyModel>> getProperties(String uid) async {
    final query = await _withTimeout(_firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .orderBy('createdAt', descending: false)
        .get());

    return query.docs.map((doc) {
      return PropertyModel.fromMap(id: doc.id, data: doc.data());
    }).toList();
  }

  /// Creates a new property for [uid].
  ///
  /// Throws a [StateError] if the user already has 5 properties (Req 7.1).
  Future<PropertyModel> createProperty({
    required String uid,
    required String name,
    bool isDefault = false,
  }) async {
    // Enforce max-5 limit (Req 7.1)
    final existing = await getProperties(uid);
    if (existing.length >= 5) {
      throw StateError(
        'You have reached the maximum of 5 properties.',
      );
    }

    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc();

    final now = DateTime.now();

    final property = PropertyModel(
      id: docRef.id,
      uid: uid,
      name: name.trim(),
      isDefault: isDefault,
      createdAt: now,
    );

    await _withTimeout(docRef.set({
      ...property.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    }));

    return property;
  }

  /// Renames an existing property document.
  Future<void> renameProperty({
    required String uid,
    required String propertyId,
    required String newName,
  }) async {
    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(propertyId);

    await _withTimeout(docRef.update({'name': newName.trim()}));
  }

  /// Sets [propertyId] as the default property for [uid].
  ///
  /// Uses a single batched write to:
  /// 1. Clear `isDefault` on the current default document.
  /// 2. Set `isDefault = true` on the target document.
  Future<void> setDefaultProperty({
    required String uid,
    required String propertyId,
  }) async {
    final propertiesRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties');

    // Find the existing default (if any) to clear it.
    final currentDefaultQuery = await _withTimeout(propertiesRef
        .where('isDefault', isEqualTo: true)
        .get());

    final batch = _firestore.batch();

    // Clear isDefault on any previous default docs.
    for (final doc in currentDefaultQuery.docs) {
      if (doc.id != propertyId) {
        batch.update(doc.reference, {'isDefault': false});
      }
    }

    // Set the new default.
    batch.update(propertiesRef.doc(propertyId), {'isDefault': true});

    await _withTimeout(batch.commit());
  }

  /// Deletes [property] and all its sub-collection documents.
  ///
  /// Guards: throws a [StateError] if [property.isDefault] is `true`.
  ///
  /// Deletes sub-collections (`meter_readings`, `budgets`, `budget_history`)
  /// in batches of ≤ 500 operations before deleting the parent document.
  Future<void> deleteProperty({
    required String uid,
    required PropertyModel property,
  }) async {
    if (property.isDefault) {
      throw StateError(
        'You cannot delete your default property. '
        'Set another property as default first.',
      );
    }

    final propertyRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(property.id);

    // Sub-collections to purge before deleting the parent.
    final subCollections = [
      'meter_readings',
      'budgets',
      'budget_history',
    ];

    for (final subCollection in subCollections) {
      await _deleteSubCollection(propertyRef.collection(subCollection));
    }

    // Finally delete the parent property document.
    await _withTimeout(propertyRef.delete());
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Fetches all documents in [collectionRef] and deletes them in batches of
  /// at most 500 operations each.
  Future<void> _deleteSubCollection(
    CollectionReference collectionRef,
  ) async {
    const int batchSize = 500;

    QuerySnapshot snapshot;
    do {
      snapshot = await collectionRef.limit(batchSize).get();

      if (snapshot.docs.isEmpty) break;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } while (snapshot.docs.length == batchSize);
  }
}
