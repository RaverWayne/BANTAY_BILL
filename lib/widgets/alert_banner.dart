// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class AlertBanner extends StatelessWidget {
  final String meterType; // 'electric' | 'water'
  final int thresholdPercent; // 75 | 90 | 100
  final double spending;

  const AlertBanner({
    super.key,
    required this.meterType,
    required this.thresholdPercent,
    required this.spending,
  });

  Color get _backgroundColor {
    switch (thresholdPercent) {
      case 75:
        return Colors.amber.shade50;
      case 90:
        return Colors.orange.shade50;
      case 100:
      default:
        return Colors.red.shade50;
    }
  }

  Color get _iconColor {
    switch (thresholdPercent) {
      case 75:
        return Colors.amber.shade700;
      case 90:
        return Colors.orange.shade700;
      case 100:
      default:
        return Colors.red.shade700;
    }
  }

  IconData get _icon {
    switch (thresholdPercent) {
      case 75:
        return Icons.warning_amber_rounded;
      case 90:
        return Icons.warning_rounded;
      case 100:
      default:
        return Icons.error_rounded;
    }
  }

  String get _utilityLabel {
    return meterType == 'electric' ? 'Electric' : 'Water';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(_icon, color: _iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$_utilityLabel budget $thresholdPercent% reached — ₱${spending.toStringAsFixed(2)} spent',
              style: TextStyle(
                color: _iconColor,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
