// ignore_for_file: deprecated_member_use

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:bantay_bill/l10n/app_localizations.dart';
import '../../Models/meter_reading_model.dart';
import '../../Providers/property_provider.dart';
import '../../services/meter_service.dart';

enum HistoryViewMode { daily, weekly, monthly }

class HistoryScreen extends StatefulWidget {
  final String meterType;

  const HistoryScreen({
    super.key,
    required this.meterType,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final MeterService _meterService = MeterService();

  List<MeterReadingModel> _readings = [];
  bool _isLoading = true;
  HistoryViewMode _viewMode = HistoryViewMode.daily;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      return;
    }

    try {
      final propertyId = Provider.of<PropertyProvider>(context, listen: false).activeProperty?.id ?? '';
      final data = await _meterService.getAllReadings(
        uid: user.uid,
        propertyId: propertyId,
        meterType: widget.meterType,
      );

      if (!mounted) return;

      setState(() {
        _readings = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load history: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Returns readings filtered by the current view mode.
  List<MeterReadingModel> get _filteredReadings {
    final now = DateTime.now();
    final sorted = [..._readings]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    switch (_viewMode) {
      case HistoryViewMode.daily:
        // Last 7 days
        final cutoff = now.subtract(const Duration(days: 7));
        return sorted.where((r) => r.createdAt.isAfter(cutoff)).toList();
      case HistoryViewMode.weekly:
        // Last 4 weeks (28 days)
        final cutoff = now.subtract(const Duration(days: 28));
        return sorted.where((r) => r.createdAt.isAfter(cutoff)).toList();
      case HistoryViewMode.monthly:
        // Last 6 months
        final cutoff = DateTime(now.year, now.month - 5, 1);
        return sorted.where((r) => r.createdAt.isAfter(cutoff)).toList();
    }
  }

  List<MeterReadingModel> get _latestFirstReadings {
    final sorted = [..._readings];
    sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  /// Average consumption across all readings.
  double get _averageConsumption {
    if (_readings.isEmpty) return 0;
    final total = _readings.fold<double>(0, (s, r) => s + r.consumption);
    return total / _readings.length;
  }

  /// A reading is a spike if it's more than 1.5× the average.
  bool _isSpike(MeterReadingModel reading) {
    final avg = _averageConsumption;
    return avg > 0 && reading.consumption > avg * 1.5;
  }

  @override
  Widget build(BuildContext context) {
    final isElectric = widget.meterType == 'electric';
    final title = isElectric ? 'Electric History' : 'Water History';
    final unit = isElectric ? 'kWh' : 'm³';
    // listen: true so the AppBar subtitle updates if the active property changes (Req 9.6)
    final activePropertyName =
        Provider.of<PropertyProvider>(context).activeProperty?.name;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              overflow: TextOverflow.ellipsis,
            ),
            if (activePropertyName != null && activePropertyName.isNotEmpty)
              Text(
                activePropertyName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Colors.black54,
                ),
              ),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
        toolbarHeight: activePropertyName != null && activePropertyName.isNotEmpty ? 64 : kToolbarHeight,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _readings.isEmpty
                ? _buildEmptyState(context, isElectric)
                : RefreshIndicator(
                    onRefresh: _loadHistory,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        _buildSummaryCard(context, isElectric, unit),
                        const SizedBox(height: 18),
                        _buildViewToggle(context, isElectric),
                        const SizedBox(height: 14),
                        _buildLineChartCard(context, isElectric, unit),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.readingRecords,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            Text(
                              '${_readings.length} total',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ..._latestFirstReadings.map(
                          (reading) => _buildReadingItem(
                            context,
                            reading,
                            isElectric,
                            unit,
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }

  /// Daily / Weekly / Monthly segmented toggle.
  Widget _buildViewToggle(BuildContext context, bool isElectric) {
    final accent = isElectric ? Colors.orange.shade700 : Colors.blue.shade700;
    final l10n = AppLocalizations.of(context)!;
    final modes = [
      (HistoryViewMode.daily, l10n.daily),
      (HistoryViewMode.weekly, l10n.weekly),
      (HistoryViewMode.monthly, l10n.monthly),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: modes.map((entry) {
          final (mode, label) = entry;
          final selected = _viewMode == mode;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _viewMode = mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: selected ? Colors.white : Colors.grey.shade600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isElectric) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(26),
          decoration: _cardDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor:
                    isElectric ? Colors.orange.shade50 : Colors.blue.shade50,
                child: Icon(
                  isElectric
                      ? Icons.flash_on_rounded
                      : Icons.water_drop_rounded,
                  size: 34,
                  color: isElectric
                      ? Colors.orange.shade700
                      : Colors.blue.shade700,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context)!.noReadingsYet,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)!.noReadingsMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    bool isElectric,
    String unit,
  ) {
    final latest = _latestFirstReadings.first;

    final totalConsumption = _readings.fold<double>(
      0,
      (sum, reading) => sum + reading.consumption,
    );

    final totalBill = _readings.fold<double>(
      0,
      (sum, reading) => sum + reading.estimatedBill,
    );

    final averageConsumption =
        _readings.isEmpty ? 0.0 : totalConsumption / _readings.length;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          colors: isElectric
              ? [Colors.orange.shade700, Colors.orange.shade400]
              : [Colors.blue.shade700, Colors.blue.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: (isElectric ? Colors.orange : Colors.blue).withOpacity(0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isElectric ? Icons.flash_on_rounded : Icons.water_drop_rounded,
            color: Colors.white,
            size: 36,
          ),
          const SizedBox(height: 14),
          Text(
            AppLocalizations.of(context)!.latestEstimatedBill,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '₱${latest.estimatedBill.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 32,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                _buildSummaryRow(
                  AppLocalizations.of(context)!.totalUsage,
                  '${totalConsumption.toStringAsFixed(2)} $unit',
                ),
                const SizedBox(height: 8),
                _buildSummaryRow(
                  AppLocalizations.of(context)!.averagePerReading,
                  '${averageConsumption.toStringAsFixed(2)} $unit',
                ),
                const SizedBox(height: 8),
                _buildSummaryRow(
                  AppLocalizations.of(context)!.totalEstimatedCost,
                  '₱${totalBill.toStringAsFixed(2)}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLineChartCard(
    BuildContext context,
    bool isElectric,
    String unit,
  ) {
    final chartReadings = _filteredReadings;
    final accentColor =
        isElectric ? Colors.orange.shade600 : Colors.blue.shade600;
    final spikeColor = Colors.red.shade600;

    final viewLabel = switch (_viewMode) {
      HistoryViewMode.daily => 'last 7 days',
      HistoryViewMode.weekly => 'last 4 weeks',
      HistoryViewMode.monthly => 'last 6 months',
    };

    if (chartReadings.length < 2) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Icon(Icons.show_chart_rounded, color: Colors.grey.shade500),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                chartReadings.isEmpty
                    ? 'No readings in $viewLabel. Try switching to a wider view.'
                    : 'Add at least 2 readings to show a usage trend graph.',
                style: TextStyle(color: Colors.grey.shade700, height: 1.4),
              ),
            ),
          ],
        ),
      );
    }

    final spots = <FlSpot>[];
    for (int i = 0; i < chartReadings.length; i++) {
      spots.add(FlSpot(i.toDouble(), chartReadings[i].consumption));
    }

    final maxY = chartReadings
        .map((r) => r.consumption)
        .reduce((a, b) => a > b ? a : b);

    // Build per-dot painters — spikes get red, normal get accent color
    FlDotData dotData = FlDotData(
      show: true,
      getDotPainter: (spot, percent, barData, index) {
        final reading = chartReadings[index];
        final isSpike = _isSpike(reading);
        return FlDotCirclePainter(
          radius: isSpike ? 6 : 4,
          color: isSpike ? spikeColor : accentColor,
          strokeWidth: 2,
          strokeColor: Colors.white,
        );
      },
    );

    // Spike legend — only show if there are any spikes
    final hasSpikes = chartReadings.any(_isSpike);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context)!.usageTrend,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              if (hasSpikes)
                Row(
                  children: [
                    CircleAvatar(
                      radius: 5,
                      backgroundColor: spikeColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      AppLocalizations.of(context)!.spike,
                      style: TextStyle(
                        fontSize: 12,
                        color: spikeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Consumption per reading in $unit · $viewLabel',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 20),
          // RepaintBoundary isolates chart repaints from the rest of the
          // widget tree (Req 12.5).
          RepaintBoundary(
            child: SizedBox(
              height: 230,
              child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY <= 0 ? 10 : maxY * 1.25,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY <= 0 ? 2 : (maxY / 4),
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.shade200,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      getTitlesWidget: (value, meta) => Text(
                        value.toStringAsFixed(0),
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: chartReadings.length > 10
                          ? (chartReadings.length / 5).ceilToDouble()
                          : 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= chartReadings.length) {
                          return const SizedBox.shrink();
                        }
                        final date = chartReadings[index].createdAt;
                        final label = _viewMode == HistoryViewMode.monthly
                            ? '${date.month}/${date.year.toString().substring(2)}'
                            : '${date.month}/${date.day}';
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final index = spot.x.toInt();
                        if (index < 0 || index >= chartReadings.length) {
                          return null;
                        }
                        final reading = chartReadings[index];
                        final isSpike = _isSpike(reading);
                        return LineTooltipItem(
                          '${reading.consumption.toStringAsFixed(2)} $unit'
                          '${isSpike ? '\n⚠ Spike' : ''}',
                          TextStyle(
                            color: isSpike ? spikeColor : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    barWidth: 3,
                    color: accentColor,
                    dotData: dotData,
                    belowBarData: BarAreaData(
                      show: true,
                      color: (isElectric ? Colors.orange : Colors.blue)
                          .withOpacity(0.12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }

  Widget _buildReadingItem(
    BuildContext context,
    MeterReadingModel reading,
    bool isElectric,
    String unit,
  ) {
    final date = reading.createdAt;
    final spike = _isSpike(reading);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: spike ? Colors.red.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: spike
            ? Border.all(color: Colors.red.shade200, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: spike
                ? Colors.red.shade100
                : isElectric
                    ? Colors.orange.shade50
                    : Colors.blue.shade50,
            child: Icon(
              spike
                  ? Icons.warning_amber_rounded
                  : isElectric
                      ? Icons.flash_on_rounded
                      : Icons.water_drop_rounded,
              color: spike
                  ? Colors.red.shade700
                  : isElectric
                      ? Colors.orange.shade700
                      : Colors.blue.shade700,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${reading.consumption.toStringAsFixed(2)} $unit used',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: spike ? Colors.red.shade700 : Colors.black87,
                      ),
                    ),
                    if (spike) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.shade600,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.spike,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Current reading: ${reading.reading.toStringAsFixed(2)}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 3),
                Text(
                  'Estimated bill: ₱${reading.estimatedBill.toStringAsFixed(2)}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 3),
                Text(
                  'Rate: ₱${reading.rate.toStringAsFixed(2)} / $unit',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${date.month}/${date.day}/${date.year}',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatTime(date),
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime date) {
    final hour = date.hour > 12
        ? date.hour - 12
        : date.hour == 0
            ? 12
            : date.hour;

    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}