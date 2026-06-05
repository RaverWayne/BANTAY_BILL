// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../services/tips_service.dart';
import '../Screens/tips/tips_screen.dart';

/// A card widget that shows today's saving tip on the Dashboard.
///
/// Uses [TipsService] to select the deterministic tip for the current date
/// and [TipsService.truncateDescription] to clip the preview to 80 chars.
/// Tapping the card navigates to [TipsScreen].
///
/// Requirements: 2.1, 2.3, 2.4, 2.6
class DailyTipCard extends StatelessWidget {
  const DailyTipCard({super.key});

  @override
  Widget build(BuildContext context) {
    // TipsService is instantiated and getAllTips() / getTipOfDay() /
    // truncateDescription() are called here inside build().  These are
    // pure synchronous operations on static in-memory data (TipsData.allTips)
    // and involve no Firestore reads or heavy computation.  Because
    // DailyTipCard is a StatelessWidget the Flutter framework only rebuilds
    // it when its parent rebuilds (which is infrequent on the dashboard), so
    // the cost is negligible.  No caching change is required. (Req 12.2)
    final tipsService = TipsService();
    final allTips = tipsService.getAllTips();

    // Fallback when there are no tips available.
    if (allTips.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text('Check back soon for saving tips.'),
      );
    }

    final today = DateTime.now();
    final tip = tipsService.getTipOfDay(today, allTips);
    final preview = tipsService.truncateDescription(tip.shortDescription, 80);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TipsScreen(),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.035),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
              color: Colors.white,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Lightbulb icon
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.lightbulb_outline,
                    color: Colors.amber,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                // Text content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Today's Tip",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tip.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preview,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right,
                  color: Colors.grey,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
