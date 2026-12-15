import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class DetailFieldItem {
  final String label;
  final String value;
  final Widget? customValue;
  final bool copyable;

  const DetailFieldItem({
    required this.label,
    required this.value,
    this.customValue,
    this.copyable = false,
  });
}

class AdminDetailPanel extends StatelessWidget {
  final String? title;
  final List<DetailFieldItem> items;
  final int crossAxisCount;

  const AdminDetailPanel({
    super.key,
    this.title,
    required this.items,
    this.crossAxisCount = 2,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: AdminTextStyles.h3),
            const SizedBox(height: 16),
            const Divider(color: AdminColors.border, height: 1),
            const SizedBox(height: 16),
          ],
          Wrap(
            spacing: 24,
            runSpacing: 18,
            children: items.map((item) {
              return SizedBox(
                width: 220,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      style: AdminTextStyles.caption.copyWith(color: AdminColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    item.customValue ??
                        SelectableText(
                          item.value,
                          style: AdminTextStyles.bodyMedium,
                        ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
