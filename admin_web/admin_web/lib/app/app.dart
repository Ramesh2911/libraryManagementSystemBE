import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/admin_constants.dart';
import 'routes/admin_route_factory.dart';
import 'routes/admin_route_names.dart';
import 'theme/admin_theme.dart';
import '../features/auth/providers/admin_auth_provider.dart';
import '../features/dashboard/providers/admin_dashboard_provider.dart';
import '../features/owners/providers/owners_provider.dart';
import '../features/reading_rooms/providers/reading_rooms_provider.dart';
import '../features/users/providers/admin_users_provider.dart';
import '../features/subscriptions/providers/subscriptions_provider.dart';
import '../features/payments/providers/payments_provider.dart';
import '../features/invoices/providers/invoices_provider.dart';
import '../features/analytics/providers/analytics_provider.dart';
import '../features/support/providers/support_provider.dart';
import '../features/notifications/providers/notifications_provider.dart';
import '../features/exports/providers/data_exports_provider.dart';
import '../features/recovery/providers/recovery_provider.dart';
import '../features/support_mode/providers/support_mode_provider.dart';
import '../features/audit_logs/providers/audit_logs_provider.dart';
import '../features/backup_system/providers/backup_system_provider.dart';
import '../features/app_settings/providers/app_settings_provider.dart';
import '../features/admin_management/providers/admin_management_provider.dart';

class LibworkAdminApp extends StatelessWidget {
  const LibworkAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AdminAuthProvider()),
        ChangeNotifierProvider(create: (_) => AdminDashboardProvider()),
        ChangeNotifierProvider(create: (_) => OwnersProvider()),
        ChangeNotifierProvider(create: (_) => ReadingRoomsProvider()),
        ChangeNotifierProvider(create: (_) => AdminUsersProvider()),
        ChangeNotifierProvider(create: (_) => SubscriptionsProvider()),
        ChangeNotifierProvider(create: (_) => PaymentsProvider()),
        ChangeNotifierProvider(create: (_) => InvoicesProvider()),
        ChangeNotifierProvider(create: (_) => AnalyticsProvider()),
        ChangeNotifierProvider(create: (_) => SupportProvider()),
        ChangeNotifierProvider(create: (_) => NotificationsProvider()),
        ChangeNotifierProvider(create: (_) => DataExportsProvider()),
        ChangeNotifierProvider(create: (_) => RecoveryProvider()),
        ChangeNotifierProvider(create: (_) => SupportModeProvider()),
        ChangeNotifierProvider(create: (_) => AuditLogsProvider()),
        ChangeNotifierProvider(create: (_) => BackupSystemProvider()),
        ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
        ChangeNotifierProvider(create: (_) => AdminManagementProvider()),
      ],
      child: MaterialApp(
        title: AdminConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AdminTheme.lightTheme,
        navigatorKey: NavigationService.navigatorKey,
        initialRoute: AdminRouteNames.dashboard,
        onGenerateRoute: AdminRouteFactory.onGenerateRoute,
      ),
    );
  }
}
