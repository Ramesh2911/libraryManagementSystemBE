import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class AdminEmptyState extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Widget? action;

  const AdminEmptyState({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AdminColors.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 36, color: AdminColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Text(title, style: AdminTextStyles.h3),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              description,
              style: AdminTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 18),
            action!,
          ],
        ],
      ),
    );
  }
}
