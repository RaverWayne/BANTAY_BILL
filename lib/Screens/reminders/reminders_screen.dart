import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../Models/reminder_model.dart';
import '../../Providers/property_provider.dart';
import '../../Providers/auth_provider.dart';
import '../../services/reminder_service.dart';
import 'reminder_form_screen.dart';
import 'package:bantay_bill/l10n/app_localizations.dart';

/// Displays the list of payment reminders for the active property.
///
/// Requirements: 6.1, 6.2, 6.3, 6.5, 6.6, 6.7
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final ReminderService _reminderService = ReminderService();

  List<ReminderModel> _reminders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Defer the load until the widget tree is available so we can read providers.
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReminders());
  }

  // ── Data loading ──────────────────────────────────────────────────────────

  /// Fetches reminders for the currently active property. (Req 6.1)
  Future<void> _loadReminders() async {
    final authProvider = context.read<AuthProvider>();
    final propertyProvider = context.read<PropertyProvider>();

    final String? uid = authProvider.user?.uid;
    final String? propertyId = propertyProvider.activeProperty?.id;

    if (uid == null || propertyId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final reminders = await _reminderService.getReminders(
        uid: uid,
        propertyId: propertyId,
      );

      if (mounted) {
        setState(() {
          _reminders = reminders;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Delete flow ───────────────────────────────────────────────────────────

  /// Shows a confirmation dialog and deletes the reminder on confirm. (Req 6.5, 6.7)
  Future<void> _confirmDelete(ReminderModel reminder) async {
    final l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteReminderConfirmTitle),
        content: Text(
          'Are you sure you want to delete the '
          '${_utilityLabel(reminder.meterType)} reminder?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _reminderService.deleteReminder(reminder);

      if (mounted) {
        setState(() => _reminders.removeWhere((r) => r.id == reminder.id));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete reminder: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ── Navigation helpers ────────────────────────────────────────────────────

  /// Pushes [ReminderFormScreen] and refreshes the list on success. (Req 6.3)
  Future<void> _openForm({ReminderModel? existing}) async {
    final bool? saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ReminderFormScreen(existing: existing),
      ),
    );

    if (saved == true) _loadReminders();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Returns `"Electric"` or `"Water"` for the given [meterType].
  String _utilityLabel(String meterType) =>
      meterType == 'electric' ? 'Electric' : 'Water';

  /// Returns the icon for the given [meterType].
  IconData _utilityIcon(String meterType) =>
      meterType == 'electric' ? Icons.bolt : Icons.water_drop;

  /// Formats [date] as `"MMM d, yyyy"` (e.g. `"Jan 5, 2025"`).
  String _formatDate(DateTime? date) {
    if (date == null) return '—';
    return DateFormat('MMM d, yyyy').format(date);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.paymentReminders),
      ),
      // FAB — push ReminderFormScreen (new reminder). (Req 6.2)
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        tooltip: 'Add reminder',
        child: const Icon(Icons.add),
      ),
      body: _buildBody(l10n),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    // Loading state (Req 6.1)
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Empty state
    if (_reminders.isEmpty) {
      return Center(
        child: Text(l10n.noRemindersSet),
      );
    }

    // List of reminders (Req 6.6)
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _reminders.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) => _buildReminderTile(_reminders[index]),
    );
  }

  /// Builds a single [ListTile] for [reminder]. (Req 6.6, 6.7)
  Widget _buildReminderTile(ReminderModel reminder) {
    final String label = _utilityLabel(reminder.meterType);
    final String nextDate = _formatDate(reminder.nextReminderDate);

    return ListTile(
      // Leading icon — bolt for electric, water_drop for water
      leading: Icon(
        _utilityIcon(reminder.meterType),
        color: reminder.meterType == 'electric'
            ? Colors.orange.shade700
            : Colors.blue.shade700,
      ),
      // Title: "Electric — Due day 15" / "Water — Due day 20"
      title: Text('$label — Due day ${reminder.dueDay}'),
      // Subtitle: "Remind 3 days before · Next: Jan 12, 2025"
      subtitle: Text(
        'Remind ${reminder.advanceDays} days before · Next: $nextDate',
      ),
      // Trailing: edit + delete buttons
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Edit button → ReminderFormScreen with existing reminder
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit reminder',
            onPressed: () => _openForm(existing: reminder),
          ),
          // Delete button → confirmation AlertDialog → deleteReminder
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete reminder',
            color: Colors.red.shade400,
            onPressed: () => _confirmDelete(reminder),
          ),
        ],
      ),
    );
  }
}
