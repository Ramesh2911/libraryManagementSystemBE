import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class AdminStatusBadge extends StatelessWidget {
  final String status;
  final Color? customColor;
  final Color? customTextColor;
  final IconData? icon;

  const AdminStatusBadge({
    super.key,
    required this.status,
    this.customColor,
    this.customTextColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final lower = status.toLowerCase();

    Color bgColor = AdminColors.surfaceVariant;
    Color textColor = AdminColors.textSecondary;
    IconData? badgeIcon = icon;

    if (customColor != null) {
      bgColor = customColor!.withValues(alpha: 0.12);
      textColor = customTextColor ?? customColor!;
    } else if (lower.contains('active') ||
        lower.contains('successful') ||
        lower.contains('resolved') ||
        lower.contains('completed') ||
        lower.contains('healthy') ||
        lower.contains('paid')) {
      bgColor = AdminColors.successLight;
      textColor = AdminColors.successDark;
      badgeIcon ??= Icons.check_circle_outline;
    } else if (lower.contains('trial') ||
        lower.contains('processing') ||
        lower.contains('progress') ||
        lower.contains('normal') ||
        lower.contains('info')) {
      bgColor = AdminColors.infoLight;
      textColor = AdminColors.infoDark;
      badgeIcon ??= Icons.timelapse;
    } else if (lower.contains('expir') ||
        lower.contains('pending') ||
        lower.contains('waiting') ||
        lower.contains('warning') ||
        lower.contains('medium') ||
        lower.contains('queued')) {
      bgColor = AdminColors.warningLight;
      textColor = AdminColors.warningDark;
      badgeIcon ??= Icons.warning_amber_rounded;
    } else if (lower.contains('suspend') ||
        lower.contains('blocked') ||
        lower.contains('failed') ||
        lower.contains('critical') ||
        lower.contains('high') ||
        lower.contains('offline') ||
        lower.contains('overdue')) {
      bgColor = AdminColors.errorLight;
      textColor = AdminColors.errorDark;
      badgeIcon ??= Icons.error_outline;
    } else if (lower.contains('refund') || lower.contains('purple')) {
      bgColor = AdminColors.purpleLight;
      textColor = AdminColors.purple;
      badgeIcon ??= Icons.replay;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: textColor.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badgeIcon != null) ...[
            Icon(badgeIcon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            status,
            style: AdminTextStyles.caption.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
