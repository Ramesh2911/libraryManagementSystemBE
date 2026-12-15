import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/models/admin_user_model.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_confirmation_dialog.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/admin_management_provider.dart';

class AdminManagementScreen extends StatelessWidget {
  const AdminManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final adminProvider = Provider.of<AdminManagementProvider>(context);
    final admins = adminProvider.filteredAdmins;

    return AdminScaffold(
      currentRoute: AdminRouteNames.adminManagement,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Internal Admin Staff Directory',
            subtitle: 'Provision Super Admins, Operations Managers, Support Leads, and Compliance Auditors',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Admin Management'),
            ],
            actions: [
              ElevatedButton.icon(
                onPressed: () => _showCreateEditDialog(context, adminProvider),
                icon: const Icon(Icons.person_add_outlined, size: 16),
                label: const Text('Provision New Admin Staff'),
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search staff by name, email or role...',
              onChanged: (q) => adminProvider.setSearchQuery(q),
            ),
            filters: const [],
          ),

          const SizedBox(height: 16),

          // Table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('ADMIN IDENTIFIER & NAME')),
              DataColumn(label: Text('EMAIL')),
              DataColumn(label: Text('PHONE')),
              DataColumn(label: Text('ASSIGNED ROLE')),
              DataColumn(label: Text('CREATED ON')),
              DataColumn(label: Text('LAST LOGIN')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Admin Records',
              description: 'Try adjusting your search query.',
            ),
            rows: admins.map((a) {
              return DataRow(
                cells: [
                  DataCell(
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AdminColors.primaryLight,
                          child: Text(a.fullName[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(a.fullName, style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                            Text(a.id, style: AdminTextStyles.caption.copyWith(fontSize: 10, color: AdminColors.textMuted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  DataCell(Text(a.email, style: AdminTextStyles.bodySmall)),
                  DataCell(Text(a.phone, style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: a.roleDisplayName)),
                  DataCell(Text(DateFormatters.formatDate(a.createdAt), style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.timeAgo(a.lastLoginAt ?? DateTime.now()), style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: a.status == AdminStatus.active ? 'Active' : 'Suspended')),
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      onSelected: (action) async {
                        if (action == 'edit') {
                          _showCreateEditDialog(context, adminProvider, existing: a);
                        } else if (action == 'toggle_status') {
                          final isDeactivating = a.status == AdminStatus.active;
                          final res = await AdminConfirmationDialog.show(
                            context,
                            title: isDeactivating ? 'Deactivate Admin Account' : 'Re-activate Admin Account',
                            message: isDeactivating
                                ? 'Revoke login and platform management access for ${a.fullName}?'
                                : 'Restore platform access for ${a.fullName}?',
                            confirmLabel: isDeactivating ? 'Deactivate' : 'Reactivate',
                            isDestructive: isDeactivating,
                          );
                          if (res != null && res['confirmed'] == true) {
                            final r = await adminProvider.toggleAdminStatus(a.id);
                            if (context.mounted) {
                              if (r.success) {
                                DemoNotificationService.showSuccess(context, r.message);
                              } else {
                                DemoNotificationService.showError(context, r.message);
                              }
                            }
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit Profile & Role')]),
                        ),
                        if (a.id != 'ADM-001')
                          PopupMenuItem(
                            value: 'toggle_status',
                            child: Row(
                              children: [
                                Icon(
                                  a.status == AdminStatus.active ? Icons.person_off : Icons.person,
                                  size: 16,
                                  color: a.status == AdminStatus.active ? AdminColors.error : AdminColors.success,
                                ),
                                const SizedBox(width: 8),
                                Text(a.status == AdminStatus.active ? 'Deactivate Account' : 'Reactivate Account'),
                              ],
                            ),
                          ),
                      ],
                      child: const Icon(Icons.more_vert, size: 18, color: AdminColors.textSecondary),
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

  void _showCreateEditDialog(BuildContext context, AdminManagementProvider provider, {AdminUserModel? existing}) {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    AdminRole role = existing?.role ?? AdminRole.platformAdmin;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(existing == null ? 'Provision New Admin Staff' : 'Edit Admin Account', style: AdminTextStyles.h3),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Staff Full Name')),
                  const SizedBox(height: 12),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Admin Email (@libwork.in)')),
                  const SizedBox(height: 12),
                  TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Mobile Number')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<AdminRole>(
                    value: role,
                    items: const [
                      DropdownMenuItem(value: AdminRole.superAdmin, child: Text('Super Admin (Root)')),
                      DropdownMenuItem(value: AdminRole.platformAdmin, child: Text('Platform Admin (Operations)')),
                      DropdownMenuItem(value: AdminRole.supportLead, child: Text('Support Lead (Help Desk)')),
                      DropdownMenuItem(value: AdminRole.complianceAuditor, child: Text('Compliance Auditor (Read-Only)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => role = v);
                    },
                    decoration: const InputDecoration(labelText: 'Assigned Role Tier'),
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.isNotEmpty && emailCtrl.text.isNotEmpty) {
                    final admin = AdminUserModel(
                      id: existing?.id ?? 'ADM-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
                      fullName: nameCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                      role: role,
                      status: existing?.status ?? AdminStatus.active,
                      createdAt: existing?.createdAt ?? DateTime.now(),
                      lastLoginAt: existing?.lastLoginAt,
                    );
                    final r = await provider.saveAdmin(admin, isNew: existing == null);
                    Navigator.pop(ctx);
                    if (context.mounted) DemoNotificationService.showSuccess(context, r.message);
                  }
                },
                child: const Text('Save Staff Admin'),
              ),
            ],
          );
        },
      ),
    );
  }
}
