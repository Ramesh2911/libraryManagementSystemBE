class AdminRouteNames {
  // Auth
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String sessionExpired = '/session-expired';
  static const String accessDenied = '/access-denied';
  static const String profile = '/profile';

  // Core Sections
  static const String dashboard = '/';
  
  // Module 3: Owners
  static const String owners = '/owners';
  static const String ownerDetails = '/owners/details';
  static const String ownerSubscriptionHistory = '/owners/subscriptions';
  static const String ownerPaymentHistory = '/owners/payments';
  static const String ownerActivity = '/owners/activity';

  // Module 4: Reading Rooms
  static const String readingRooms = '/reading-rooms';
  static const String readingRoomDetails = '/reading-rooms/details';
  static const String readingRoomOccupancy = '/reading-rooms/occupancy';
  static const String readingRoomCoordinators = '/reading-rooms/coordinators';

  // Module 5: Users & Roles
  static const String users = '/users';
  static const String userDetails = '/users/details';
  static const String roles = '/users/roles';
  static const String permissions = '/users/permissions';

  // Module 6: Subscriptions
  static const String subscriptions = '/subscriptions';
  static const String subscriptionDetails = '/subscriptions/details';
  static const String subscriptionPlans = '/subscriptions/plans';
  static const String subscriptionPlanCreateEdit = '/subscriptions/plans/edit';
  static const String subscriptionCoupons = '/subscriptions/coupons';

  // Module 7: Payments & Revenue
  static const String payments = '/payments';
  static const String paymentDetails = '/payments/details';
  static const String revenueOverview = '/payments/revenue';

  // Module 8: Invoices
  static const String invoices = '/invoices';
  static const String invoiceDetails = '/invoices/details';
  static const String invoicePreview = '/invoices/preview';

  // Module 9: SaaS Analytics
  static const String analytics = '/analytics';
  static const String growthAnalytics = '/analytics/growth';
  static const String revenueAnalytics = '/analytics/revenue';
  static const String subscriptionAnalytics = '/analytics/subscriptions';
  static const String usageAnalytics = '/analytics/usage';

  // Module 10: Support
  static const String support = '/support';
  static const String supportTicketDetails = '/support/ticket';
  static const String supportConversation = '/support/conversation';

  // Module 11: Notifications
  static const String notifications = '/notifications';
  static const String createAnnouncement = '/notifications/create';
  static const String announcementDetails = '/notifications/details';

  // Module 12: Data Exports
  static const String dataExports = '/data-exports';
  static const String createExport = '/data-exports/create';
  static const String exportJobDetails = '/data-exports/details';

  // Module 13: Recovery & Deleted Data
  static const String deletedData = '/recovery';
  static const String deletedRecordDetails = '/recovery/details';

  // Module 14: Support Mode (View as Owner)
  static const String supportMode = '/support-mode';
  static const String supportModeDashboard = '/support-mode/dashboard';

  // Module 15: Security & Audit Logs
  static const String auditLogs = '/audit-logs';
  static const String auditLogDetails = '/audit-logs/details';
  static const String securityEvents = '/security-events';

  // Module 16: Backup & System
  static const String backupSystem = '/backup-system';
  static const String backupHistory = '/backup-system/history';
  static const String systemHealth = '/system-health';
  static const String restoreWorkflow = '/backup-system/restore';

  // Module 17: App Settings
  static const String appSettings = '/app-settings';
  static const String maintenanceSettings = '/app-settings/maintenance';
  static const String featureFlags = '/app-settings/feature-flags';
  static const String versionManagement = '/app-settings/versions';

  // Module 18: Admin Management
  static const String adminManagement = '/admin-management';
  static const String createAdmin = '/admin-management/create';
  static const String adminDetails = '/admin-management/details';
  static const String editAdminPermissions = '/admin-management/permissions';
  static const String adminSessions = '/admin-management/sessions';
}
