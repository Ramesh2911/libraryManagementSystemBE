import 'package:flutter/material.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/models/operation_result_model.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/app_settings_model.dart';

class AppSettingsProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  AppSettingsModel get settings => _seedData.appSettings;
  List<FeatureFlagModel> get featureFlags => _seedData.featureFlags;

  Future<OperationResult<void>> updateSettings(AppSettingsModel newSettings) async {
    final old = _seedData.appSettings;
    _seedData.appSettings = newSettings;

    _seedData.recordAudit(
      actionType: AuditActionType.systemConfigChange,
      actionDescription: 'Updated global application settings (Maintenance: ${newSettings.isMaintenanceMode}, Reg: ${newSettings.allowNewRegistrations})',
      targetRecord: 'AppSettings',
      severity: newSettings.isMaintenanceMode ? AuditSeverity.warning : AuditSeverity.info,
      beforeValues: {'maintenance': old.isMaintenanceMode, 'allowReg': old.allowNewRegistrations},
      afterValues: {'maintenance': newSettings.isMaintenanceMode, 'allowReg': newSettings.allowNewRegistrations},
    );

    notifyListeners();
    return OperationResult.ok(message: 'Global settings updated successfully (Simulated).');
  }

  void toggleFeatureFlag(String key, bool isEnabled) {
    final index = _seedData.featureFlags.indexWhere((f) => f.key == key);
    if (index != -1) {
      final flag = _seedData.featureFlags[index];
      _seedData.featureFlags[index] = flag.copyWith(isEnabled: isEnabled);

      _seedData.recordAudit(
        actionType: AuditActionType.systemConfigChange,
        actionDescription: 'Feature flag "${flag.title}" set to $isEnabled',
        targetRecord: key,
      );

      notifyListeners();
    }
  }
}
