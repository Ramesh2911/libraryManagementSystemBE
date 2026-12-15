import 'package:flutter/material.dart';
import 'admin_route_names.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/auth/screens/session_expired_screen.dart';
import '../../features/auth/screens/admin_profile_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/owners/screens/owners_list_screen.dart';
import '../../features/owners/screens/owner_details_screen.dart';
import '../../features/owners/screens/owner_sub_screens.dart';
import '../../features/reading_rooms/screens/reading_rooms_list_screen.dart';
import '../../features/reading_rooms/screens/reading_room_details_screen.dart';
import '../../features/reading_rooms/screens/reading_room_sub_screens.dart';
import '../../features/users/screens/users_list_screen.dart';
import '../../features/users/screens/user_sub_screens.dart';
import '../../features/subscriptions/screens/subscriptions_list_screen.dart';
import '../../features/subscriptions/screens/subscription_sub_screens.dart';
import '../../features/payments/screens/payments_list_screen.dart';
import '../../features/payments/screens/payment_sub_screens.dart';
import '../../features/invoices/screens/invoices_list_screen.dart';
import '../../features/invoices/screens/invoice_preview_screen.dart';
import '../../features/analytics/screens/saas_analytics_screen.dart';
import '../../features/support/screens/support_center_screen.dart';
import '../../features/support/screens/support_ticket_details_screen.dart';
import '../../features/notifications/screens/notifications_list_screen.dart';
import '../../features/notifications/screens/create_announcement_screen.dart';
import '../../features/exports/screens/data_exports_screen.dart';
import '../../features/exports/screens/create_export_screen.dart';
import '../../features/recovery/screens/deleted_data_screen.dart';
import '../../features/recovery/screens/deleted_record_details_screen.dart';
import '../../features/support_mode/screens/support_mode_entry_screen.dart';
import '../../features/support_mode/screens/support_mode_owner_dashboard.dart';
import '../../features/audit_logs/screens/audit_logs_screen.dart';
import '../../features/audit_logs/screens/audit_log_details_screen.dart';
import '../../features/backup_system/screens/backup_system_screen.dart';
import '../../features/backup_system/screens/restore_workflow_screen.dart';
import '../../features/app_settings/screens/app_settings_screen.dart';
import '../../features/admin_management/screens/admin_management_screen.dart';

class AdminRouteFactory {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    Widget page;

    switch (settings.name) {
      // Auth
      case AdminRouteNames.login:
        page = const LoginScreen();
        break;
      case AdminRouteNames.forgotPassword:
        page = const ForgotPasswordScreen();
        break;
      case AdminRouteNames.resetPassword:
        page = const ResetPasswordScreen();
        break;
      case AdminRouteNames.sessionExpired:
        page = const SessionExpiredScreen();
        break;
      case AdminRouteNames.accessDenied:
        page = const AccessDeniedScreen();
        break;
      case AdminRouteNames.profile:
        page = const AdminProfileScreen();
        break;

      // Dashboard
      case AdminRouteNames.dashboard:
        page = const DashboardScreen();
        break;

      // Owners
      case AdminRouteNames.owners:
        page = const OwnersListScreen();
        break;
      case AdminRouteNames.ownerDetails:
        page = const OwnerDetailsScreen();
        break;
      case AdminRouteNames.ownerSubscriptionHistory:
        page = const OwnerSubscriptionHistoryScreen();
        break;
      case AdminRouteNames.ownerPaymentHistory:
        page = const OwnerPaymentHistoryScreen();
        break;
      case AdminRouteNames.ownerActivity:
        page = const OwnerActivityScreen();
        break;

      // Reading Rooms
      case AdminRouteNames.readingRooms:
        page = const ReadingRoomsListScreen();
        break;
      case AdminRouteNames.readingRoomDetails:
        page = const ReadingRoomDetailsScreen();
        break;
      case AdminRouteNames.readingRoomOccupancy:
        page = const ReadingRoomOccupancyScreen();
        break;
      case AdminRouteNames.readingRoomCoordinators:
        page = const ReadingRoomCoordinatorsScreen();
        break;

      // Users & Roles
      case AdminRouteNames.users:
        page = const UsersListScreen();
        break;
      case AdminRouteNames.userDetails:
        page = const UserDetailsScreen();
        break;
      case AdminRouteNames.roles:
        page = const RoleManagementScreen();
        break;
      case AdminRouteNames.permissions:
        page = const PermissionMatrixScreen();
        break;

      // Subscriptions
      case AdminRouteNames.subscriptions:
        page = const SubscriptionsListScreen();
        break;
      case AdminRouteNames.subscriptionDetails:
        page = const SubscriptionDetailsScreen();
        break;
      case AdminRouteNames.subscriptionPlans:
        page = const SubscriptionPlansScreen();
        break;
      case AdminRouteNames.subscriptionPlanCreateEdit:
        page = const CreateEditPlanScreen();
        break;
      case AdminRouteNames.subscriptionCoupons:
        page = const SubscriptionCouponsScreen();
        break;

      // Payments
      case AdminRouteNames.payments:
        page = const PaymentsListScreen();
        break;
      case AdminRouteNames.paymentDetails:
        page = const PaymentDetailsScreen();
        break;
      case AdminRouteNames.revenueOverview:
        page = const RevenueOverviewScreen();
        break;

      // Invoices
      case AdminRouteNames.invoices:
        page = const InvoicesListScreen();
        break;
      case AdminRouteNames.invoiceDetails:
      case AdminRouteNames.invoicePreview:
        page = const InvoicePreviewScreen();
        break;

      // Analytics
      case AdminRouteNames.analytics:
      case AdminRouteNames.growthAnalytics:
      case AdminRouteNames.subscriptionAnalytics:
      case AdminRouteNames.usageAnalytics:
        page = const SaaSAnalyticsScreen();
        break;
      case AdminRouteNames.revenueAnalytics:
        page = const RevenueOverviewScreen();
        break;

      // Support
      case AdminRouteNames.support:
        page = const SupportCenterScreen();
        break;
      case AdminRouteNames.supportTicketDetails:
        page = const SupportTicketDetailsScreen();
        break;

      // Notifications
      case AdminRouteNames.notifications:
        page = const NotificationsListScreen();
        break;
      case AdminRouteNames.createAnnouncement:
        page = const CreateAnnouncementScreen();
        break;
      case AdminRouteNames.announcementDetails:
        page = const AnnouncementDetailsScreen();
        break;

      // Data Exports
      case AdminRouteNames.dataExports:
        page = const DataExportsScreen();
        break;
      case AdminRouteNames.createExport:
        page = const CreateExportScreen();
        break;
      case AdminRouteNames.exportJobDetails:
        page = const ExportJobDetailsScreen();
        break;

      // Recovery
      case AdminRouteNames.deletedData:
        page = const DeletedDataScreen();
        break;
      case AdminRouteNames.deletedRecordDetails:
        page = const DeletedRecordDetailsScreen();
        break;

      // Support Mode
      case AdminRouteNames.supportMode:
        page = const SupportModeEntryScreen();
        break;
      case AdminRouteNames.supportModeDashboard:
        page = const SupportModeOwnerDashboard();
        break;

      // Audit Logs
      case AdminRouteNames.auditLogs:
        page = const AuditLogsScreen();
        break;
      case AdminRouteNames.auditLogDetails:
        page = const AuditLogDetailsScreen();
        break;

      // Backup & System
      case AdminRouteNames.backupSystem:
      case AdminRouteNames.backupHistory:
      case AdminRouteNames.systemHealth:
        page = const BackupSystemScreen();
        break;
      case AdminRouteNames.restoreWorkflow:
        page = const RestoreWorkflowScreen();
        break;

      // App Settings
      case AdminRouteNames.appSettings:
      case AdminRouteNames.maintenanceSettings:
      case AdminRouteNames.featureFlags:
      case AdminRouteNames.versionManagement:
        page = const AppSettingsScreen();
        break;

      // Admin Management
      case AdminRouteNames.adminManagement:
      case AdminRouteNames.adminDetails:
      case AdminRouteNames.editAdminPermissions:
      case AdminRouteNames.adminSessions:
        page = const AdminManagementScreen();
        break;

      default:
        page = Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.explore_off_outlined, size: 48, color: Colors.grey),
                const SizedBox(height: 16),
                Text('Route Not Found: ${settings.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pushReplacementNamed(
                    NavigationService.navigatorKey.currentContext!,
                    AdminRouteNames.dashboard,
                  ),
                  child: const Text('Back to Dashboard'),
                ),
              ],
            ),
          ),
        );
    }

    return PageRouteBuilder(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 190),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.012, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}
