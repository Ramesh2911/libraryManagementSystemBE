import 'package:flutter/material.dart';
import '../../app/routes/admin_route_names.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';
import '../responsive/admin_responsive.dart';
import '../services/demo_notification_service.dart';

class AdminTopbar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onOpenDrawer;
  final bool isSupportModeActive;
  final String? supportModeOwnerName;
  final VoidCallback? onExitSupportMode;

  const AdminTopbar({
    super.key,
    this.onOpenDrawer,
    this.isSupportModeActive = false,
    this.supportModeOwnerName,
    this.onExitSupportMode,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final isDesktop = AdminResponsive.isDesktop(context);

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AdminColors.surface,
        border: Border(bottom: BorderSide(color: AdminColors.border)),
      ),
      child: Row(
        children: [
          // Hamburger toggle for mobile/tablet
          if (!isDesktop)
            IconButton(
              icon: const Icon(Icons.menu, color: AdminColors.textPrimary),
              onPressed: onOpenDrawer,
              tooltip: 'Open navigation',
            ),

          if (isDesktop) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AdminColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AdminColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield, size: 14, color: AdminColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Super Admin Console',
                    style: AdminTextStyles.caption.copyWith(
                      color: AdminColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const Spacer(),

          // Support Mode Pill if active
          if (isSupportModeActive) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber.shade700),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.visibility, size: 16, color: Colors.brown),
                  const SizedBox(width: 6),
                  Text(
                    'Viewing: ${supportModeOwnerName ?? "Owner"}',
                    style: AdminTextStyles.caption.copyWith(
                      color: Colors.brown.shade900,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onExitSupportMode,
                    child: const Icon(Icons.close, size: 16, color: Colors.brown),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
          ],

          // Quick Action: Notification Bell
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none_outlined, color: AdminColors.textSecondary),
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AdminColors.error,
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      '3',
                      style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            onPressed: () {
              Navigator.pushNamed(context, AdminRouteNames.notifications);
            },
            tooltip: 'Announcements & Alerts',
          ),

          const SizedBox(width: 8),
          const VerticalDivider(indent: 16, endIndent: 16, color: AdminColors.border),
          const SizedBox(width: 8),

          // User Profile Dropdown
          PopupMenuButton<String>(
            tooltip: 'Account Menu',
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            onSelected: (value) {
              if (value == 'profile') {
                Navigator.pushNamed(context, AdminRouteNames.profile);
              } else if (value == 'settings') {
                Navigator.pushNamed(context, AdminRouteNames.appSettings);
              } else if (value == 'session_expired') {
                Navigator.pushNamed(context, AdminRouteNames.sessionExpired);
              } else if (value == 'logout') {
                DemoNotificationService.showInfo(context, 'Super Admin session terminated.');
                Navigator.pushReplacementNamed(context, AdminRouteNames.login);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Vikram Malhotra', style: AdminTextStyles.bodyMedium),
                    Text('Super Admin (Platform Owner)', style: AdminTextStyles.caption),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline, size: 18),
                    SizedBox(width: 10),
                    Text('My Profile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Global Settings'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'session_expired',
                child: Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Simulate Session Expiry'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: AdminColors.error),
                    SizedBox(width: 10),
                    Text('Sign Out', style: TextStyle(color: AdminColors.error)),
                  ],
                ),
              ),
            ],
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: AdminColors.primaryLight,
                  child: Text(
                    'VM',
                    style: AdminTextStyles.caption.copyWith(
                      color: AdminColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isDesktop) ...[
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Vikram Malhotra',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AdminColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Super Admin',
                        style: TextStyle(
                          fontSize: 11,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.keyboard_arrow_down, size: 16, color: AdminColors.textSecondary),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
