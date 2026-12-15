import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class AdminFilterDropdown<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final double width;

  const AdminFilterDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.width = 160,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      width: width,
      child: DropdownButtonFormField<T>(
        value: value,
        items: items,
        onChanged: onChanged,
        style: AdminTextStyles.bodySmall.copyWith(color: AdminColors.textPrimary),
        isDense: true,
        icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: AdminColors.textSecondary),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: AdminTextStyles.caption.copyWith(color: AdminColors.textSecondary),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          fillColor: Colors.white,
          filled: true,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AdminColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AdminColors.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class AdminFilterBar extends StatelessWidget {
  final Widget searchField;
  final List<Widget> filters;
  final VoidCallback? onResetFilters;
  final bool hasActiveFilters;

  const AdminFilterBar({
    super.key,
    required this.searchField,
    required this.filters,
    this.onResetFilters,
    this.hasActiveFilters = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminColors.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
            child: searchField,
          ),
          ...filters,
          if (hasActiveFilters && onResetFilters != null)
            TextButton.icon(
              onPressed: onResetFilters,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Reset', style: AdminTextStyles.caption),
              style: TextButton.styleFrom(
                foregroundColor: AdminColors.errorDark,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
            ),
        ],
      ),
    );
  }
}
