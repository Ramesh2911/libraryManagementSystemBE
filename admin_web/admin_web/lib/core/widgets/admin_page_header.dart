import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';
import '../responsive/admin_responsive.dart';
import 'admin_breadcrumbs.dart';

class AdminPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<BreadcrumbItem>? breadcrumbs;
  final List<Widget>? actions;
  final Widget? leading;

  const AdminPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.breadcrumbs,
    this.actions,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AdminResponsive.isMobile(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (breadcrumbs != null) AdminBreadcrumbs(items: breadcrumbs!),
          if (isMobile) ...[
            Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: AdminTextStyles.h2,
                  ),
                ),
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: AdminTextStyles.bodySmall,
              ),
            ],
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: actions!,
              ),
            ],
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      if (leading != null) ...[
                        leading!,
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: AdminTextStyles.h1),
                            if (subtitle != null) ...[
                              const SizedBox(height: 4),
                              Text(subtitle!, style: AdminTextStyles.bodySmall),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (actions != null && actions!.isNotEmpty) ...[
                  const SizedBox(width: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: actions!
                        .map((a) => Padding(
                              padding: const EdgeInsets.only(left: 8.0),
                              child: a,
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 12),
          const Divider(color: AdminColors.border, height: 1),
        ],
      ),
    );
  }
}
