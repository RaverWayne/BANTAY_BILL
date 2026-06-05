// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UtilityRateSettingsScreen extends StatefulWidget {
  const UtilityRateSettingsScreen({super.key});

  @override
  State<UtilityRateSettingsScreen> createState() =>
      _UtilityRateSettingsScreenState();
}

class _UtilityRateSettingsScreenState
    extends State<UtilityRateSettingsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController _electricRateController =
      TextEditingController();
  final TextEditingController _waterRateController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadRates();
  }

  @override
  void dispose() {
    _electricRateController.dispose();
    _waterRateController.dispose();
    super.dispose();
  }

  Future<void> _loadRates() async {
    try {
      final electricDoc =
          await _firestore.collection('utility_rates').doc('electric').get();

      final waterDoc =
          await _firestore.collection('utility_rates').doc('water').get();

      final electricRate = electricDoc.data()?['rate'] ?? 12;
      final waterRate = waterDoc.data()?['rate'] ?? 40;

      _electricRateController.text = electricRate.toString();
      _waterRateController.text = waterRate.toString();

      if (!mounted) return;
      setState(() => _isLoading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Failed to load rates: $e', isError: true);
    }
  }

  Future<void> _confirmSaveRates() async {
    final electricRate = double.tryParse(_electricRateController.text.trim());
    final waterRate = double.tryParse(_waterRateController.text.trim());

    if (electricRate == null || electricRate <= 0) {
      _showSnackBar('Please enter a valid electric rate.', isError: true);
      return;
    }

    if (waterRate == null || waterRate <= 0) {
      _showSnackBar('Please enter a valid water rate.', isError: true);
      return;
    }

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Save utility rates?'),
          content: Text(
            'Electric: ₱${electricRate.toStringAsFixed(2)} / kWh\n'
            'Water: ₱${waterRate.toStringAsFixed(2)} / m³\n\n'
            'New readings will use these updated rates.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (shouldSave == true) {
      await _saveRates(electricRate, waterRate);
    }
  }

  Future<void> _saveRates(double electricRate, double waterRate) async {
    setState(() => _isSaving = true);

    try {
      await _firestore.collection('utility_rates').doc('electric').set({
        'meterType': 'electric',
        'rate': electricRate,
        'unit': 'kWh',
        'label': 'Electric Rate',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection('utility_rates').doc('water').set({
        'meterType': 'water',
        'rate': waterRate,
        'unit': 'm³',
        'label': 'Water Rate',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      _showSnackBar('Utility rates updated successfully.');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Failed to save rates: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        title: const Text('Utility Rates'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading
            ? _buildSkeleton()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildInfoCard(),
                    const SizedBox(height: 16),
                    _buildRateCard(
                      title: 'Electric Rate',
                      subtitle: 'Price used for electric bill estimates',
                      icon: Icons.flash_on_rounded,
                      controller: _electricRateController,
                      unit: 'kWh',
                      color: Colors.orange,
                    ),
                    const SizedBox(height: 16),
                    _buildRateCard(
                      title: 'Water Rate',
                      subtitle: 'Price used for water bill estimates',
                      icon: Icons.water_drop_rounded,
                      controller: _waterRateController,
                      unit: 'm³',
                      color: Colors.blue,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _confirmSaveRates,
                        icon: _isSaving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_rounded),
                        label: Text(_isSaving ? 'Saving...' : 'Save Rates'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

Widget _buildSkeleton() {
  return Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        _skeletonBox(height: 72),
        const SizedBox(height: 16),
        _skeletonBox(height: 210),
        const SizedBox(height: 16),
        _skeletonBox(height: 210),
        const SizedBox(height: 24),
        _skeletonBox(height: 54),
      ],
    ),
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

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.blue.withOpacity(0.16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Colors.blue.shade700,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'These rates are used to estimate your bill when you add new meter readings.',
              style: TextStyle(
                color: Colors.blueGrey.shade700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRateCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required TextEditingController controller,
    required String unit,
    required MaterialColor color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: color.shade50,
            child: Icon(
              icon,
              color: color.shade700,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Rate per $unit',
              prefixIcon: const Icon(Icons.payments_outlined),
              prefixText: '₱ ',
              suffixText: '/ $unit',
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
                borderSide: BorderSide(color: color.shade600, width: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}