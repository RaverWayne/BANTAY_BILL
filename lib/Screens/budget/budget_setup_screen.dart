// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:bantay_bill/l10n/app_localizations.dart';
import '../../Models/budget_model.dart';
import '../../Providers/property_provider.dart';
import '../../Providers/budget_provider.dart';
import '../../services/budget_service.dart';
import '../../services/notification_service.dart';
import 'budget_history_screen.dart';

class BudgetSetupScreen extends StatefulWidget {
  const BudgetSetupScreen({super.key});

  @override
  State<BudgetSetupScreen> createState() => _BudgetSetupScreenState();
}

class _BudgetSetupScreenState extends State<BudgetSetupScreen> {
  final BudgetService _budgetService = BudgetService();
  final NotificationService _notificationService = NotificationService();

  final TextEditingController _electricController = TextEditingController();
  final TextEditingController _waterController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late String _currentMonth;
  late List<String> _months;
  late String _selectedMonth;

  bool _hasNotificationPermission = true;
  bool _isSaving = false;
  bool _dataLoaded = false;

  @override
  void initState() {
    super.initState();
    _initMonths();
    _initData();
  }

  @override
  void dispose() {
    _electricController.dispose();
    _waterController.dispose();
    super.dispose();
  }

  void _initMonths() {
    final now = DateTime.now();
    _currentMonth = DateFormat('yyyy-MM').format(now);
    _months = List.generate(6, (i) {
      final dt = DateTime(now.year, now.month + i);
      return DateFormat('yyyy-MM').format(dt);
    });
    _selectedMonth = _currentMonth;
  }

  Future<void> _initData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final budgetProvider =
        Provider.of<BudgetProvider>(context, listen: false);
    final propertyId =
        Provider.of<PropertyProvider>(context, listen: false)
                .activeProperty
                ?.id ??
            'default';

    // Load budget data if not already loaded
    if (!_dataLoaded) {
      _dataLoaded = true;
      await budgetProvider.loadBudgetData(uid, propertyId: propertyId);
    }

    // Pre-populate fields for the current month from provider state
    if (mounted) {
      final budget = budgetProvider.currentBudget;
      if (budget != null && budget.month == _currentMonth) {
        _electricController.text = budget.electricBudget > 0
            ? budget.electricBudget.toStringAsFixed(2)
            : '';
        _waterController.text = budget.waterBudget > 0
            ? budget.waterBudget.toStringAsFixed(2)
            : '';
      }
    }

    // Request notification permissions
    await _notificationService.requestPermissions();

    // Check permission status
    final hasPermission = await _notificationService.hasPermission();
    if (mounted) {
      setState(() => _hasNotificationPermission = hasPermission);
    }
  }

  Future<void> _onMonthSelected(String month) async {
    setState(() => _selectedMonth = month);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final propertyId =
        Provider.of<PropertyProvider>(context, listen: false)
                .activeProperty
                ?.id ??
            'default';

    // Pre-populate fields from Firestore for the selected month
    final BudgetModel? budget = await _budgetService.getBudget(
      uid: uid,
      propertyId: propertyId,
      month: month,
    );

    if (!mounted) return;

    if (budget != null) {
      setState(() {
        _electricController.text = budget.electricBudget > 0
            ? budget.electricBudget.toStringAsFixed(2)
            : '';
        _waterController.text = budget.waterBudget > 0
            ? budget.waterBudget.toStringAsFixed(2)
            : '';
      });
    } else {
      setState(() {
        _electricController.text = '';
        _waterController.text = '';
      });
    }
  }

  /// Validates a budget input string.
  /// Returns an error message if invalid, null if valid.
  String? _validateBudget(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional field
    final parsed = double.tryParse(value.trim());
    if (parsed == null) return AppLocalizations.of(context)!.enterValidNumber;
    if (parsed < 1.0) return AppLocalizations.of(context)!.amountMustBeAtLeast;
    return null;
  }

  bool get _canSave {
    final electricVal = double.tryParse(_electricController.text.trim());
    final waterVal = double.tryParse(_waterController.text.trim());
    final electricValid = electricVal != null && electricVal > 0.0;
    final waterValid = waterVal != null && waterVal > 0.0;
    return electricValid || waterValid;
  }

  Future<void> _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_canSave) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final electricVal =
        double.tryParse(_electricController.text.trim()) ?? 0.0;
    final waterVal = double.tryParse(_waterController.text.trim()) ?? 0.0;

    setState(() => _isSaving = true);

    final budgetProvider =
        Provider.of<BudgetProvider>(context, listen: false);
    final propertyId =
        Provider.of<PropertyProvider>(context, listen: false)
                .activeProperty
                ?.id ??
            'default';

    await budgetProvider.saveBudget(
      uid: uid,
      propertyId: propertyId,
      electricBudget: electricVal,
      waterBudget: waterVal,
      month: _selectedMonth,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (budgetProvider.errorMessage.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.budgetSavedSuccessfully),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(budgetProvider.errorMessage),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  String _formatMonthChip(String month) {
    try {
      final dt = DateFormat('yyyy-MM').parse(month);
      return DateFormat('MMM yyyy').format(dt);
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
          _skeletonBox(height: 48),
          const SizedBox(height: 16),
          _skeletonBox(height: 180),
          const SizedBox(height: 16),
          _skeletonBox(height: 180),
          const SizedBox(height: 16),
          _skeletonBox(height: 100),
          const SizedBox(height: 24),
          _skeletonBox(height: 54),
        ],
      ),
    );
  }

  Widget _buildNotificationBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.notifications_off_outlined,
              color: Colors.orange.shade700, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.notificationsDisabledBanner,
              style: TextStyle(
                color: Colors.orange.shade800,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSelector() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _months.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final month = _months[index];
          final isSelected = month == _selectedMonth;
          return ChoiceChip(
            label: Text(_formatMonthChip(month)),
            selected: isSelected,
            onSelected: (_) => _onMonthSelected(month),
            selectedColor: Colors.blue.shade700,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: isSelected ? Colors.white : Colors.black87,
              fontWeight:
                  isSelected ? FontWeight.bold : FontWeight.normal,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isSelected
                    ? Colors.blue.shade700
                    : Colors.grey.shade300,
              ),
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          );
        },
      ),
    );
  }

  Widget _buildBudgetCard({
    required String title,
    required IconData icon,
    required MaterialColor accentColor,
    required TextEditingController controller,
    required double currentSpending,
    required bool showSpending,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: accentColor.shade50,
                child: Icon(icon, color: accentColor.shade700, size: 26),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          if (showSpending) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.trending_up_rounded,
                    size: 16, color: Colors.grey.shade500),
                const SizedBox(width: 6),
                Text(
                  '${AppLocalizations.of(context)!.currentSpending}: ₱${currentSpending.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          TextFormField(
            controller: controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            validator: _validateBudget,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.monthlyBudget,
              hintText: '0.00',
              prefixText: '₱ ',
              suffixText: '/month',
              filled: true,
              fillColor: const Color(0xFFF7F8FC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide:
                    BorderSide(color: accentColor.shade600, width: 1.6),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide:
                    const BorderSide(color: Colors.red, width: 1.4),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide:
                    const BorderSide(color: Colors.red, width: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThresholdsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.blue.withOpacity(0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  color: Colors.blue.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.alertThresholdsInfo,
                style: TextStyle(
                  color: Colors.blueGrey.shade700,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildThresholdRow(
            color: Colors.amber.shade700,
            icon: Icons.warning_amber_rounded,
            label: '75%',
            description: AppLocalizations.of(context)!.threshold75Label,
          ),
          const SizedBox(height: 8),
          _buildThresholdRow(
            color: Colors.orange.shade700,
            icon: Icons.warning_rounded,
            label: '90%',
            description: AppLocalizations.of(context)!.threshold90Label,
          ),
          const SizedBox(height: 8),
          _buildThresholdRow(
            color: Colors.red.shade700,
            icon: Icons.error_rounded,
            label: '100%',
            description: AppLocalizations.of(context)!.threshold100Label,
          ),
        ],
      ),
    );
  }

  Widget _buildThresholdRow({
    required Color color,
    required IconData icon,
    required String label,
    required String description,
  }) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '—',
          style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            description,
            style: TextStyle(
              color: Colors.blueGrey.shade600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BudgetProvider>(
      builder: (context, budgetProvider, _) {
        final isCurrentMonth = _selectedMonth == _currentMonth;

        return Scaffold(
          backgroundColor: const Color(0xFFF3F8FC),
          appBar: AppBar(
            title: Consumer<PropertyProvider>(
              builder: (context, propertyProvider, _) {
                final propertyName =
                    propertyProvider.activeProperty?.name;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.budget,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (propertyName != null && propertyName.isNotEmpty)
                      Text(
                        propertyName,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.normal,
                          color: Colors.black54,
                        ),
                      ),
                  ],
                );
              },
            ),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.black87,
            elevation: 0,
            actions: [
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BudgetHistoryScreen(),
                    ),
                  );
                },
                icon: Icon(Icons.history_rounded,
                    color: Colors.blue.shade700, size: 18),
                label: Text(
                  AppLocalizations.of(context)!.viewHistory,
                  style: TextStyle(
                    color: Colors.blue.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: budgetProvider.isLoading && !_isSaving
                ? _buildSkeleton()
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Notification permission denied banner
                          if (!_hasNotificationPermission)
                            _buildNotificationBanner(),

                          // Month selector
                          _buildMonthSelector(),
                          const SizedBox(height: 20),

                          // Electric budget card
                          _buildBudgetCard(
                            title: AppLocalizations.of(context)!.electricBudget,
                            icon: Icons.bolt_rounded,
                            accentColor: Colors.orange,
                            controller: _electricController,
                            currentSpending:
                                budgetProvider.electricSpending,
                            showSpending: isCurrentMonth,
                          ),
                          const SizedBox(height: 16),

                          // Water budget card
                          _buildBudgetCard(
                            title: AppLocalizations.of(context)!.waterBudget,
                            icon: Icons.water_drop_outlined,
                            accentColor: Colors.blue,
                            controller: _waterController,
                            currentSpending: budgetProvider.waterSpending,
                            showSpending: isCurrentMonth,
                          ),
                          const SizedBox(height: 16),

                          // Alert thresholds info card
                          _buildThresholdsCard(),
                          const SizedBox(height: 24),

                          // Save Budget button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: (_canSave && !_isSaving)
                                  ? _saveBudget
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade700,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    Colors.grey.shade300,
                                disabledForegroundColor:
                                    Colors.grey.shade500,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 16),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      AppLocalizations.of(context)!.saveBudget,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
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
}
