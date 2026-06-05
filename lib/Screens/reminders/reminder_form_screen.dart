import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';

import '../../Models/reminder_model.dart';
import '../../Providers/property_provider.dart';
import '../../services/reminder_service.dart';
import 'package:bantay_bill/l10n/app_localizations.dart';

/// Full implementation of the payment reminder creation / editing form.
///
/// - Pass [existing] to open the form in edit mode.
/// - Returns `true` via [Navigator.pop] when a reminder is saved successfully.
///
/// Requirements: 4.1, 4.2, 4.3, 4.6, 4.7, 4.8, 6.3, 6.4
class ReminderFormScreen extends StatefulWidget {
  /// When non-null, the form is in edit mode.
  final ReminderModel? existing;

  const ReminderFormScreen({super.key, this.existing});

  @override
  State<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends State<ReminderFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _dueDayController = TextEditingController();

  // ── Form state ────────────────────────────────────────────────────────────

  /// Selected utility type: 'electric' or 'water'.
  String? _selectedMeterType;

  /// Selected advance notice in days (1, 3, 5, or 7).
  int _advanceDays = 3;

  bool _isSaving = false;

  // ── Helpers ───────────────────────────────────────────────────────────────

  bool get _isEdit => widget.existing != null;

  static const List<int> _advanceOptions = [1, 3, 5, 7];

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _selectedMeterType = widget.existing!.meterType;
      _dueDayController.text = widget.existing!.dueDay.toString();
      _advanceDays = widget.existing!.advanceDays;
    }
  }

  @override
  void dispose() {
    _dueDayController.dispose();
    super.dispose();
  }

  // ── Save logic ────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMeterType == null) return;

    final int dueDay = int.parse(_dueDayController.text.trim());

    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showError('You must be signed in to save a reminder.');
      return;
    }

    final String? propertyId =
        Provider.of<PropertyProvider>(context, listen: false)
            .activeProperty
            ?.id;
    if (propertyId == null) {
      _showError('No active property found. Please select a property first.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final ReminderService service = ReminderService();

      if (_isEdit) {
        // ── Edit mode ──────────────────────────────────────────────────────
        await service.updateReminder(
          existing: widget.existing!,
          dueDay: dueDay,
          advanceDays: _advanceDays,
        );
      } else {
        // ── Create mode — enforce max 1 per utility per property (Req 4.3) ─
        final List<ReminderModel> existing = await service.getReminders(
          uid: uid,
          propertyId: propertyId,
        );

        final bool duplicate = existing.any(
          (r) => r.meterType == _selectedMeterType,
        );

        if (duplicate) {
          final String label =
              _selectedMeterType == 'electric' ? 'Electric' : 'Water';
          _showError(
            'A $label reminder already exists for this property. '
            'Please edit or delete the existing reminder.',
          );
          return;
        }

        await service.createReminder(
          uid: uid,
          propertyId: propertyId,
          meterType: _selectedMeterType!,
          dueDay: dueDay,
          advanceDays: _advanceDays,
        );
      }

      // ── Check notification permission (Req 4.8) ────────────────────────
      await _checkNotificationPermission();

      if (mounted) {
        Navigator.pop(context, true);
      }
    } on ArgumentError catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Failed to save reminder. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  /// Checks whether notification permission is granted.
  ///
  /// If denied: shows a dialog explaining the requirement (Req 4.8).
  Future<void> _checkNotificationPermission() async {
    if (!mounted) return;

    try {
      final FlutterLocalNotificationsPlugin plugin =
          FlutterLocalNotificationsPlugin();

      bool granted = false;

      if (Platform.isAndroid) {
        final AndroidFlutterLocalNotificationsPlugin? androidImpl =
            plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        granted = await androidImpl?.areNotificationsEnabled() ?? true;
      } else if (Platform.isIOS) {
        final IOSFlutterLocalNotificationsPlugin? iosImpl =
            plugin.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        final NotificationsEnabledOptions? opts =
            await iosImpl?.checkPermissions();
        granted = opts?.isEnabled ?? true;
      } else {
        // Other platforms — assume granted.
        granted = true;
      }

      if (!granted && mounted) {
        await _showPermissionDialog();
      }
    } catch (_) {
      // Permission check is best-effort; don't block the save on failure.
    }
  }

  Future<void> _showPermissionDialog() async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.notificationPermissionRequired),
        content: const Text(
          'BantayBill needs notification permission to remind you before your '
          'utility bills are due. Without this permission, reminders will be '
          'saved but you will not receive any alerts.\n\n'
          'Please enable notifications for BantayBill in your device settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              // Open device notification settings via system intent.
              // We use flutter_local_notifications' platform channel rather
              // than app_settings (not in pubspec) to stay within available
              // packages. The user is given the OS settings path via SnackBar.
              _openNotificationSettings();
            },
            child: Text(l10n.openSettings),
          ),
        ],
      ),
    );
  }

  /// Navigates the user toward the app's notification settings.
  ///
  /// Uses a platform method channel since `app_settings` is not in pubspec.
  /// Falls back to a SnackBar with instructions when the channel is unavailable.
  void _openNotificationSettings() {
    const MethodChannel channel =
        MethodChannel('com.example.bantay_bill/settings');
    channel.invokeMethod<void>('openNotificationSettings').catchError((_) {
      // Method channel not implemented — show a SnackBar instead.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Go to Settings → Apps → BantayBill → Notifications '
              'to enable reminders.',
            ),
            duration: Duration(seconds: 6),
          ),
        );
      }
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bool isEdit = _isEdit;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? l10n.editReminder : l10n.newReminder),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          // Rebuild the Save button whenever any form field changes so the
          // disabled state updates immediately.
          onChanged: () => setState(() {}),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Utility Type ────────────────────────────────────────────
              DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: _selectedMeterType,
                decoration: InputDecoration(
                  labelText: l10n.utilityType,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'electric',
                    child: Text(l10n.electricLabel),
                  ),
                  DropdownMenuItem(
                    value: 'water',
                    child: Text(l10n.waterLabel),
                  ),
                ],
                onChanged: _isEdit
                    ? null // Lock utility type when editing (Req 6.3)
                    : (value) => setState(() => _selectedMeterType = value),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a utility type.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16.0),

              // ── Due Day ─────────────────────────────────────────────────
              TextFormField(
                controller: _dueDayController,
                decoration: const InputDecoration(
                  labelText: 'Due Day (1–28)',
                  border: OutlineInputBorder(),
                  helperText: 'Day of month your bill is due.',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter the due day.';
                  }
                  final int? day = int.tryParse(value.trim());
                  if (day == null || !ReminderService.isValidDueDay(day)) {
                    return l10n.invalidDueDayMessage;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24.0),

              // ── Advance Notice ──────────────────────────────────────────
              Text(
                l10n.advanceNotice,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8.0),
              // RadioGroup manages shared selection state for the advance
              // notice options — avoids deprecated groupValue / onChanged.
              RadioGroup<int>(
                groupValue: _advanceDays,
                onChanged: (value) {
                  if (value != null) setState(() => _advanceDays = value);
                },
                child: Column(
                  children: _advanceOptions
                      .map(
                        (days) => RadioListTile<int>(
                          title: Text(
                            days == 1
                                ? '$days day before'
                                : '$days days before',
                          ),
                          value: days,
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 32.0),

              // ── Save button ─────────────────────────────────────────────
              ElevatedButton(
                // Disabled until the form is valid.
                onPressed: _isSaving ? null : _isSaveEnabled() ? _save : null,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Returns `true` when all required fields have values and the due day input
  /// is non-empty — used to drive the enabled/disabled state of the Save button
  /// without triggering full validation on every keystroke.
  bool _isSaveEnabled() {
    if (_selectedMeterType == null) return false;
    final String text = _dueDayController.text.trim();
    if (text.isEmpty) return false;
    final int? day = int.tryParse(text);
    if (day == null) return false;
    return ReminderService.isValidDueDay(day);
  }
}
