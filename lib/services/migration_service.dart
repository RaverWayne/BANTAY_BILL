import 'package:cloud_firestore/cloud_firestore.dart';
import 'logging_service.dart';

/// Handles the one-time data migration from the Sprint 1-3 flat schema to the
/// Sprint 4 per-property schema.
///
/// Migration path:
///   users/{uid}/meter_readings/  →  users/{uid}/properties/{homeId}/meter_readings/
///   users/{uid}/budgets/         →  users/{uid}/properties/{homeId}/budgets/
///   users/{uid}/budget_history/  →  users/{uid}/properties/{homeId}/budget_history/
///
/// The old collections are **not** deleted — they remain as read-only backups.
/// The `migration_status/sprint4` document acts as an idempotency token so the
/// migration never runs more than once per account.
class MigrationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Maximum number of operations per Firestore batch (Firestore limit is 500;
  /// we use 499 to leave one slot for the property document creation).
  static const int _maxBatchOps = 499;

  /// Entry point called on every app launch after the user is authenticated.
  ///
  /// Reads `users/{uid}/migration_status/sprint4`; returns early if
  /// `completed == true`. Otherwise runs [_runSprint4Migration].
  Future<void> checkAndMigrate(String uid) async {
    try {
      final statusDoc = await _firestore
          .collection('users')
          .doc(uid)
          .collection('migration_status')
          .doc('sprint4')
          .get();

      if (statusDoc.data()?['completed'] == true) return;

      await _runSprint4Migration(uid);
    } catch (e, stackTrace) {
      LoggingService.error(
        'Migration check failed for uid=$uid',
        source: 'MigrationService',
        error: e,
        stackTrace: stackTrace,
      );
      // Do not rethrow — a failed migration check should not crash the app.
      // The status doc is never written on failure, so the migration will
      // re-run on the next launch.
    }
  }

  Future<void> _runSprint4Migration(String uid) async {
    // Step 1: Check if the properties sub-collection already has documents.
    // This guards against running the migration twice if the status doc write
    // failed on a previous attempt.
    final existingProps = await _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .limit(1)
        .get();

    if (existingProps.docs.isNotEmpty) {
      // Properties already exist — mark migration complete and return.
      await _markComplete(uid);
      return;
    }

    // Step 2: Read all existing documents from the old flat collections.
    final readings = await _firestore
        .collection('users')
        .doc(uid)
        .collection('meter_readings')
        .get();

    final budgets = await _firestore
        .collection('users')
        .doc(uid)
        .collection('budgets')
        .get();

    final history = await _firestore
        .collection('users')
        .doc(uid)
        .collection('budget_history')
        .get();

    // Step 3: Create the default "Home" property document reference.
    final propRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('properties')
        .doc(); // auto-generated ID

    // Step 4: Collect all destination document writes to copy.
    // Each entry is a (DocumentReference, data) pair.
    final List<MapEntry<DocumentReference, Map<String, dynamic>>> copies = [];

    for (final doc in readings.docs) {
      copies.add(MapEntry(
        propRef.collection('meter_readings').doc(doc.id),
        doc.data(),
      ));
    }
    for (final doc in budgets.docs) {
      copies.add(MapEntry(
        propRef.collection('budgets').doc(doc.id),
        doc.data(),
      ));
    }
    for (final doc in history.docs) {
      copies.add(MapEntry(
        propRef.collection('budget_history').doc(doc.id),
        doc.data(),
      ));
    }

    // Step 5: Write in chunks of _maxBatchOps.
    // The first batch also includes the property document creation (1 extra op),
    // so the first chunk holds at most _maxBatchOps - 1 copy operations.

    if (copies.isEmpty) {
      // No data to migrate — just create the property and mark complete.
      final batch = _firestore.batch();
      batch.set(propRef, {
        'uid': uid,
        'name': 'Home',
        'isDefault': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } else {
      // First batch: property doc + up to (_maxBatchOps - 1) copy ops.
      final int firstChunkSize = _maxBatchOps - 1;
      final WriteBatch firstBatch = _firestore.batch();

      firstBatch.set(propRef, {
        'uid': uid,
        'name': 'Home',
        'isDefault': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      final List<MapEntry<DocumentReference, Map<String, dynamic>>> firstChunk =
          copies.take(firstChunkSize).toList();

      for (final entry in firstChunk) {
        firstBatch.set(entry.key, entry.value);
      }

      await firstBatch.commit();

      // Remaining batches: up to _maxBatchOps copy ops each.
      final List<MapEntry<DocumentReference, Map<String, dynamic>>> remaining =
          copies.skip(firstChunkSize).toList();

      for (int i = 0; i < remaining.length; i += _maxBatchOps) {
        final chunk = remaining.skip(i).take(_maxBatchOps).toList();
        final WriteBatch batch = _firestore.batch();
        for (final entry in chunk) {
          batch.set(entry.key, entry.value);
        }
        await batch.commit();
      }
    }

    // Step 6: Mark the migration as complete.
    // Old collections are intentionally NOT deleted — they remain as backups.
    await _markComplete(uid);
  }

  /// Writes `completed: true` and `completedAt` to
  /// `users/{uid}/migration_status/sprint4`.
  Future<void> _markComplete(String uid) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('migration_status')
        .doc('sprint4')
        .set({
      'completed': true,
      'completedAt': FieldValue.serverTimestamp(),
    });
  }
}
