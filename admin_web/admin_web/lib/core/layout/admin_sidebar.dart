import 'package:flutter/material.dart';
import '../../app/routes/admin_route_names.dart';
import '../../app/theme/admin_colors.dart';
import '../widgets/libwork_logo.dart';

class SidebarItemData {
  final String label;
  final IconData icon;
  final String route;
  final List<String> matchPrefixes;
  final int? badgeCount;
  final Color? badgeColor;

  const SidebarItemData({
    required this.label,
    required this.icon,
    required this.route,
    this.matchPrefixes = const [],
    this.badgeCount,
    this.badgeColor,
  });

  bool matches(String currentRoute) {
    if (currentRoute == route) return true;
    if (route != AdminRouteNames.dashboard && currentRoute.startsWith(route)) {
      return true;
    }
    return matchPrefixes.any(currentRoute.startsWith);
  }
}

class SidebarSectionData {
  final String title;
  final List<SidebarItemData> items;

  const SidebarSectionData({
    required this.title,
    required this.items,
  });
}

class AdminSidebar extends StatelessWidget {
  final String currentRoute;
  final bool isCollapsed;
  final VoidCallback? onToggleCollapse;

  const AdminSidebar({
    super.key,
    required this.currentRoute,
    this.isCollapsed = false,
    this.onToggleCollapse,
  });

  static const List<SidebarSectionData> sidebarSections = [
    SidebarSectionData(
      title: 'OVERVIEW',
      items: [
        SidebarItemData(
          label: 'Dashboard',
          icon: Icons.dashboard_outlined,
          route: AdminRouteNames.dashboard,
        ),
      ],
    ),
    SidebarSectionData(
      title: 'MANAGEMENT',
      items: [
        SidebarItemData(
          label: 'Owners',
          icon: Icons.corporate_fare_outlined,
          route: AdminRouteNames.owners,
        ),
        SidebarItemData(
          label: 'Reading Rooms',
          icon: Icons.meeting_room_outlined,
          route: AdminRouteNames.readingRooms,
        ),
        SidebarItemData(
          label: 'Users & Roles',
          icon: Icons.people_outline,
          route: AdminRouteNames.users,
        ),
      ],
    ),
    SidebarSectionData(
      title: 'BILLING',
      items: [
        SidebarItemData(
          label: 'Subscriptions',
          icon: Icons.card_membership_outlined,
          route: AdminRouteNames.subscriptions,
        ),
        SidebarItemData(
          label: 'Payments & Invoices',
          icon: Icons.account_balance_wallet_outlined,
          route: AdminRouteNames.payments,
          matchPrefixes: [AdminRouteNames.invoices],
        ),
      ],
    ),
    SidebarSectionData(
      title: 'OPERATIONS',
      items: [
        SidebarItemData(
          label: 'Support Center',
          icon: Icons.support_agent_outlined,
          route: AdminRouteNames.support,
          badgeCount: 4,
          badgeColor: AdminColors.warning,
        ),
        SidebarItemData(
          label: 'Notifications',
          icon: Icons.notifications_none_outlined,
          route: AdminRouteNames.notifications,
        ),
      ],
    ),
    SidebarSectionData(
      title: 'INSIGHTS',
      items: [
        SidebarItemData(
          label: 'Analytics',
          icon: Icons.insights_outlined,
          route: AdminRouteNames.analytics,
        ),
      ],
    ),
    SidebarSectionData(
      title: 'SYSTEM',
      items: [
        SidebarItemData(
          label: 'Admin Management',
          icon: Icons.admin_panel_settings_outlined,
          route: AdminRouteNames.adminManagement,
        ),
        SidebarItemData(
          label: 'Security & Audit',
          icon: Icons.shield_outlined,
          route: AdminRouteNames.auditLogs,
          matchPrefixes: [
            AdminRouteNames.securityEvents,
            AdminRouteNames.deletedData,
          ],
        ),
        SidebarItemData(
          label: 'Settings',
          icon: Icons.settings_outlined,
          route: AdminRouteNames.appSettings,
          matchPrefixes: [
            AdminRouteNames.dataExports,
            AdminRouteNames.backupSystem,
            AdminRouteNames.systemHealth,
            AdminRouteNames.supportMode,
          ],
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final width = isCollapsed ? 72.0 : 250.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: width,
      decoration: const BoxDecoration(
        color: AdminColors.sidebarBackground,
        border: Border(
          right: BorderSide(color: Color(0xFF1E293B)),
        ),
      ),
      child: Column(
        children: [
          // Header / Logo
          Container(
            height: 64,
            padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 12 : 20),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF1E293B))),
            ),
            child: isCollapsed
                ? Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const LibworkMark(size: 24),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const LibworkLogoBadge(height: 26),
                      const SizedBox(height: 5),
                      Text(
                        'SUPER ADMIN',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AdminColors.secondary.withValues(alpha: 0.9),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
          ),

          // Navigation Links
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              itemCount: sidebarSections.length,
              itemBuilder: (context, sectionIndex) {
                final section = sidebarSections[sectionIndex];
                return Padding(
                  padding: EdgeInsets.only(top: sectionIndex == 0 ? 0 : 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isCollapsed)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
                          child: Text(
                            section.title,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                            ),
                          ),
                        )
                      else if (sectionIndex > 0)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                          child: Divider(color: Color(0xFF1E293B), height: 1),
                        ),
                      ...section.items.map((item) {
                        final isSelected = item.matches(currentRoute);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: _SidebarTile(
                            item: item,
                            isSelected: isSelected,
                            isCollapsed: isCollapsed,
                            onTap: () {
                              if (currentRoute != item.route) {
                                Navigator.pushNamed(context, item.route);
                              }
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),

          // Bottom Collapse Toggle
          if (onToggleCollapse != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFF1E293B))),
              ),
              child: InkWell(
                onTap: onToggleCollapse,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  child: Row(
                    mainAxisAlignment: isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                    children: [
                      Icon(
                        isCollapsed ? Icons.chevron_right : Icons.chevron_left,
                        color: AdminColors.textMuted,
                        size: 20,
                      ),
                      if (!isCollapsed) ...[
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Collapse Sidebar',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AdminColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  final SidebarItemData item;
  final bool isSelected;
  final bool isCollapsed;
  final VoidCallback onTap;

  const _SidebarTile({
    required this.item,
    required this.isSelected,
    required this.isCollapsed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isSelected ? AdminColors.primary : Colors.transparent;
    final iconColor = isSelected ? Colors.white : const Color(0xFF94A3B8);
    final textColor = isSelected ? Colors.white : const Color(0xFFCBD5E1);

    final content = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: const Color(0xFF1E293B),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: 9,
            horizontal: isCollapsed ? 12 : 12,
          ),
          decoration: BoxDecoration(
            color: activeBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(item.icon, size: 19, color: iconColor),
              if (!isCollapsed) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (item.badgeCount != null && item.badgeCount! > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: item.badgeColor ?? AdminColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${item.badgeCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );

    if (isCollapsed) {
      return Tooltip(
        message: item.label,
        waitDuration: const Duration(milliseconds: 300),
        child: content,
      );
    }

    return content;
  }
}
