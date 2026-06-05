// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../../Providers/auth_provider.dart';
import '../../Models/meter_reading_model.dart';
import '../../services/meter_service.dart';
import '../profile/profile_screen.dart';
import '../meter/manual_meter_input_screen.dart';
import '../meter/camera_meter_screen.dart';
import '../meter/history_screen.dart';
import '../settings/utility_rate_settings_screen.dart';
import '../../Providers/budget_provider.dart';
import '../../widgets/budget_status_card.dart';
import '../../widgets/alert_banner.dart';
import '../budget/budget_setup_screen.dart';
import '../../Providers/property_provider.dart';
import '../../widgets/daily_tip_card.dart';
import '../tips/tips_screen.dart';
import '../reminders/reminders_screen.dart';
import '../properties/properties_screen.dart';
import 'package:bantay_bill/l10n/app_localizations.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final MeterService _meterService = MeterService();

  MeterReadingModel? _electricReading;
  MeterReadingModel? _waterReading;

  double _electricMonthlyBill = 0.0;
  double _waterMonthlyBill = 0.0;

  bool _isLoadingReadings = true;
  int _selectedNavIndex = 0;

  // Track the last active property id to detect switches
  String? _lastActivePropertyId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDataForActiveProperty();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Detect property switches and reload data when active property changes
    final propertyProvider =
        Provider.of<PropertyProvider>(context, listen: true);
    final newPropertyId =
        propertyProvider.activeProperty?.id ?? 'default';

    if (_lastActivePropertyId != null &&
        _lastActivePropertyId != newPropertyId) {
      // Property switched — reload readings and budget
      _loadDataForActiveProperty();
    }
    _lastActivePropertyId = newPropertyId;
  }

  /// Reads the current propertyId from PropertyProvider and loads all data.
  void _loadDataForActiveProperty() {
    if (!mounted) return;
    final propertyProvider =
        Provider.of<PropertyProvider>(context, listen: false);
    final propertyId =
        propertyProvider.activeProperty?.id ?? 'default';

    _loadLatestReadings(propertyId: propertyId);

    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      context.read<BudgetProvider>().loadBudgetData(
            firebaseUser.uid,
            propertyId: propertyId,
          );
    }
  }

  Future<void> _loadLatestReadings({String? propertyId}) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      if (mounted) {
        setState(() => _isLoadingReadings = false);
      }
      return;
    }

    // If no propertyId was passed, resolve it from the provider
    final String resolvedPropertyId = propertyId ??
        (Provider.of<PropertyProvider>(context, listen: false)
                .activeProperty
                ?.id ??
            'default');

    if (mounted) {
      setState(() => _isLoadingReadings = true);
    }

    try {
      final electric = await _meterService.getLatestReading(
        uid: firebaseUser.uid,
        propertyId: resolvedPropertyId,
        meterType: 'electric',
      );

      final water = await _meterService.getLatestReading(
        uid: firebaseUser.uid,
        propertyId: resolvedPropertyId,
        meterType: 'water',
      );

      final electricMonthlyBill = await _meterService.getMonthlyEstimatedBill(
        uid: firebaseUser.uid,
        propertyId: resolvedPropertyId,
        meterType: 'electric',
        month: DateTime.now(),
      );

      final waterMonthlyBill = await _meterService.getMonthlyEstimatedBill(
        uid: firebaseUser.uid,
        propertyId: resolvedPropertyId,
        meterType: 'water',
        month: DateTime.now(),
      );

      if (!mounted) return;

      setState(() {
        _electricReading = electric;
        _waterReading = water;
        _electricMonthlyBill = electricMonthlyBill;
        _waterMonthlyBill = waterMonthlyBill;
        _isLoadingReadings = false;
      });

      // Refresh budget spending percentages now that meter data is updated
      context.read<BudgetProvider>().refreshSpending(
            firebaseUser.uid,
            propertyId: resolvedPropertyId,
          );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoadingReadings = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AppLocalizations.of(context)!.failedToLoadReadings} $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openManualInput(String meterType) async {
    final saved = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ManualMeterInputScreen(
          initialMeterType: meterType,
        ),
      ),
    );

    if (saved == true) {
      _loadLatestReadings();
    }
  }

  Future<void> _openCameraScanner(String meterType) async {
    final extractedNumber = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => CameraMeterScreen(
          meterType: meterType,
        ),
      ),
    );

    if (extractedNumber != null && mounted) {
      final saved = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ManualMeterInputScreen(
            initialMeterType: meterType,
            initialReading: extractedNumber,
          ),
        ),
      );

      if (saved == true) {
        _loadLatestReadings();
      }
    }
  }

  Future<void> _openProfileMenu(AuthProvider authProvider) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.person_outline,
                  title: AppLocalizations.of(context)!.profile,
                  value: 'profile',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.home_work_outlined,
                  title: AppLocalizations.of(context)!.myProperties,
                  value: 'properties',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.lightbulb_outline,
                  title: AppLocalizations.of(context)!.savingTips,
                  value: 'tips',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.alarm_outlined,
                  title: AppLocalizations.of(context)!.paymentReminders,
                  value: 'reminders',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.payments_outlined,
                  title: AppLocalizations.of(context)!.utilityRates,
                  value: 'rates',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.info_outline,
                  title: AppLocalizations.of(context)!.aboutApp,
                  value: 'about',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.logout,
                  title: AppLocalizations.of(context)!.logout,
                  value: 'logout',
                  isDestructive: true,
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || selected == null) return;

    if (selected == 'profile') {
      final ap = Provider.of<AuthProvider>(context, listen: false);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChangeNotifierProvider.value(
            value: ap,
            child: const ProfileScreen(),
          ),
        ),
      );
    } else if (selected == 'properties') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const PropertiesScreen(),
        ),
      );
    } else if (selected == 'tips') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const TipsScreen(),
        ),
      );
    } else if (selected == 'reminders') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const RemindersScreen(),
        ),
      );
    } else if (selected == 'rates') {
      final updated = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const UtilityRateSettingsScreen(),
        ),
      );

      if (updated == true) {
        _loadLatestReadings();
      }
    } else if (selected == 'about') {
      _showAboutDialog();
    } else if (selected == 'logout') {
      await authProvider.signOut();
    }
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required String value,
    bool isDestructive = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.pop(context, value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8FC),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isDestructive ? Colors.red : Colors.blue.shade700,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDestructive ? Colors.red : Colors.black87,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'BantayBill',
      applicationVersion: 'Sprint 4 Build',
      applicationIcon: Icon(
        Icons.receipt_long,
        color: Colors.blue.shade700,
        size: 36,
      ),
      children: const [
        Text(
          'BantayBill helps users monitor electric and water consumption using manual input and OCR-assisted meter scanning.',
        ),
      ],
    );
  }

  void _onNavTap(int index) {
    setState(() => _selectedNavIndex = index);

    if (index == 0) {
      _loadLatestReadings();
    } else if (index == 1) {
      _showScanOptions();
    } else if (index == 2) {
      _showHistoryOptions();
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const BudgetSetupScreen()),
      );
    } else if (index == 4) {
      _showSettingsOptions();
    }

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _selectedNavIndex = 0);
    });
  }

  void _showScanOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Wrap(
              runSpacing: 12,
              children: [
                _bottomSheetButton(
                  icon: Icons.flash_on_rounded,
                  title: AppLocalizations.of(context)!.scanElectricMeter,
                  onTap: () {
                    Navigator.pop(context);
                    _openCameraScanner('electric');
                  },
                ),
                _bottomSheetButton(
                  icon: Icons.water_drop_outlined,
                  title: AppLocalizations.of(context)!.scanWaterMeter,
                  onTap: () {
                    Navigator.pop(context);
                    _openCameraScanner('water');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showHistoryOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Wrap(
              runSpacing: 12,
              children: [
                _bottomSheetButton(
                  icon: Icons.bar_chart_outlined,
                  title: AppLocalizations.of(context)!.electricHistory,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const HistoryScreen(meterType: 'electric'),
                      ),
                    );
                  },
                ),
                _bottomSheetButton(
                  icon: Icons.bar_chart_outlined,
                  title: AppLocalizations.of(context)!.waterHistory,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const HistoryScreen(meterType: 'water'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSettingsOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Wrap(
              runSpacing: 12,
              children: [
                _bottomSheetButton(
                  icon: Icons.payments_outlined,
                  title: AppLocalizations.of(context)!.utilityRates,
                  onTap: () async {
                    Navigator.pop(context);

                    final updated = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const UtilityRateSettingsScreen(),
                      ),
                    );

                    if (updated == true) {
                      _loadLatestReadings();
                    }
                  },
                ),
                _bottomSheetButton(
                  icon: Icons.info_outline,
                  title: AppLocalizations.of(context)!.aboutApp,
                  onTap: () {
                    Navigator.pop(context);
                    _showAboutDialog();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bottomSheetButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      tileColor: const Color(0xFFF7F8FC),
      leading: Icon(icon, color: Colors.blue.shade700),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      onTap: onTap,
    );
  }

  /// Card shown when the user has no properties yet (Req 7.7).
  Widget _buildNeedsFirstPropertyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.home_work_outlined,
                  color: Colors.blue.shade700, size: 28),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Set Up Your First Property',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context)!.createFirstProperty,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PropertiesScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Property'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final user = authProvider.user;
        final displayName = (user?.displayName ?? 'User').trim();

        final firebaseUser = FirebaseAuth.instance.currentUser;
        final photoUrl = firebaseUser?.photoURL;

        // Listen to PropertyProvider — needsFirstProperty drives the prompt card
        final propertyProvider = context.watch<PropertyProvider>();
        final needsFirstProperty = propertyProvider.needsFirstProperty;

        return Scaffold(
          backgroundColor: const Color(0xFFF3F8FC),
          bottomNavigationBar: _buildBottomNav(),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: _loadLatestReadings,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Top header ────────────────────────────────────────
                    _buildTopHeader(
                      context,
                      authProvider,
                      displayName,
                      photoUrl,
                    ),
                    const SizedBox(height: 16),

                    // ── Needs-first-property prompt (Req 7.7) ─────────────
                    if (needsFirstProperty) ...[
                      _buildNeedsFirstPropertyCard(),
                      const SizedBox(height: 24),
                    ],

                    // ── This Month section ────────────────────────────────
                    _sectionTitle(AppLocalizations.of(context)!.thisMonth),
                    const SizedBox(height: 14),
                    _buildMonthlyTotalCard(context),
                    const SizedBox(height: 14),
                    if (_isLoadingReadings)
                      const Center(child: CircularProgressIndicator())
                    else
                      Row(
                        children: [
                          Expanded(
                            child: _buildOverviewCard(
                              context,
                              title: AppLocalizations.of(context)!.electricLabel,
                              reading: _electricReading,
                              icon: Icons.bolt_rounded,
                              unit: 'kWh',
                              accentColor: Colors.orange,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildOverviewCard(
                              context,
                              title: AppLocalizations.of(context)!.waterLabel,
                              reading: _waterReading,
                              icon: Icons.water_drop_outlined,
                              unit: 'm³',
                              accentColor: Colors.blue,
                            ),
                          ),
                        ],
                      ),

                    // ── Budget Status section ─────────────────────────────
                    const SizedBox(height: 26),
                    _sectionTitle(AppLocalizations.of(context)!.budgetStatus),
                    const SizedBox(height: 14),
                    Consumer<BudgetProvider>(
                      builder: (context, budgetProvider, _) {
                        if (budgetProvider.isLoading) {
                          // Skeleton loading state
                          return Column(
                            children: [
                              _skeletonBox(height: 48),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(child: _skeletonBox(height: 140)),
                                  const SizedBox(width: 12),
                                  Expanded(child: _skeletonBox(height: 140)),
                                ],
                              ),
                            ],
                          );
                        }

                        if (budgetProvider.errorMessage.isNotEmpty) {
                          // Non-blocking error indicator
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline,
                                    color: Colors.red.shade400, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    budgetProvider.errorMessage,
                                    style: TextStyle(
                                      color: Colors.red.shade700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        if (budgetProvider.currentBudget == null) {
                          // "Set Up Budget" prompt card
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.025),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                        Icons
                                            .account_balance_wallet_outlined,
                                        color: Colors.blue.shade700,
                                        size: 28),
                                    const SizedBox(width: 12),
                                    Text(
                                      AppLocalizations.of(context)!.noBudgetSet,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  AppLocalizations.of(context)!.setBudgetPrompt,
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 14,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const BudgetSetupScreen(),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.add_rounded,
                                        size: 18),
                                    label: Text(AppLocalizations.of(context)!.setUpBudget),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue.shade700,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        // Budget exists — show alert banners and status cards
                        final electricPercent =
                            budgetProvider.electricSpendingPercent;
                        final waterPercent =
                            budgetProvider.waterSpendingPercent;

                        // Determine the highest active threshold for each utility
                        int? electricThreshold;
                        if (electricPercent >= 100) {
                          electricThreshold = 100;
                        } else if (electricPercent >= 90) {
                          electricThreshold = 90;
                        } else if (electricPercent >= 75) {
                          electricThreshold = 75;
                        }

                        int? waterThreshold;
                        if (waterPercent >= 100) {
                          waterThreshold = 100;
                        } else if (waterPercent >= 90) {
                          waterThreshold = 90;
                        } else if (waterPercent >= 75) {
                          waterThreshold = 75;
                        }

                        return Column(
                          children: [
                            // Alert banners (conditional)
                            if (electricThreshold != null) ...[
                              AlertBanner(
                                meterType: 'electric',
                                thresholdPercent: electricThreshold,
                                spending: budgetProvider.electricSpending,
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (waterThreshold != null) ...[
                              AlertBanner(
                                meterType: 'water',
                                thresholdPercent: waterThreshold,
                                spending: budgetProvider.waterSpending,
                              ),
                              const SizedBox(height: 10),
                            ],
                            // Status cards side by side — wrapped in RepaintBoundary
                            // (Req 12.5)
                            RepaintBoundary(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: BudgetStatusCard(
                                      meterType: 'electric',
                                      budget: budgetProvider
                                          .currentBudget!.electricBudget,
                                      spending:
                                          budgetProvider.electricSpending,
                                      spendingPercent: electricPercent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: BudgetStatusCard(
                                      meterType: 'water',
                                      budget: budgetProvider
                                          .currentBudget!.waterBudget,
                                      spending: budgetProvider.waterSpending,
                                      spendingPercent: waterPercent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    // ── DailyTipCard (Req 2.1) — below Budget, above Add Reading
                    const SizedBox(height: 26),
                    _sectionTitle(AppLocalizations.of(context)!.todaysTip),
                    const SizedBox(height: 10),
                    const DailyTipCard(),

                    // ── Add Meter Reading section ─────────────────────────
                    const SizedBox(height: 26),
                    _sectionTitle(AppLocalizations.of(context)!.addMeterReading),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: AppLocalizations.of(context)!.electricLabel,
                            subtitle: AppLocalizations.of(context)!.manualInput,
                            icon: Icons.bolt_rounded,
                            accentColor: Colors.orange,
                            onTap: () => _openManualInput('electric'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: AppLocalizations.of(context)!.waterLabel,
                            subtitle: AppLocalizations.of(context)!.manualInput,
                            icon: Icons.water_drop_outlined,
                            accentColor: Colors.blue,
                            onTap: () => _openManualInput('water'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: AppLocalizations.of(context)!.scanElectric,
                            subtitle: AppLocalizations.of(context)!.cameraOcr,
                            icon: Icons.camera_alt_outlined,
                            accentColor: Colors.orange,
                            onTap: () => _openCameraScanner('electric'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: AppLocalizations.of(context)!.scanWater,
                            subtitle: AppLocalizations.of(context)!.cameraOcr,
                            icon: Icons.camera_alt_outlined,
                            accentColor: Colors.blue,
                            onTap: () => _openCameraScanner('water'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    _sectionTitle(AppLocalizations.of(context)!.consumptionHistory),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: AppLocalizations.of(context)!.electricHistory,
                            subtitle: AppLocalizations.of(context)!.viewUsage,
                            icon: Icons.bar_chart_outlined,
                            accentColor: Colors.orange,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const HistoryScreen(
                                    meterType: 'electric',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: AppLocalizations.of(context)!.waterHistory,
                            subtitle: AppLocalizations.of(context)!.viewUsage,
                            icon: Icons.bar_chart_outlined,
                            accentColor: Colors.blue,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const HistoryScreen(
                                    meterType: 'water',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopHeader(
    BuildContext context,
    AuthProvider authProvider,
    String displayName,
    String? photoUrl,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 18, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF174A7C),
            Color(0xFF2563EB),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Good morning,',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$displayName 👋',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Track your utility usage before the bill arrives.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                // ── Inline property selector ──────────────────────────
                Consumer<PropertyProvider>(
                  builder: (context, propertyProvider, _) {
                    final activeProperty = propertyProvider.activeProperty;
                    final properties = propertyProvider.properties;
                    final propertyCount = properties.length;
                    return GestureDetector(
                      onTap: () {
                        // Single property → go to PropertiesScreen to manage
                        if (propertyCount <= 1) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PropertiesScreen(),
                            ),
                          );
                          return;
                        }
                        // Multiple properties → show inline switcher
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(24)),
                          ),
                          builder: (sheetContext) {
                            return SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Center(
                                      child: Container(
                                        width: 40,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade300,
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Switch Property',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ...properties.map((property) {
                                      final isActive =
                                          property.id == activeProperty?.id;
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          onTap: () {
                                            Navigator.pop(sheetContext);
                                            propertyProvider
                                                .setActiveProperty(property);
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 16, vertical: 14),
                                            decoration: BoxDecoration(
                                              color: isActive
                                                  ? Colors.blue.shade50
                                                  : const Color(0xFFF7F8FC),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: isActive
                                                  ? Border.all(
                                                      color: Colors.blue.shade200,
                                                      width: 1.5)
                                                  : null,
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.home_rounded,
                                                  color: isActive
                                                      ? Colors.blue.shade700
                                                      : Colors.grey.shade500,
                                                  size: 22,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    property.name,
                                                    style: TextStyle(
                                                      fontWeight: isActive
                                                          ? FontWeight.bold
                                                          : FontWeight.w500,
                                                      color: isActive
                                                          ? Colors.blue.shade700
                                                          : Colors.black87,
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                ),
                                                if (property.isDefault)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 8,
                                                        vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Colors.blue.shade100,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                    child: Text(
                                                      'Default',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        color:
                                                            Colors.blue.shade700,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                if (isActive) ...[
                                                  const SizedBox(width: 8),
                                                  Icon(Icons.check_rounded,
                                                      color:
                                                          Colors.blue.shade700,
                                                      size: 18),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                    const SizedBox(height: 4),
                                    TextButton.icon(
                                      onPressed: () {
                                        Navigator.pop(sheetContext);
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const PropertiesScreen(),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.settings_outlined,
                                          size: 16),
                                      label: const Text('Manage Properties'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.home_outlined,
                              color: Colors.white70,
                              size: 14,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                activeProperty?.name ?? 'Home',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (propertyCount > 1) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Colors.white70,
                                size: 16,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _openProfileMenu(authProvider),
            child: CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white.withOpacity(0.22),
              backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                  ? NetworkImage(photoUrl)
                  : null,
              child: (photoUrl == null || photoUrl.isEmpty)
                  ? Text(
                      displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyTotalCard(BuildContext context) {
    final total = _electricMonthlyBill + _waterMonthlyBill;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF1E88E5),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total Monthly Estimate',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Text(
            '₱${total.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Electric chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '₱${_electricMonthlyBill.toStringAsFixed(2)}',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Water chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.blue.shade300.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.water_drop, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '₱${_waterMonthlyBill.toStringAsFixed(2)}',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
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

  Widget _buildOverviewCard(
    BuildContext context, {
    required String title,
    required MeterReadingModel? reading,
    required IconData icon,
    required String unit,
    required MaterialColor accentColor,
  }) {
    final hasReading = reading != null;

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
          Icon(icon, color: accentColor.shade600, size: 30),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasReading
                ? '₱${reading.estimatedBill.toStringAsFixed(2)}'
                : '₱0.00',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasReading
                ? '${reading.consumption.toStringAsFixed(2)} $unit used'
                : 'No reading yet',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          if (hasReading) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentColor.shade50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${reading.consumption.toStringAsFixed(2)} $unit × ₱${reading.rate.toStringAsFixed(2)} = ₱${reading.estimatedBill.toStringAsFixed(2)}',
                style: TextStyle(
                  color: accentColor.shade800,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required MaterialColor accentColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        height: 130,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: accentColor.shade100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: accentColor.shade600, size: 28),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: Colors.blue.shade600,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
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

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _selectedNavIndex,
      onTap: _onNavTap,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.blue.shade700,
      unselectedItemColor: Colors.grey.shade600,
      showUnselectedLabels: true,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.camera_alt_outlined),
          label: 'Scan',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.bar_chart_outlined),
          label: 'History',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.notifications_none_rounded),
          label: 'Alerts',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings_outlined),
          label: 'Settings',
        ),
      ],
    );
  }
}
