import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class AdminPagination extends StatelessWidget {
  final int totalItems;
  final int currentPage;
  final int itemsPerPage;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int>? onItemsPerPageChanged;

  const AdminPagination({
    super.key,
    required this.totalItems,
    required this.currentPage,
    this.itemsPerPage = 10,
    required this.onPageChanged,
    this.onItemsPerPageChanged,
  });

  List<int?> _buildPageNumbers(int totalPages, int safeCurrent) {
    if (totalPages <= 7) {
      return List.generate(totalPages, (i) => i + 1);
    }

    final pages = <int?>[1];
    if (safeCurrent > 3) pages.add(null);

    final start = (safeCurrent - 1).clamp(2, totalPages - 1);
    final end = (safeCurrent + 1).clamp(2, totalPages - 1);
    for (int p = start; p <= end; p++) {
      pages.add(p);
    }

    if (safeCurrent < totalPages - 2) pages.add(null);
    pages.add(totalPages);
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    if (totalItems <= 0) return const SizedBox.shrink();

    final totalPages = (totalItems / itemsPerPage).ceil().clamp(1, 999999);
    final safeCurrent = currentPage.clamp(1, totalPages);
    final startItem = (safeCurrent - 1) * itemsPerPage + 1;
    final endItem = (safeCurrent * itemsPerPage > totalItems)
        ? totalItems
        : safeCurrent * itemsPerPage;

    final pageTokens = _buildPageNumbers(totalPages, safeCurrent);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AdminColors.surface,
        border: Border(top: BorderSide(color: AdminColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 640;

          final leftInfo = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Showing $startItem–$endItem of $totalItems entries',
                style: AdminTextStyles.bodySmall.copyWith(
                  color: AdminColors.textSecondary,
                ),
              ),
              if (onItemsPerPageChanged != null) ...[
                const SizedBox(width: 16),
                Text(
                  'Rows:',
                  style: AdminTextStyles.caption.copyWith(
                    color: AdminColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: AdminColors.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AdminColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: const [10, 20, 50].contains(itemsPerPage)
                          ? itemsPerPage
                          : 10,
                      isDense: true,
                      style: AdminTextStyles.caption.copyWith(
                        color: AdminColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      items: const [10, 20, 50]
                          .map(
                            (size) => DropdownMenuItem<int>(
                              value: size,
                              child: Text('$size'),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) onItemsPerPageChanged!(val);
                      },
                    ),
                  ),
                ),
              ],
            ],
          );

          final controls = Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _PageNavButton(
                label: isCompact ? null : 'Previous',
                icon: Icons.chevron_left,
                enabled: safeCurrent > 1,
                onTap: () => onPageChanged(safeCurrent - 1),
              ),
              ...pageTokens.map((token) {
                if (token == null) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Text('...', style: AdminTextStyles.caption),
                  );
                }
                final isActive = token == safeCurrent;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: isActive ? null : () => onPageChanged(token),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 32,
                      constraints: const BoxConstraints(minWidth: 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AdminColors.primary
                            : AdminColors.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isActive
                              ? AdminColors.primary
                              : AdminColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$token',
                            style: AdminTextStyles.caption.copyWith(
                              color: isActive
                                  ? Colors.white
                                  : AdminColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              _PageNavButton(
                label: isCompact ? null : 'Next',
                icon: Icons.chevron_right,
                iconTrailing: true,
                enabled: safeCurrent < totalPages,
                onTap: () => onPageChanged(safeCurrent + 1),
              ),
            ],
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                leftInfo,
                const SizedBox(height: 10),
                controls,
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              leftInfo,
              controls,
            ],
          );
        },
      ),
    );
  }
}

class _PageNavButton extends StatelessWidget {
  final String? label;
  final IconData icon;
  final bool iconTrailing;
  final bool enabled;
  final VoidCallback onTap;

  const _PageNavButton({
    this.label,
    required this.icon,
    this.iconTrailing = false,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AdminColors.textPrimary : AdminColors.textMuted;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 32,
          padding: EdgeInsets.symmetric(horizontal: label == null ? 8 : 10),
          decoration: BoxDecoration(
            color: AdminColors.surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AdminColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!iconTrailing) Icon(icon, size: 16, color: color),
              if (label != null) ...[
                if (!iconTrailing) const SizedBox(width: 4),
                Text(
                  label!,
                  style: AdminTextStyles.caption.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (iconTrailing) const SizedBox(width: 4),
              ],
              if (iconTrailing) Icon(icon, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
