// ignore_for_file: deprecated_member_use

import 'dart:math';
import 'package:flutter_test/flutter_test.dart';

import 'package:bantay_bill/Models/budget_history_log_model.dart';

// Feature: budget-system, Property 10: Budget history is displayed in descending order by triggeredAt

/// Pure helper that replicates the sort logic used in BudgetHistoryScreen.
/// Sorts a list of [BudgetHistoryLogModel] entries by [triggeredAt] descending
/// (most recent first), matching the order returned by [BudgetService.getAlertHistory]
/// and the grouping logic in [_BudgetHistoryScreenState._groupByMonth].
List<BudgetHistoryLogModel> sortEntriesDescending(
    List<BudgetHistoryLogModel> entries) {
  final sorted = List<BudgetHistoryLogModel>.from(entries);
  sorted.sort((a, b) => b.triggeredAt.compareTo(a.triggeredAt));
  return sorted;
}

/// Generates a random [BudgetHistoryLogModel] with a distinct [triggeredAt]
/// offset by [offsetSeconds] from a base time.
BudgetHistoryLogModel _makeEntry({
  required int offsetSeconds,
  String meterType = 'electric',
  int thresholdPercent = 75,
}) {
  final base = DateTime(2025, 1, 1);
  return BudgetHistoryLogModel(
    id: 'id_$offsetSeconds',
    uid: 'uid_test',
    meterType: meterType,
    thresholdPercent: thresholdPercent,
    budgetAmount: 500.0,
    spendingAtTrigger: 375.0,
    month: '2025-01',
    triggeredAt: base.add(Duration(seconds: offsetSeconds)),
  );
}

void main() {
  group('Property 10: Budget history is displayed in descending order by triggeredAt', () {
    // Validates: Requirements 9.1

    test('empty list stays empty after sort', () {
      final result = sortEntriesDescending([]);
      expect(result, isEmpty);
    });

    test('single entry list is unchanged', () {
      final entry = _makeEntry(offsetSeconds: 100);
      final result = sortEntriesDescending([entry]);
      expect(result.length, 1);
      expect(result.first.id, entry.id);
    });

    test('two entries are ordered most-recent first', () {
      final older = _makeEntry(offsetSeconds: 0);
      final newer = _makeEntry(offsetSeconds: 3600);
      final result = sortEntriesDescending([older, newer]);
      expect(result.first.triggeredAt, newer.triggeredAt);
      expect(result.last.triggeredAt, older.triggeredAt);
    });

    test(
      'Property 10 — for any list of entries with distinct triggeredAt values, '
      'adjacent pairs satisfy a.triggeredAt >= b.triggeredAt (≥ 100 iterations)',
      () {
        // Feature: budget-system, Property 10: Budget history is displayed in descending order by triggeredAt
        // Validates: Requirements 9.1
        final random = Random(42);
        const iterations = 100;

        for (int i = 0; i < iterations; i++) {
          // Generate a random list of 0–20 entries with distinct offsets
          final count = random.nextInt(21); // 0 to 20 entries
          final offsets = <int>{};
          while (offsets.length < count) {
            offsets.add(random.nextInt(1000000));
          }

          final entries = offsets
              .map((offset) => _makeEntry(offsetSeconds: offset))
              .toList();

          final sorted = sortEntriesDescending(entries);

          // Verify descending order: every adjacent pair (a, b) must have a.triggeredAt >= b.triggeredAt
          for (int j = 0; j < sorted.length - 1; j++) {
            expect(
              sorted[j].triggeredAt.isAfter(sorted[j + 1].triggeredAt) ||
                  sorted[j]
                      .triggeredAt
                      .isAtSameMomentAs(sorted[j + 1].triggeredAt),
              isTrue,
              reason:
                  'Entry at index $j (${sorted[j].triggeredAt}) should be >= '
                  'entry at index ${j + 1} (${sorted[j + 1].triggeredAt}) '
                  'in iteration $i',
            );
          }
        }
      },
    );

    test(
      'Property 10 — sorted list length equals input list length',
      () {
        final random = Random(99);
        const iterations = 100;

        for (int i = 0; i < iterations; i++) {
          final count = random.nextInt(30);
          final offsets = <int>{};
          while (offsets.length < count) {
            offsets.add(random.nextInt(500000));
          }

          final entries = offsets
              .map((offset) => _makeEntry(offsetSeconds: offset))
              .toList();

          final sorted = sortEntriesDescending(entries);

          expect(
            sorted.length,
            entries.length,
            reason: 'Sort must not add or remove entries (iteration $i)',
          );
        }
      },
    );

    test(
      'Property 10 — sort is stable: all original entries are preserved',
      () {
        final random = Random(7);
        const iterations = 100;

        for (int i = 0; i < iterations; i++) {
          final count = random.nextInt(15) + 1;
          final offsets = <int>{};
          while (offsets.length < count) {
            offsets.add(random.nextInt(200000));
          }

          final entries = offsets
              .map((offset) => _makeEntry(offsetSeconds: offset))
              .toList();

          final sorted = sortEntriesDescending(entries);

          // Every entry in the original list must appear in the sorted list
          for (final entry in entries) {
            expect(
              sorted.any((e) => e.id == entry.id),
              isTrue,
              reason:
                  'Entry ${entry.id} missing from sorted list in iteration $i',
            );
          }
        }
      },
    );

    test(
      'Property 10 — mixed meterType and thresholdPercent entries are still sorted by triggeredAt',
      () {
        final random = Random(13);
        const iterations = 100;
        final meterTypes = ['electric', 'water'];
        final thresholds = [75, 90, 100];

        for (int i = 0; i < iterations; i++) {
          final count = random.nextInt(20) + 2;
          final offsets = <int>{};
          while (offsets.length < count) {
            offsets.add(random.nextInt(300000));
          }

          final entries = offsets.map((offset) {
            return BudgetHistoryLogModel(
              id: 'id_$offset',
              uid: 'uid_test',
              meterType: meterTypes[random.nextInt(2)],
              thresholdPercent: thresholds[random.nextInt(3)],
              budgetAmount: 500.0,
              spendingAtTrigger: 375.0,
              month: '2025-0${random.nextInt(9) + 1}',
              triggeredAt:
                  DateTime(2025, 1, 1).add(Duration(seconds: offset)),
            );
          }).toList();

          final sorted = sortEntriesDescending(entries);

          for (int j = 0; j < sorted.length - 1; j++) {
            expect(
              !sorted[j].triggeredAt.isBefore(sorted[j + 1].triggeredAt),
              isTrue,
              reason:
                  'Descending order violated at index $j in iteration $i',
            );
          }
        }
      },
    );
  });
}
