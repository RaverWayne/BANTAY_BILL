// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:bantay_bill/l10n/app_localizations.dart';
import '../../Models/budget_history_log_model.dart';
import '../../Providers/property_provider.dart';
import '../../services/budget_service.dart';

class BudgetHistoryScreen extends StatefulWidget {
  const BudgetHistoryScreen({super.key});

  @override
  State<BudgetHistoryScreen> createState() => _BudgetHistoryScreenState();
}

class _BudgetHistoryScreenState extends State<BudgetHistoryScreen> {
  final BudgetService _budgetService = BudgetService();

  List<BudgetHistoryLogModel> _entries = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Not authenticated.';
      });
      return;
    }

    try {
      final propertyId =
          Provider.of<PropertyProvider>(context, listen: false)
                  .activeProperty
                  ?.id ??
              'default';
      final entries = await _budgetService.getAlertHistory(
        uid: uid,
        propertyId: propertyId,
      );
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load history. Please try again.';
      });
    }
  }

  Color _borderColor(int threshold) {
    if (threshold >= 100) return Colors.red;
    if (threshold >= 90) return Colors.orange;
    return Colors.amber;
  }

  Color _bgColor(int threshold) {
    if (threshold >= 100) return Colors.red.shade50;
    if (threshold >= 90) return Colors.orange.shade50;
    return Colors.amber.shade50;
  }

  IconData _utilityIcon(String meterType) {
    return meterType == 'electric'
        ? Icons.bolt_rounded
        : Icons.water_drop_outlined;
  }

  String _utilityLabel(String meterType) {
    return meterType == 'electric' ? 'Electric' : 'Water';
  }

  /// Groups entries by month string (YYYY-MM) and returns an ordered list of
  /// (monthLabel, entries) pairs, preserving descending order.
  List<MapEntry<String, List<BudgetHistoryLogModel>>> _groupByMonth() {
    final Map<String, List<BudgetHistoryLogModel>> grouped = {};
    for (final entry in _entries) {
      grouped.putIfAbsent(entry.month, () => []);
      grouped[entry.month]!.add(entry);
    }
    // Sort month keys descending
    final sortedKeys = grouped.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    return sortedKeys.map((k) => MapEntry(k, grouped[k]!)).toList();
  }

  String _formatMonthLabel(String month) {
    try {
      final dt = DateFormat('yyyy-MM').parse(month);
      return DateFormat('MMMM yyyy').format(dt);
    } catch (_) {
      return month;
    }
  }

  Widget _skeletonBox({required double height}) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _skeletonBox(height: 28),
          const SizedBox(height: 12),
          _skeletonBox(height: 90),
          const SizedBox(height: 10),
          _skeletonBox(height: 90),
          const SizedBox(height: 20),
          _skeletonBox(height: 28),
          const SizedBox(height: 12),
          _skeletonBox(height: 90),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded,
              size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context)!.noThresholdEvents,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded,
                size: 56, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.failedToLoadHistory,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadHistory,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(AppLocalizations.of(context)!.retry),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntryCard(BudgetHistoryLogModel entry) {
    final borderColor = _borderColor(entry.thresholdPercent);
    final bgColor = _bgColor(entry.thresholdPercent);
    final icon = _utilityIcon(entry.meterType);
    final label = _utilityLabel(entry.meterType);
    final dateStr =
        DateFormat('MMM d, yyyy · h:mm a').format(entry.triggeredAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(color: borderColor, width: 4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: borderColor, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$label — ${entry.thresholdPercent}% reached',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₱${entry.spendingAtTrigger.toStringAsFixed(2)} spent'
                    ' of ₱${entry.budgetAmount.toStringAsFixed(2)} budget',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateStr,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    final groups = _groupByMonth();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: groups.fold<int>(0, (sum, g) => sum + 1 + g.value.length),
      itemBuilder: (context, index) {
        // Flatten groups into a single list with headers
        int cursor = 0;
        for (final group in groups) {
          if (index == cursor) {
            // Month header
            return Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(
                _formatMonthLabel(group.key),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            );
          }
          cursor++;
          for (final entry in group.value) {
            if (index == cursor) {
              return _buildEntryCard(entry);
            }
            cursor++;
          }
        }
        return const SizedBox.shrink();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.budgetAlertsHistory),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading
            ? _buildSkeleton()
            : _errorMessage.isNotEmpty
                ? _buildErrorState()
                : _entries.isEmpty
                    ? _buildEmptyState()
                    : _buildList(),
      ),
    );
  }
}
