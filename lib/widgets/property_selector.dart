import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Models/property_model.dart';
import '../Providers/property_provider.dart';

/// Displays the active property as either a non-interactive label (when the
/// user has 0 or 1 properties) or a dropdown selector (when 2+ properties
/// exist).
///
/// Wrapped in [RepaintBoundary] to isolate repaints from the rest of the
/// widget tree. (Req 12.5)
///
/// Requirements: 8.1, 8.2, 8.3, 9.6
class PropertySelector extends StatelessWidget {
  const PropertySelector({super.key});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Consumer<PropertyProvider>(
        builder: (BuildContext context, PropertyProvider propertyProvider, _) {
          final List<PropertyModel> properties = propertyProvider.properties;
          final PropertyModel? activeProperty = propertyProvider.activeProperty;
          final bool isLoading = propertyProvider.isLoading;

          // 0 or 1 properties — render as a non-interactive label (Req 8.1)
          if (properties.length <= 1) {
            return Text(
              activeProperty?.name ?? '',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            );
          }

          // 2+ properties — render a dropdown selector (Req 8.2, 8.3)
          return DropdownButton<PropertyModel>(
            value: activeProperty,
            // Disable dropdown while loading (Req 8.3)
            onChanged: isLoading
                ? null
                : (PropertyModel? selected) {
                    if (selected != null) {
                      propertyProvider.setActiveProperty(selected);
                    }
                  },
            items: properties.map((PropertyModel property) {
              return DropdownMenuItem<PropertyModel>(
                value: property,
                child: Text(
                  property.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              );
            }).toList(),
            underline: const SizedBox.shrink(),
            icon: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.keyboard_arrow_down),
          );
        },
      ),
    );
  }
}
