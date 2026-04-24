import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';

import '../../models/meter_reading_model.dart';
import '../../services/meter_service.dart';
import '../../services/utility_rate_service.dart';

class ManualMeterInputScreen extends StatefulWidget {
  final String initialMeterType;
  final String? initialReading;

  const ManualMeterInputScreen({
    super.key,
    required this.initialMeterType,
    this.initialReading,
  });

  @override
  State<ManualMeterInputScreen> createState() => _ManualMeterInputScreenState();
}

class _ManualMeterInputScreenState extends State<ManualMeterInputScreen> {
  final _formKey = GlobalKey<FormState>();
  final _readingController = TextEditingController();

  final MeterService _meterService = MeterService();
  final UtilityRateService _utilityRateService = UtilityRateService();

  late String _meterType;

  MeterReadingModel? _latestReading;
  double _rate = 0.0;

  bool _isSaving = false;
  bool _isLoadingDetails = true;

  @override
  void initState() {
    super.initState();
    _meterType = widget.initialMeterType;

    if (widget.initialReading != null && widget.initialReading!.isNotEmpty) {
      _readingController.text = widget.initialReading!;
    }

    _loadMeterDetails();
  }

  Future<void> _loadMeterDetails() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      setState(() => _isLoadingDetails = false);
      return;
    }

    try {
      final latest = await _meterService.getLatestReading(
        uid: user.uid,
        meterType: _meterType,
      );

      final rate = await _utilityRateService.getRate(_meterType);

      if (!mounted) return;

      setState(() {
        _latestReading = latest;
        _rate = rate;
        _isLoadingDetails = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _rate = _meterType == 'electric' ? 12.0 : 40.0;
        _isLoadingDetails = false;
      });
    }
  }

  @override
  void dispose() {
    _readingController.dispose();
    super.dispose();
  }

  Future<void> _saveReading({
    bool allowReset = false,
    String? resetReason,
  }) async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showSnackBar('No logged-in user found.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final reading = double.parse(_readingController.text.trim());

      final savedReading = await _meterService.saveManualReading(
        uid: user.uid,
        meterType: _meterType,
        reading: reading,
        allowReset: allowReset,
        resetReason: resetReason,
      );

      if (!mounted) return;

      _showSavedDialog(savedReading);
    } catch (e) {
      if (!mounted) return;

      if (e.toString().contains('LOWER_THAN_PREVIOUS')) {
        await _showResetConfirmationDialog();
      } else {
        _showSnackBar('Failed to save reading: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showResetConfirmationDialog() async {
    final confirmReset = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('New Meter Cycle?'),
          content: const Text(
            'This reading is lower than your previous reading.\n\n'
            'Only continue if your meter was replaced, reset, or you are starting a new cycle.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save as Reset'),
            ),
          ],
        );
      },
    );

    if (confirmReset == true) {
      await _saveReading(
        allowReset: true,
        resetReason: 'manual_meter_reset',
      );
    }
  }

  void _showSavedDialog(MeterReadingModel savedReading) {
    final isElectric = savedReading.meterType == 'electric';
    final unit = isElectric ? 'kWh' : 'm³';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text('Reading Saved'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.green.shade600,
                size: 44,
              ),
              const SizedBox(height: 14),
              Text(
                'You used ${savedReading.consumption.toStringAsFixed(2)} $unit.',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Estimated cost: ₱${savedReading.estimatedBill.toStringAsFixed(2)}',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Rate used: ₱${savedReading.rate.toStringAsFixed(2)} per $unit',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 15,
                ),
              ),
              if (savedReading.isReset) ...[
                const SizedBox(height: 12),
                Text(
                  'Saved as a new meter cycle.',
                  style: TextStyle(
                    color: Colors.orange.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context, true);
              },
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

void _showSnackBar(String message, {bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      backgroundColor: isError ? Colors.red : Colors.green,
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final isElectric = _meterType == 'electric';
    final unit = isElectric ? 'kWh' : 'm³';
    final accentColor = isElectric ? Colors.orange : Colors.blue;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        title: const Text('Manual Meter Input'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoadingDetails
              ? _buildSkeleton()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildHeaderCard(
                        context,
                        isElectric: isElectric,
                        accentColor: accentColor,
                      ),
                      const SizedBox(height: 22),
                      _buildReadingInput(unit),
                      const SizedBox(height: 14),
                      _buildInfoCard(unit, accentColor),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isSaving ? null : () => _saveReading(),
                          icon: _isSaving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _isSaving ? 'Saving...' : 'Save Reading',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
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
      ),
    );
  }

Widget _buildSkeleton() {
  return Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        _skeletonBox(height: 120),
        const SizedBox(height: 20),
        _skeletonBox(height: 60),
        const SizedBox(height: 14),
        _skeletonBox(height: 80),
        const SizedBox(height: 20),
        _skeletonBox(height: 50),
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
      borderRadius: BorderRadius.circular(16),
    ),
  );
}

  Widget _buildHeaderCard(
    BuildContext context, {
    required bool isElectric,
    required MaterialColor accentColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: accentColor.shade50,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Icon(
            isElectric ? Icons.bolt_rounded : Icons.water_drop_outlined,
            size: 58,
            color: accentColor.shade600,
          ),
          const SizedBox(height: 14),
          Text(
            isElectric ? 'Electric Meter' : 'Water Meter',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            isElectric
                ? 'Enter your latest electric meter reading.'
                : 'Enter your latest water meter reading.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadingInput(String unit) {
    return TextFormField(
      controller: _readingController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: 'Enter Reading ($unit)',
        hintText: 'Example: 12345',
        prefixIcon: const Icon(Icons.edit_note_outlined),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter a meter reading';
        }

        final reading = double.tryParse(value.trim());

        if (reading == null) {
          return 'Please enter a valid number';
        }

        if (reading < 0) {
          return 'Reading cannot be negative';
        }

        return null;
      },
    );
  }

  Widget _buildInfoCard(String unit, MaterialColor accentColor) {
    final lastReadingText = _latestReading == null
        ? 'No previous reading yet'
        : '${_latestReading!.reading.toStringAsFixed(2)} $unit';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          _infoRow(
            icon: Icons.history,
            label: 'Last reading',
            value: lastReadingText,
            color: accentColor,
          ),
          const SizedBox(height: 12),
          _infoRow(
            icon: Icons.payments_outlined,
            label: 'Current rate',
            value: '₱${_rate.toStringAsFixed(2)} per $unit',
            color: accentColor,
          ),
        ],
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    required MaterialColor color,
  }) {
    return Row(
      children: [
        Icon(icon, color: color.shade600),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}