import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_detail_panel.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_section_card.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/admin_users_provider.dart';

class UserDetailsScreen extends StatelessWidget {
  const UserDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final usersProvider = Provider.of<AdminUsersProvider>(context);
    final user = usersProvider.selectedUser ?? usersProvider.allPlatformUsers.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.userDetails,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: user.name,
            subtitle: '${user.role} • ${user.id} • ${user.tenantOwnerName ?? ""}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Users & Roles', route: AdminRouteNames.users),
              BreadcrumbItem(label: user.name),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () {
                  DemoNotificationService.showInfo(context, 'Reset verification link dispatched to ${user.email}.');
                },
                icon: const Icon(Icons.lock_reset, size: 16),
                label: const Text('Reset Passcode'),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.permissions),
                icon: const Icon(Icons.shield_outlined, size: 16),
                label: const Text('Inspect Role Permissions'),
              ),
            ],
          ),
          AdminDetailPanel(
            title: 'User Profile & Identity Details',
            items: [
              DetailFieldItem(label: 'User ID', value: user.id),
              DetailFieldItem(label: 'Full Name', value: user.name),
              DetailFieldItem(label: 'Email Address', value: user.email),
              DetailFieldItem(label: 'Mobile Number', value: user.phone),
              DetailFieldItem(label: 'Platform Role', value: user.role, customValue: AdminStatusBadge(status: user.role)),
              DetailFieldItem(label: 'Account Status', value: user.status, customValue: AdminStatusBadge(status: user.status)),
              DetailFieldItem(label: 'Organization / Branch', value: user.tenantOwnerName ?? 'Platform Central'),
              DetailFieldItem(label: 'Registered On', value: DateFormatters.formatDateTime(user.registrationDate)),
              DetailFieldItem(label: 'Last Recorded Activity', value: DateFormatters.timeAgo(user.lastActive ?? DateTime.now())),
            ],
          ),
        ],
      ),
    );
  }
}

class RoleManagementScreen extends StatelessWidget {
  const RoleManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final usersProvider = Provider.of<AdminUsersProvider>(context);
    final roles = usersProvider.roles;

    return AdminScaffold(
      currentRoute: AdminRouteNames.roles,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Role Definitions',
            subtitle: 'Configured platform access tiers and administrative boundaries',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Users & Roles', route: AdminRouteNames.users),
              BreadcrumbItem(label: 'Role Definitions'),
            ],
            actions: [
              ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.permissions),
                icon: const Icon(Icons.grid_on, size: 16),
                label: const Text('Open Permission Matrix'),
              ),
            ],
          ),
          ...roles.map((r) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: AdminSectionCard(
                title: r.roleName,
                subtitle: r.roleDescription,
                trailing: Chip(
                  label: Text('${r.modules.length} Modules Assigned', style: AdminTextStyles.caption),
                  backgroundColor: AdminColors.primaryLight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Enabled Capabilities:', style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: r.modules.where((m) => m.canView).map((m) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AdminColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AdminColors.border),
                          ),
                          child: Text(
                            '${m.moduleName} (${[
                              if (m.canView) 'View',
                              if (m.canCreate) 'Create',
                              if (m.canEdit) 'Edit',
                              if (m.canDelete) 'Delete',
                              if (m.canApprove) 'Approve',
                            ].join('/')})',
                            style: AdminTextStyles.caption.copyWith(color: AdminColors.textPrimary),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class PermissionMatrixScreen extends StatefulWidget {
  const PermissionMatrixScreen({super.key});

  @override
  State<PermissionMatrixScreen> createState() => _PermissionMatrixScreenState();
}

class _PermissionMatrixScreenState extends State<PermissionMatrixScreen> {
  String _selectedRoleId = 'role-super-admin';

  @override
  Widget build(BuildContext context) {
    final usersProvider = Provider.of<AdminUsersProvider>(context);
    final roles = usersProvider.roles;
    final activeRole = roles.firstWhere((r) => r.roleId == _selectedRoleId, orElse: () => roles.first);

    return AdminScaffold(
      currentRoute: AdminRouteNames.permissions,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Platform Permission Matrix',
            subtitle: 'Fine-grained module access controls: View, Create, Edit, Delete, Export, and Approve',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Users & Roles', route: AdminRouteNames.users),
              BreadcrumbItem(label: 'Permission Matrix'),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () {
                  DemoNotificationService.showSuccess(context, 'Role permissions matrix persisted (Simulated).');
                },
                icon: const Icon(Icons.save_outlined, size: 16),
                label: const Text('Save Permission Changes'),
              ),
            ],
          ),

          // Role Selector Tabs
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AdminColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdminColors.border),
            ),
            child: Wrap(
              spacing: 8,
              children: roles.map((r) {
                final isSelected = r.roleId == _selectedRoleId;
                return ChoiceChip(
                  label: Text(r.roleName),
                  selected: isSelected,
                  selectedColor: AdminColors.primary,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AdminColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedRoleId = r.roleId);
                  },
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),

          // Permission Matrix Table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('SYSTEM MODULE')),
              DataColumn(label: Text('DESCRIPTION')),
              DataColumn(label: Text('VIEW')),
              DataColumn(label: Text('CREATE')),
              DataColumn(label: Text('EDIT')),
              DataColumn(label: Text('DELETE')),
              DataColumn(label: Text('EXPORT')),
              DataColumn(label: Text('APPROVE')),
            ],
            rows: activeRole.modules.map<DataRow>((m) {
              return DataRow(
                cells: [
                  DataCell(Text(m.moduleName, style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600))),
                  DataCell(Text(m.description, style: AdminTextStyles.caption)),
                  DataCell(
                    Checkbox(
                      value: m.canView,
                      onChanged: (v) {
                        usersProvider.updatePermissionModule(activeRole.roleId, m.moduleId, canView: v);
                      },
                    ),
                  ),
                  DataCell(
                    Checkbox(
                      value: m.canCreate,
                      onChanged: (v) {
                        usersProvider.updatePermissionModule(activeRole.roleId, m.moduleId, canCreate: v);
                      },
                    ),
                  ),
                  DataCell(
                    Checkbox(
                      value: m.canEdit,
                      onChanged: (v) {
                        usersProvider.updatePermissionModule(activeRole.roleId, m.moduleId, canEdit: v);
                      },
                    ),
                  ),
                  DataCell(
                    Checkbox(
                      value: m.canDelete,
                      onChanged: (v) {
                        usersProvider.updatePermissionModule(activeRole.roleId, m.moduleId, canDelete: v);
                      },
                    ),
                  ),
                  DataCell(
                    Checkbox(
                      value: m.canExport,
                      onChanged: (v) {
                        usersProvider.updatePermissionModule(activeRole.roleId, m.moduleId, canExport: v);
                      },
                    ),
                  ),
                  DataCell(
                    Checkbox(
                      value: m.canApprove,
                      onChanged: (v) {
                        usersProvider.updatePermissionModule(activeRole.roleId, m.moduleId, canApprove: v);
                      },
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
