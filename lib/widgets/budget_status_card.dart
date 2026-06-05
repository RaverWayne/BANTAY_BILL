// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class BudgetStatusCard extends StatelessWidget {
  final String meterType; // 'electric' | 'water'
  final double budget;
  final double spending;
  final double spendingPercent;

  const BudgetStatusCard({
    super.key,
    required this.meterType,
    required this.budget,
    required this.spending,
    required this.spendingPercent,
  });

  Color get _progressColor {
    if (spendingPercent < 75) return Colors.green;
    if (spendingPercent < 90) return Colors.amber;
    if (spendingPercent < 100) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final isElectric = meterType == 'electric';
    final icon = isElectric ? Icons.bolt_rounded : Icons.water_drop_outlined;
    final label = isElectric ? 'Electric' : 'Water';
    final accentColor = isElectric ? Colors.orange : Colors.blue;

    final remaining = budget - spending;
    final progressValue = (spendingPercent / 100).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Utility icon and label
          Row(
            children: [
              Icon(icon, color: accentColor, size: 22),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: accentColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Budget amount
          Text(
            '₱${budget.toStringAsFixed(2)} budget',
            style: const TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),

          // Progress bar + percentage
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progressValue,
                    minHeight: 8,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(_progressColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${spendingPercent.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: _progressColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Spent and remaining amounts
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '₱${spending.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      'spent',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 28,
                color: Colors.grey.shade200,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '₱${remaining.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: remaining < 0 ? Colors.red : Colors.black87,
                      ),
                    ),
                    Text(
                      'left',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
