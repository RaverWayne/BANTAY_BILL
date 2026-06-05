import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Models/property_model.dart';
import '../services/logging_service.dart';
import '../services/property_service.dart';

/// Manages the list of user properties and the currently active property.
///
/// This is the single source of truth for which property is active.
/// All screens that need a property ID should read [activeProperty] from here.
///
/// Requirements: 7.1, 7.4, 7.6, 8.2, 8.3, 8.4, 8.6, 10.7
class PropertyProvider with ChangeNotifier {
  final PropertyService _propertyService;
  final SharedPreferences _prefs;

  List<PropertyModel> _properties = [];
  PropertyModel? _activeProperty;
  bool _isLoading = false;
  bool _needsFirstProperty = false;

  static const String _activePropertyKey = 'activePropertyId';

  PropertyProvider({
    required PropertyService propertyService,
    required SharedPreferences prefs,
  })  : _propertyService = propertyService,
        _prefs = prefs;

  // ── Getters ───────────────────────────────────────────────────────────────

  /// Returns an unmodifiable view of the properties list.
  List<PropertyModel> get properties => List.unmodifiable(_properties);

  /// The currently active/selected property.
  PropertyModel? get activeProperty => _activeProperty;

  /// True while an async operation is in progress.
  bool get isLoading => _isLoading;

  /// True when the user has no properties and needs to create the first one.
  /// Req 7.7
  bool get needsFirstProperty => _needsFirstProperty;

  // ── Public methods ────────────────────────────────────────────────────────

  /// Loads all properties for [uid] from Firestore and restores the last
  /// active property from [SharedPreferences].
  ///
  /// Loading sequence (Req 8.4):
  /// a. fetch from PropertyService.getProperties(uid)
  /// b. if empty, expose needsFirstProperty == true (Req 7.7)
  /// c. read SharedPreferences.getString('activePropertyId')
  /// d. resolve _activeProperty as: persisted id → default → first
  /// e. notifyListeners()
  Future<void> loadProperties(String uid) async {
    _isLoading = true;
    _needsFirstProperty = false;
    notifyListeners();

    try {
      _properties = await _propertyService.getProperties(uid);

      if (_properties.isEmpty) {
        // Req 7.7 — prompt user to create first property
        _needsFirstProperty = true;
        _activeProperty = null;
      } else {
        _needsFirstProperty = false;
        _activeProperty = _resolveActiveProperty();
      }
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to load properties for uid=$uid',
        source: 'PropertyProvider',
        error: e,
        stackTrace: stackTrace,
      );
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Sets [property] as the active property and persists the choice to
  /// [SharedPreferences] so it survives app restarts (Req 8.4).
  Future<void> setActiveProperty(PropertyModel property) async {
    _activeProperty = property;
    await _prefs.setString(_activePropertyKey, property.id);
    notifyListeners();
  }

  /// Creates a new property for [uid] with the given [name].
  ///
  /// Enforces the 5-property maximum (Req 7.1). If this is the first property,
  /// it is automatically set as active and as the default (Req 7.4).
  ///
  /// Returns the created [PropertyModel], or `null` on failure.
  Future<PropertyModel?> createProperty({
    required String uid,
    required String name,
  }) async {
    if (_properties.length >= 5) {
      // Req 7.6 — max 5 properties; callers should display the error message
      throw StateError('You have reached the maximum of 5 properties.');
    }

    final bool isFirst = _properties.isEmpty;

    _isLoading = true;
    notifyListeners();

    try {
      final PropertyModel created = await _propertyService.createProperty(
        uid: uid,
        name: name,
        isDefault: isFirst,
      );

      _properties = [..._properties, created];

      if (isFirst) {
        // Req 7.4 — first property becomes active and default
        _needsFirstProperty = false;
        await setActiveProperty(created);
      }

      notifyListeners();
      return created;
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to create property for uid=$uid, name=$name',
        source: 'PropertyProvider',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Renames [property] to [newName] in Firestore and updates the in-memory
  /// list accordingly.
  Future<void> renameProperty({
    required PropertyModel property,
    required String newName,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _propertyService.renameProperty(
        uid: property.uid,
        propertyId: property.id,
        newName: newName,
      );

      // Update the in-memory copy with the new name
      final PropertyModel updated = property.copyWith(name: newName.trim());
      _properties = _properties
          .map((p) => p.id == property.id ? updated : p)
          .toList();

      // If the renamed property is active, update the active reference too
      if (_activeProperty?.id == property.id) {
        _activeProperty = updated;
      }
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to rename property ${property.id}',
        source: 'PropertyProvider',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deletes [property] for [uid].
  ///
  /// Guards:
  /// - Throws if [property.isDefault] is true (Req 10.6).
  ///
  /// If the deleted property was active, switches [_activeProperty] to the
  /// default property (Req 10.7).
  Future<void> deleteProperty({
    required String uid,
    required PropertyModel property,
  }) async {
    if (property.isDefault) {
      throw StateError(
        'You cannot delete your default property. '
        'Set another property as default first.',
      );
    }

    _isLoading = true;
    notifyListeners();

    try {
      await _propertyService.deleteProperty(uid: uid, property: property);

      // Remove from in-memory list
      _properties = _properties.where((p) => p.id != property.id).toList();

      // Req 10.7 — if the deleted property was active, fall back to default
      if (_activeProperty?.id == property.id) {
        final PropertyModel? defaultProperty = _properties.cast<PropertyModel?>().firstWhere(
          (p) => p?.isDefault == true,
          orElse: () => _properties.isNotEmpty ? _properties.first : null,
        );
        if (defaultProperty != null) {
          await setActiveProperty(defaultProperty);
        } else {
          _activeProperty = null;
          _needsFirstProperty = true;
        }
      }
    } catch (e, stackTrace) {
      LoggingService.error(
        'Failed to delete property ${property.id} for uid=$uid',
        source: 'PropertyProvider',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  /// Resolves the active property using the priority order:
  /// 1. Persisted ID from SharedPreferences
  /// 2. The default property (isDefault == true)
  /// 3. The first property in the list
  ///
  /// Implements Req 8.6 (falls back to default when persisted property is gone).
  PropertyModel? _resolveActiveProperty() {
    if (_properties.isEmpty) return null;

    final String? savedId = _prefs.getString(_activePropertyKey);

    if (savedId != null && savedId.isNotEmpty) {
      final PropertyModel? persisted = _properties.cast<PropertyModel?>().firstWhere(
        (p) => p?.id == savedId,
        orElse: () => null,
      );
      if (persisted != null) return persisted;
      // Persisted ID not found — fall through to default (Req 8.6)
    }

    // Fall back to the default property
    final PropertyModel? defaultProperty = _properties.cast<PropertyModel?>().firstWhere(
      (p) => p?.isDefault == true,
      orElse: () => null,
    );
    if (defaultProperty != null) return defaultProperty;

    // Final fallback: first in list
    return _properties.first;
  }
}
