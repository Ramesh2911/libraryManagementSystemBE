import 'package:flutter/material.dart';
import '../../../shared/demo/demo_seed_data.dart';
import '../../../shared/models/dashboard_metrics_model.dart';

class AnalyticsProvider extends ChangeNotifier {
  final DemoSeedData _seedData = DemoSeedData.instance;

  String _selectedPeriod = 'Last 30 Days';
  String _selectedCity = 'All Cities';

  String get selectedPeriod => _selectedPeriod;
  String get selectedCity => _selectedCity;
  DashboardMetricsModel get metrics => _seedData.getDashboardMetrics();

  void setPeriod(String p) {
    _selectedPeriod = p;
    notifyListeners();
  }

  void setCity(String c) {
    _selectedCity = c;
    notifyListeners();
  }
}
