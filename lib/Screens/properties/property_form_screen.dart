import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../Models/property_model.dart';
import '../../Providers/property_provider.dart';
import 'package:bantay_bill/l10n/app_localizations.dart';

/// Form screen for creating a new property or editing an existing one.
///
/// Accepts an optional [existing] property for edit mode.
/// Pops `true` on successful save so callers can refresh their list.
///
/// Requirements: 7.2, 10.1, 10.2
class PropertyFormScreen extends StatefulWidget {
  final PropertyModel? existing;

  const PropertyFormScreen({super.key, this.existing});

  @override
  State<PropertyFormScreen> createState() => _PropertyFormScreenState();
}

class _PropertyFormScreenState extends State<PropertyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  bool _isSaving = false;
  bool _isFormValid = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existing?.name ?? '',
    );
    // Pre-compute validity for edit mode so Save is immediately enabled.
    _isFormValid = _nameController.text.trim().isNotEmpty &&
        _nameController.text.trim().length <= 40;
    _nameController.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    final trimmed = _nameController.text.trim();
    final valid = trimmed.isNotEmpty && trimmed.length <= 40;
    if (valid != _isFormValid) {
      setState(() => _isFormValid = valid);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    final String name = _nameController.text.trim();
    final provider = Provider.of<PropertyProvider>(context, listen: false);

    try {
      if (_isEditing) {
        // EDIT mode — rename existing property (Req 10.2)
        await provider.renameProperty(
          property: widget.existing!,
          newName: name,
        );
      } else {
        // CREATE mode — create a new property (Req 7.2, 10.1)
        final String? uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) {
          throw StateError('You must be signed in to create a property.');
        }
        await provider.createProperty(uid: uid, name: name);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.editProperty : l10n.newProperty),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: l10n.propertyName,
                  hintText: 'e.g. Home, Office, Province House',
                ),
                maxLength: 40,
                textInputAction: TextInputAction.done,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty || trimmed.length > 40) {
                    return l10n.propertyNameValidationError;
                  }
                  return null;
                },
                onFieldSubmitted: (_) {
                  if (_isFormValid && !_isSaving) _save();
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: (_isFormValid && !_isSaving) ? _save : null,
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
}
