import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../models/meter_reading_model.dart';
import '../../services/meter_service.dart';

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
      final data = await _meterService.getAllReadings(
        uid: user.uid,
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

  List<MeterReadingModel> get _latestFirstReadings {
    final sorted = [..._readings];
    sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  List<MeterReadingModel> get _chartReadings {
    final sorted = [..._readings];
    sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final isElectric = widget.meterType == 'electric';
    final title = isElectric ? 'Electric History' : 'Water History';
    final unit = isElectric ? 'kWh' : 'm³';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        title: Text(title),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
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
                        _buildLineChartCard(context, isElectric, unit),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Reading Records',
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
              const Text(
                'No readings yet',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Scan or manually add your first meter reading to start building your usage history.',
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
          const Text(
            'Latest Estimated Bill',
            style: TextStyle(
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
                  'Total usage',
                  '${totalConsumption.toStringAsFixed(2)} $unit',
                ),
                const SizedBox(height: 8),
                _buildSummaryRow(
                  'Average per reading',
                  '${averageConsumption.toStringAsFixed(2)} $unit',
                ),
                const SizedBox(height: 8),
                _buildSummaryRow(
                  'Total estimated cost',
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
    final chartReadings = _chartReadings;

    if (chartReadings.length < 2) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Icon(
              Icons.show_chart_rounded,
              color: Colors.grey.shade500,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Add at least 2 readings to show a usage trend graph.',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final spots = <FlSpot>[];

    for (int i = 0; i < chartReadings.length; i++) {
      spots.add(
        FlSpot(
          i.toDouble(),
          chartReadings[i].consumption,
        ),
      );
    }

    final maxY = chartReadings
        .map((reading) => reading.consumption)
        .reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Usage Trend',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Consumption per reading in $unit',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 230,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY <= 0 ? 10 : maxY * 1.25,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY <= 0 ? 2 : (maxY / 4),
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    );
                  },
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
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toStringAsFixed(0),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();

                        if (index < 0 || index >= chartReadings.length) {
                          return const SizedBox.shrink();
                        }

                        final date = chartReadings[index].createdAt;

                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${date.month}/${date.day}',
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
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    barWidth: 3,
                    color: isElectric
                        ? Colors.orange.shade600
                        : Colors.blue.shade600,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: isElectric
                              ? Colors.orange.shade600
                              : Colors.blue.shade600,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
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

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor:
                isElectric ? Colors.orange.shade50 : Colors.blue.shade50,
            child: Icon(
              isElectric ? Icons.flash_on_rounded : Icons.water_drop_rounded,
              color: isElectric ? Colors.orange.shade700 : Colors.blue.shade700,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${reading.consumption.toStringAsFixed(2)} $unit used',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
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