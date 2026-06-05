import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../Models/property_model.dart';
import '../../Providers/property_provider.dart';
import '../../Providers/auth_provider.dart';
import '../../services/property_service.dart';
import 'property_form_screen.dart';
import 'package:bantay_bill/l10n/app_localizations.dart';

/// Displays the list of user properties with full CRUD management.
///
/// Requirements: 7.1, 7.2, 7.5, 7.6, 10.1, 10.3, 10.4, 10.5, 10.6
class PropertiesScreen extends StatelessWidget {
  const PropertiesScreen({super.key});

  // ── Navigation helpers ──────────────────────────────────────────────────

  /// Pushes [PropertyFormScreen] and reloads properties on success.
  Future<void> _openForm(
    BuildContext context, {
    PropertyModel? existing,
  }) async {
    final bool? saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PropertyFormScreen(existing: existing),
      ),
    );

    if (saved == true && context.mounted) {
      // Reload properties from Firestore to reflect the change.
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid != null) {
        await context.read<PropertyProvider>().loadProperties(uid);
      }
    }
  }

  // ── Delete flow ─────────────────────────────────────────────────────────

  /// Handles the delete action.
  ///
  /// If [property] is the default, shows a blocking info dialog (Req 10.6).
  /// Otherwise, shows a confirmation dialog warning about permanent data loss
  /// (Req 10.3, 10.4, 10.5) and calls [PropertyProvider.deleteProperty] on
  /// confirm.
  Future<void> _handleDelete(
    BuildContext context,
    PropertyModel property,
  ) async {
    final l10n = AppLocalizations.of(context)!;

    // Guard: default property cannot be deleted (Req 10.6)
    if (property.isDefault) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          // No ARB key for this specific dialog title — keep hardcoded
          title: const Text('Cannot Delete Default Property'),
          content: Text(l10n.cannotDeleteDefaultProperty),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    // Confirmation dialog — warns about permanent data loss (Req 10.3, 10.4, 10.5)
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deletePropertyConfirmTitle),
        content: Text(
          'Are you sure you want to delete "${property.name}"?\n\n'
          '${l10n.deletePropertyConfirmMessage}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (!context.mounted) return;
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    try {
      await context.read<PropertyProvider>().deleteProperty(
            uid: uid,
            property: property,
          );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete property: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ── Set as Default flow ────────────────────────────────────────────────

  /// Calls [PropertyService.setDefaultProperty] then reloads properties.
  Future<void> _handleSetDefault(
    BuildContext context,
    PropertyModel property,
  ) async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    try {
      await PropertyService().setDefaultProperty(
        uid: uid,
        propertyId: property.id,
      );
      if (context.mounted) {
        await context.read<PropertyProvider>().loadProperties(uid);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to set default property: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Consumer<PropertyProvider>(
      builder: (context, propertyProvider, _) {
        final properties = propertyProvider.properties;
        final bool atMax = properties.length >= 5;
        final l10n = AppLocalizations.of(context)!;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.myProperties),
          ),
          // FAB disabled when at the 5-property limit (Req 7.1)
          floatingActionButton: FloatingActionButton(
            onPressed: atMax ? null : () => _openForm(context),
            tooltip: atMax
                ? l10n.maxPropertiesReached
                : 'Add property',
            child: const Icon(Icons.add),
          ),
          body: _buildBody(context, propertyProvider),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    PropertyProvider propertyProvider,
  ) {
    // Loading state
    if (propertyProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final properties = propertyProvider.properties;

    // Empty state
    if (properties.isEmpty) {
      return Center(
        child: Text(AppLocalizations.of(context)!.noProperties),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: properties.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) =>
          _buildPropertyTile(context, properties[index]),
    );
  }

  /// Builds a single property tile (Req 7.2, 7.5).
  Widget _buildPropertyTile(BuildContext context, PropertyModel property) {
    final String createdAtLabel =
        DateFormat('MMM d, yyyy').format(property.createdAt);
    final l10n = AppLocalizations.of(context)!;

    return ListTile(
      // Leading: house icon + optional default badge (Req 7.5)
      leading: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.home, size: 32),
          if (property.isDefault)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.defaultBadge,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimary,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
      // Title: property name
      title: Text(
        property.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      // Subtitle: creation date
      subtitle: Text('Created $createdAtLabel'),
      // Trailing: PopupMenuButton with Edit / Set as Default / Delete (Req 7.6)
      trailing: PopupMenuButton<_PropertyAction>(
        icon: const Icon(Icons.more_vert),
        tooltip: 'More options',
        onSelected: (action) async {
          switch (action) {
            case _PropertyAction.edit:
              await _openForm(context, existing: property);
            case _PropertyAction.setDefault:
              await _handleSetDefault(context, property);
            case _PropertyAction.delete:
              await _handleDelete(context, property);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: _PropertyAction.edit,
            child: ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.edit),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          PopupMenuItem(
            value: _PropertyAction.setDefault,
            child: ListTile(
              leading: const Icon(Icons.star_outline),
              title: Text(l10n.setAsDefault),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          PopupMenuItem(
            value: _PropertyAction.delete,
            child: ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(l10n.delete, style: const TextStyle(color: Colors.red)),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

/// Internal enum for the popup menu actions on each property tile.
enum _PropertyAction { edit, setDefault, delete }
