class FeatureFlagModel {
  final String key;
  final String title;
  final String description;
  final bool isEnabled;
  final String category; // "Core", "Beta", "Integrations"

  const FeatureFlagModel({
    required this.key,
    required this.title,
    required this.description,
    required this.isEnabled,
    required this.category,
  });

  FeatureFlagModel copyWith({
    String? key,
    String? title,
    String? description,
    bool? isEnabled,
    String? category,
  }) {
    return FeatureFlagModel(
      key: key ?? this.key,
      title: title ?? this.title,
      description: description ?? this.description,
      isEnabled: isEnabled ?? this.isEnabled,
      category: category ?? this.category,
    );
  }
}

class AppSettingsModel {
  final bool isMaintenanceMode;
  final String maintenanceNotice;
  final bool allowNewRegistrations;
  final bool allowFreeTrial;
  final int defaultTrialDays;
  final bool razorpayGatewayActive;
  final bool upiPaymentActive;
  final String minStudentAppVersion;
  final String currentStudentAppVersion;
  final bool forceStudentAppUpdate;
  final String minOwnerAppVersion;
  final String currentOwnerAppVersion;
  final bool forceOwnerAppUpdate;
  final String platformBrandName;
  final String supportEmail;
  final String supportPhone;
  final String portalFooterCopyright;

  const AppSettingsModel({
    this.isMaintenanceMode = false,
    this.maintenanceNotice = 'Platform is undergoing routine database maintenance. Will return shortly.',
    this.allowNewRegistrations = true,
    this.allowFreeTrial = true,
    this.defaultTrialDays = 14,
    this.razorpayGatewayActive = true,
    this.upiPaymentActive = true,
    this.minStudentAppVersion = '1.8.0',
    this.currentStudentAppVersion = '2.1.0',
    this.forceStudentAppUpdate = false,
    this.minOwnerAppVersion = '1.9.2',
    this.currentOwnerAppVersion = '2.2.0',
    this.forceOwnerAppUpdate = false,
    this.platformBrandName = 'LIBWORK SaaS Platform',
    this.supportEmail = 'admin-support@libwork.in',
    this.supportPhone = '+91 98765 43210',
    this.portalFooterCopyright = '© 2026 LIBWORK Systems India Pvt Ltd. All rights reserved.',
  });

  AppSettingsModel copyWith({
    bool? isMaintenanceMode,
    String? maintenanceNotice,
    bool? allowNewRegistrations,
    bool? allowFreeTrial,
    int? defaultTrialDays,
    bool? razorpayGatewayActive,
    bool? upiPaymentActive,
    String? minStudentAppVersion,
    String? currentStudentAppVersion,
    bool? forceStudentAppUpdate,
    String? minOwnerAppVersion,
    String? currentOwnerAppVersion,
    bool? forceOwnerAppUpdate,
    String? platformBrandName,
    String? supportEmail,
    String? supportPhone,
    String? portalFooterCopyright,
  }) {
    return AppSettingsModel(
      isMaintenanceMode: isMaintenanceMode ?? this.isMaintenanceMode,
      maintenanceNotice: maintenanceNotice ?? this.maintenanceNotice,
      allowNewRegistrations: allowNewRegistrations ?? this.allowNewRegistrations,
      allowFreeTrial: allowFreeTrial ?? this.allowFreeTrial,
      defaultTrialDays: defaultTrialDays ?? this.defaultTrialDays,
      razorpayGatewayActive: razorpayGatewayActive ?? this.razorpayGatewayActive,
      upiPaymentActive: upiPaymentActive ?? this.upiPaymentActive,
      minStudentAppVersion: minStudentAppVersion ?? this.minStudentAppVersion,
      currentStudentAppVersion: currentStudentAppVersion ?? this.currentStudentAppVersion,
      forceStudentAppUpdate: forceStudentAppUpdate ?? this.forceStudentAppUpdate,
      minOwnerAppVersion: minOwnerAppVersion ?? this.minOwnerAppVersion,
      currentOwnerAppVersion: currentOwnerAppVersion ?? this.currentOwnerAppVersion,
      forceOwnerAppUpdate: forceOwnerAppUpdate ?? this.forceOwnerAppUpdate,
      platformBrandName: platformBrandName ?? this.platformBrandName,
      supportEmail: supportEmail ?? this.supportEmail,
      supportPhone: supportPhone ?? this.supportPhone,
      portalFooterCopyright: portalFooterCopyright ?? this.portalFooterCopyright,
    );
  }
}
