import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class BreadcrumbItem {
  final String label;
  final String? route;

  const BreadcrumbItem({required this.label, this.route});
}

class AdminBreadcrumbs extends StatelessWidget {
  final List<BreadcrumbItem> items;

  const AdminBreadcrumbs({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isLast = index == items.length - 1;

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.route != null && !isLast)
                InkWell(
                  onTap: () => Navigator.pushNamed(context, item.route!),
                  child: Text(
                    item.label,
                    style: AdminTextStyles.bodySmall.copyWith(
                      color: AdminColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else
                Text(
                  item.label,
                  style: AdminTextStyles.bodySmall.copyWith(
                    color: isLast ? AdminColors.textPrimary : AdminColors.textSecondary,
                    fontWeight: isLast ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              if (!isLast) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right,
                  size: 14,
                  color: AdminColors.textMuted,
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}
