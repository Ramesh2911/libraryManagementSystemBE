import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_data_table.dart';
import '../../../core/widgets/admin_empty_state.dart';
import '../../../core/widgets/admin_filter_bar.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../../../core/widgets/admin_pagination.dart';
import '../../../core/widgets/admin_search_field.dart';
import '../../../core/widgets/admin_status_badge.dart';
import '../providers/admin_users_provider.dart';

class UsersListScreen extends StatelessWidget {
  const UsersListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final usersProvider = Provider.of<AdminUsersProvider>(context);
    final users = usersProvider.filteredUsers;

    return AdminScaffold(
      currentRoute: AdminRouteNames.users,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'User & Role Management',
            subtitle: 'Unified platform registry of Super Admins, Library Owners, Branch Coordinators, and Students',
            breadcrumbs: const [
              BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              BreadcrumbItem(label: 'Users & Roles'),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.roles),
                icon: const Icon(Icons.security, size: 16),
                label: const Text('Role Definitions'),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AdminRouteNames.permissions),
                icon: const Icon(Icons.grid_view_outlined, size: 16),
                label: const Text('Permission Matrix'),
              ),
            ],
          ),

          // Filters
          AdminFilterBar(
            searchField: AdminSearchField(
              hintText: 'Search user name, email, phone or user ID...',
              onChanged: (q) => usersProvider.setSearchQuery(q),
            ),
            hasActiveFilters: usersProvider.searchQuery.isNotEmpty ||
                usersProvider.selectedRole != 'All Roles' ||
                usersProvider.selectedStatus != 'All Statuses',
            onResetFilters: () => usersProvider.resetFilters(),
            filters: [
              AdminFilterDropdown<String>(
                label: 'Role',
                value: usersProvider.selectedRole,
                items: const [
                  DropdownMenuItem(value: 'All Roles', child: Text('All Roles')),
                  DropdownMenuItem(value: 'Super Admin', child: Text('Super Admin')),
                  DropdownMenuItem(value: 'Platform Admin', child: Text('Platform Admin')),
                  DropdownMenuItem(value: 'Owner', child: Text('Owner')),
                  DropdownMenuItem(value: 'Coordinator', child: Text('Coordinator')),
                  DropdownMenuItem(value: 'Student', child: Text('Student')),
                ],
                onChanged: (v) {
                  if (v != null) usersProvider.setRoleFilter(v);
                },
              ),
              AdminFilterDropdown<String>(
                label: 'Status',
                value: usersProvider.selectedStatus,
                items: const [
                  DropdownMenuItem(value: 'All Statuses', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                  DropdownMenuItem(value: 'Suspended', child: Text('Suspended')),
                ],
                onChanged: (v) {
                  if (v != null) usersProvider.setStatusFilter(v);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Data table
          AdminDataTableContainer(
            columns: const [
              DataColumn(label: Text('USER IDENTIFIER & NAME')),
              DataColumn(label: Text('EMAIL & CONTACT')),
              DataColumn(label: Text('ROLE')),
              DataColumn(label: Text('ORGANIZATION / BRANCH')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('REGISTRATION')),
              DataColumn(label: Text('LAST ACTIVE')),
              DataColumn(label: Text('ACTIONS')),
            ],
            emptyState: const AdminEmptyState(
              title: 'No Platform Users Found',
              description: 'Try adjusting role or status filters.',
            ),
            rows: users.map((u) {
              return DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () {
                        usersProvider.selectUser(u);
                        Navigator.pushNamed(context, AdminRouteNames.userDetails);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(u.name, style: AdminTextStyles.bodyMedium.copyWith(color: AdminColors.primary)),
                          Text(u.id, style: AdminTextStyles.caption.copyWith(color: AdminColors.textMuted, fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(u.email, style: AdminTextStyles.bodySmall),
                        Text(u.phone, style: AdminTextStyles.caption),
                      ],
                    ),
                  ),
                  DataCell(AdminStatusBadge(status: u.role)),
                  DataCell(Text(u.tenantOwnerName ?? '—', style: AdminTextStyles.caption)),
                  DataCell(AdminStatusBadge(status: u.status)),
                  DataCell(Text(DateFormatters.formatDate(u.registrationDate), style: AdminTextStyles.caption)),
                  DataCell(Text(DateFormatters.timeAgo(u.lastActive ?? DateTime.now()), style: AdminTextStyles.caption)),
                  DataCell(
                    IconButton(
                      icon: const Icon(Icons.chevron_right, size: 18),
                      tooltip: 'View User Details',
                      onPressed: () {
                        usersProvider.selectUser(u);
                        Navigator.pushNamed(context, AdminRouteNames.userDetails);
                      },
                    ),
                  ),
                ],
              );
            }).toList(),
            pagination: AdminPagination(
              totalItems: users.length,
              currentPage: usersProvider.currentPage,
              itemsPerPage: usersProvider.itemsPerPage,
              onPageChanged: (p) => usersProvider.setPage(p),
            ),
          ),
        ],
      ),
    );
  }
}
