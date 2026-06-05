import '../Models/meter_reading_model.dart';
import '../Models/tip_model.dart';
import '../data/tips_data.dart';
import '../services/logging_service.dart';
import '../services/meter_service.dart';

/// Service layer for the Energy & Water Saving Tips feature.
///
/// Provides tip retrieval, grouping, daily selection, description truncation,
/// and personalised recommendations derived from consumption history.
class TipsService {
  final MeterService _meterService;

  TipsService({MeterService? meterService})
      : _meterService = meterService ?? MeterService();

  // ─── Core tip accessors ─────────────────────────────────────────────────

  /// Returns the full list of all bundled tips.
  /// Tips are available offline — no network call required (Requirement 1.5).
  List<TipModel> getAllTips() => TipsData.allTips;

  /// Groups [tips] by their [TipModel.category] field.
  ///
  /// Returns a map whose keys are category strings (e.g. `'Electric'`,
  /// `'Water'`, `'General'`) and whose values are the tips belonging to
  /// each category, in the original order.
  Map<String, List<TipModel>> groupTipsByCategory(List<TipModel> tips) {
    final result = <String, List<TipModel>>{};
    for (final tip in tips) {
      result.putIfAbsent(tip.category, () => []).add(tip);
    }
    return result;
  }

  // ─── Daily tip selection ─────────────────────────────────────────────────

  /// Returns the deterministic tip for [date] from [tips].
  ///
  /// Algorithm: `dayOfYear(date) % tips.length`
  /// This guarantees the same tip is shown to all users on the same calendar
  /// date (Requirement 2.5).
  ///
  /// Throws [ArgumentError] if [tips] is empty.
  TipModel getTipOfDay(DateTime date, List<TipModel> tips) {
    if (tips.isEmpty) {
      throw ArgumentError('tips list must not be empty');
    }
    final dayOfYear = _dayOfYear(date);
    return tips[dayOfYear % tips.length];
  }

  /// Calculates the 1-based day-of-year for [date].
  int _dayOfYear(DateTime date) {
    final startOfYear = DateTime(date.year, 1, 1);
    return date.difference(startOfYear).inDays + 1;
  }

  // ─── Description truncation ──────────────────────────────────────────────

  /// Truncates [text] to at most [maxLength] characters.
  ///
  /// If [text] exceeds [maxLength], the returned string has exactly
  /// [maxLength] characters and ends with the ellipsis character `'…'`
  /// (a single Unicode character, U+2026), replacing the last character of
  /// the allowed length.
  ///
  /// If [text.length] <= [maxLength], the original string is returned
  /// unchanged (Requirement 2.3).
  String truncateDescription(String text, int maxLength) {
    if (maxLength <= 0) return '';
    if (text.length <= maxLength) return text;
    // Replace the last slot with the ellipsis so the result length == maxLength
    return '${text.substring(0, maxLength - 1)}…';
  }

  // ─── Personalised recommendations ───────────────────────────────────────

  /// Returns up to 3 personalised tips based on the User's consumption history
  /// for the last 3 months.
  ///
  /// Algorithm:
  /// 1. Fetch all readings via [MeterService] for the last 3 calendar months.
  /// 2. Compute the average monthly consumption for electric and for water.
  /// 3. Select the utility with the higher average; default to electric on tie.
  /// 4. Return the top 3 tips whose [TipModel.utilityType] matches the winning
  ///    utility (i.e. `utilityType == 'electric'` or `utilityType == 'water'`).
  /// 5. Return an empty list if fewer than 1 month of data is available.
  ///
  /// Any error is caught, logged via [LoggingService], and an empty list is
  /// returned (Requirements 3.1–3.5).
  ///
  /// NOTE: [propertyId] is accepted here and will be forwarded to
  /// [MeterService] once task 5.4 updates [MeterService] to accept it.
  Future<List<TipModel>> getPersonalizedRecommendations({
    required String uid,
    required String propertyId,
  }) async {
    try {
      final now = DateTime.now();

      // Build the start boundary: first day of the month 3 months ago.
      final threeMonthsAgo = DateTime(now.year, now.month - 3, 1);

      final electricReadings = await _meterService.getAllReadings(
        uid: uid,
        propertyId: propertyId,
        meterType: 'electric',
      );

      final waterReadings = await _meterService.getAllReadings(
        uid: uid,
        propertyId: propertyId,
        meterType: 'water',
      );

      // Filter to the last 3 months.
      final recentElectric = electricReadings
          .where((r) => r.createdAt.isAfter(threeMonthsAgo))
          .toList();
      final recentWater = waterReadings
          .where((r) => r.createdAt.isAfter(threeMonthsAgo))
          .toList();

      // Determine which months have data so we can check the 1-month minimum.
      final allRecentReadings = [...recentElectric, ...recentWater];
      if (allRecentReadings.isEmpty) return [];

      final earliestDate = allRecentReadings
          .map((r) => r.createdAt)
          .reduce((a, b) => a.isBefore(b) ? a : b);

      // Require at least 1 full month of data (≥ 30 days span).
      final spanDays = now.difference(earliestDate).inDays;
      if (spanDays < 30) return [];

      // Compute average monthly consumption over the 3-month window.
      final electricAvg = _averageMonthlyConsumption(recentElectric, now);
      final waterAvg = _averageMonthlyConsumption(recentWater, now);

      // Select the winning utility; default to electric on tie.
      final winningType = waterAvg > electricAvg ? 'water' : 'electric';

      final allTips = getAllTips();
      final matchingTips = allTips
          .where((t) => t.utilityType == winningType)
          .take(3)
          .toList();

      return matchingTips;
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to compute personalised recommendations',
        source: 'TipsService',
        error: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  // ─── Private helpers ─────────────────────────────────────────────────────

  /// Calculates the average monthly consumption from [readings] within the
  /// 3-month window ending at [now].
  ///
  /// Readings are grouped by calendar month; the per-month totals are summed
  /// and divided by the number of distinct months that have at least one
  /// reading.  Returns 0 if [readings] is empty.
  double _averageMonthlyConsumption(
    List<MeterReadingModel> readings,
    DateTime now,
  ) {
    if (readings.isEmpty) return 0;

    // Group consumption by (year, month).
    final monthlyTotals = <String, double>{};
    for (final reading in readings) {
      final key = '${reading.createdAt.year}_${reading.createdAt.month}';
      monthlyTotals[key] = (monthlyTotals[key] ?? 0) + reading.consumption;
    }

    if (monthlyTotals.isEmpty) return 0;

    final total = monthlyTotals.values.reduce((a, b) => a + b);
    return total / monthlyTotals.length;
  }
}
