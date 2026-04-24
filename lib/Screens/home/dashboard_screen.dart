import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

import '../../providers/auth_provider.dart';
import '../../models/meter_reading_model.dart';
import '../../services/meter_service.dart';

import '../profile/profile_screen.dart';
import '../meter/manual_meter_input_screen.dart';
import '../meter/camera_meter_screen.dart';
import '../meter/history_screen.dart';
import '../settings/utility_rate_settings_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _loadLatestReadings();
  }

  Future<void> _loadLatestReadings() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      if (mounted) {
        setState(() => _isLoadingReadings = false);
      }
      return;
    }

    try {
      final electric = await _meterService.getLatestReading(
        uid: firebaseUser.uid,
        meterType: 'electric',
      );

      final water = await _meterService.getLatestReading(
        uid: firebaseUser.uid,
        meterType: 'water',
      );

      final electricMonthlyBill = await _meterService.getMonthlyEstimatedBill(
        uid: firebaseUser.uid,
        meterType: 'electric',
        month: DateTime.now(),
      );

      final waterMonthlyBill = await _meterService.getMonthlyEstimatedBill(
        uid: firebaseUser.uid,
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
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoadingReadings = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load readings: $e'),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      
      builder: (context) {
        return SafeArea(
          child: Padding(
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
                  title: 'Profile',
                  value: 'profile',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.payments_outlined,
                  title: 'Utility Rates',
                  value: 'rates',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.info_outline,
                  title: 'About App',
                  value: 'about',
                ),
                const SizedBox(height: 10),
                _menuTile(
                  icon: Icons.logout,
                  title: 'Logout',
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
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ProfileScreen()),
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
      applicationVersion: 'Sprint 2 Build',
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alerts will be added in the Budget System.'),
        ),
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
                  title: 'Scan Electric Meter',
                  onTap: () {
                    Navigator.pop(context);
                    _openCameraScanner('electric');
                  },
                ),
                _bottomSheetButton(
                  icon: Icons.water_drop_outlined,
                  title: 'Scan Water Meter',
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
                  title: 'Electric History',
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
                  title: 'Water History',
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
                  title: 'Utility Rates',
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
                  title: 'About App',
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

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final user = authProvider.user;
        final displayName = (user?.displayName ?? 'User').trim();

        final firebaseUser = FirebaseAuth.instance.currentUser;
        final photoUrl = firebaseUser?.photoURL;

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
                    _buildTopHeader(
                      context,
                      authProvider,
                      displayName,
                      photoUrl,
                    ),
                    const SizedBox(height: 24),
                    _sectionTitle('This Month'),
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
                              title: 'Electric',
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
                              title: 'Water',
                              reading: _waterReading,
                              icon: Icons.water_drop_outlined,
                              unit: 'm³',
                              accentColor: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 26),
                    _sectionTitle('Add Meter Reading'),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: 'Electric',
                            subtitle: 'Manual input',
                            icon: Icons.bolt_rounded,
                            accentColor: Colors.orange,
                            onTap: () => _openManualInput('electric'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: 'Water',
                            subtitle: 'Manual input',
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
                            title: 'Scan Electric',
                            subtitle: 'Camera OCR',
                            icon: Icons.camera_alt_outlined,
                            accentColor: Colors.orange,
                            onTap: () => _openCameraScanner('electric'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: 'Scan Water',
                            subtitle: 'Camera OCR',
                            icon: Icons.camera_alt_outlined,
                            accentColor: Colors.blue,
                            onTap: () => _openCameraScanner('water'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    _sectionTitle('Consumption History'),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: 'Electric History',
                            subtitle: 'View usage',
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
                            title: 'Water History',
                            subtitle: 'View usage',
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
                    const SizedBox(height: 24),
                    _buildNextStepCard(
                      context,
                      icon: Icons.info_outline,
                      title: 'How this works',
                      description:
                          'The app uses your latest reading minus the previous reading to compute this month’s consumption and estimated bill.',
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
          Text(
            'Electric: ₱${_electricMonthlyBill.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Water: ₱${_waterMonthlyBill.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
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
        height: 150,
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
            Icon(icon, color: accentColor.shade600, size: 34),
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

  Widget _buildNextStepCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.blue.shade700, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 23,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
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