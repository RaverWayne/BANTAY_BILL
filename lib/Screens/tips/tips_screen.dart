import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../../Models/tip_model.dart';
import '../../Providers/property_provider.dart';
import '../../services/tips_service.dart';
import 'package:bantay_bill/l10n/app_localizations.dart';

/// Full Tips screen showing personalized recommendations and the complete
/// categorized tip library.
///
/// Requirements: 1.2, 1.3, 1.4, 1.6, 3.1, 3.2, 3.3, 3.4, 3.5
class TipsScreen extends StatefulWidget {
  const TipsScreen({super.key});

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  final TipsService _tipsService = TipsService();

  List<TipModel> _allTips = [];
  // Cached result of groupTipsByCategory to avoid recomputing on every rebuild.
  // Updated once in initState alongside _allTips (Req 12.2).
  Map<String, List<TipModel>> _groupedTips = {};
  List<TipModel> _recommendations = [];
  bool _loadingRecommendations = true;
  bool _recommendationFetchDone = false;
  String? _recommendationError;
  bool _showErrorBanner = false;

  @override
  void initState() {
    super.initState();
    _allTips = _tipsService.getAllTips();
    _groupedTips = _tipsService.groupTipsByCategory(_allTips);
    // Delay fetch until after the first frame so context is available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchRecommendations();
    });
  }

  Future<void> _fetchRecommendations() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final propertyId =
        Provider.of<PropertyProvider>(context, listen: false).activeProperty?.id;

    if (uid == null || propertyId == null) {
      if (mounted) {
        setState(() {
          _loadingRecommendations = false;
          _recommendationFetchDone = true;
        });
      }
      return;
    }

    try {
      final results = await _tipsService.getPersonalizedRecommendations(
        uid: uid,
        propertyId: propertyId,
      );
      if (mounted) {
        setState(() {
          _recommendations = results;
          _loadingRecommendations = false;
          _recommendationFetchDone = true;
        });
      }
    } catch (_) {
      // getPersonalizedRecommendations already catches and logs internally;
      // this outer catch handles any unexpected exception.
      if (mounted) {
        setState(() {
          _loadingRecommendations = false;
          _recommendationFetchDone = true;
          _recommendationError =
              'Could not load personalized recommendations. Showing general tips.';
          _showErrorBanner = true;
        });
      }
    }
  }

  // ── Tip detail dialog ────────────────────────────────────────────────────

  void _showTipDetail(BuildContext context, TipModel tip) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tip.title),
        content: SingleChildScrollView(
          child: Text(tip.fullDescription),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            // No ARB key for 'Close' in dialogs — keep hardcoded
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // ── Category chip ────────────────────────────────────────────────────────

  Widget _categoryChip(String category) {
    Color chipColor;
    switch (category.toLowerCase()) {
      case 'electric':
        chipColor = Colors.amber.shade100;
        break;
      case 'water':
        chipColor = Colors.blue.shade100;
        break;
      default:
        chipColor = Colors.grey.shade200;
    }
    return Chip(
      label: Text(
        category,
        style: const TextStyle(fontSize: 11),
      ),
      backgroundColor: chipColor,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }

  // ── Regular tip card ─────────────────────────────────────────────────────

  Widget _buildTipCard(TipModel tip) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showTipDetail(context, tip),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tip.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tip.shortDescription,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              _categoryChip(tip.category),
            ],
          ),
        ),
      ),
    );
  }

  // ── Recommendation card (highlighted) ───────────────────────────────────

  Widget _buildRecommendationCard(TipModel tip) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: Colors.green.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.green.shade300),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showTipDetail(context, tip),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tip.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tip.shortDescription,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              _categoryChip(tip.category),
            ],
          ),
        ),
      ),
    );
  }

  // ── Section header ───────────────────────────────────────────────────────

  Widget _sectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Use the cached grouped-tips map computed once in initState (Req 12.2).
    final grouped = _groupedTips;
    // Preserve consistent category display order
    const categoryOrder = ['Electric', 'Water', 'General'];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.savingTips),
      ),
      body: Column(
        children: [
          // Non-blocking error banner for recommendation fetch failure (Req 3.5)
          if (_showErrorBanner && _recommendationError != null)
            MaterialBanner(
              content: Text(_recommendationError!),
              actions: [
                TextButton(
                  onPressed: () => setState(() => _showErrorBanner = false),
                  // No ARB key for 'DISMISS' in banners — keep hardcoded
                  child: const Text('DISMISS'),
                ),
              ],
              backgroundColor: Colors.orange.shade50,
              leading: const Icon(Icons.warning_amber, color: Colors.orange),
            ),

          Expanded(
            child: _allTips.isEmpty
                // Req 1.6 — empty state when no tips available
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l10n.checkBackSoonTips),
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Personalized Recommendations section ──────────
                        _sectionHeader(l10n.basedOnYourUsage),

                        if (_loadingRecommendations)
                          // Loading state while fetching recommendations (Req 3.4)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_recommendations.isNotEmpty)
                          // Show up to 3 highlighted recommendation cards (Req 3.2)
                          ...(_recommendations
                              .take(3)
                              .map(_buildRecommendationCard))
                        else if (_recommendationFetchDone)
                          // Req 3.3 — message when < 1 month of data
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            child: Text(l10n.addMoreReadings),
                          ),

                        const Divider(height: 24),

                        // ── All Tips section ──────────────────────────────
                        _sectionHeader(l10n.allTips),

                        // Category groups (Req 1.2)
                        for (final category in categoryOrder)
                          if (grouped.containsKey(category)) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                              child: Text(
                                category == 'Electric'
                                    ? l10n.electric
                                    : category == 'Water'
                                        ? l10n.water
                                        : l10n.general,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            ...grouped[category]!.map(_buildTipCard),
                          ],

                        // Any categories not in the fixed order (future-proofing)
                        for (final entry in grouped.entries)
                          if (!categoryOrder.contains(entry.key)) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                              child: Text(
                                entry.key,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            ...entry.value.map(_buildTipCard),
                          ],

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
