import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';

class SubscriptionPieChart extends StatefulWidget {
  final int activeCount;
  final int trialCount;
  final int expiringCount;
  final int suspendedCount;

  const SubscriptionPieChart({
    super.key,
    required this.activeCount,
    required this.trialCount,
    required this.expiringCount,
    required this.suspendedCount,
  });

  @override
  State<SubscriptionPieChart> createState() => _SubscriptionPieChartState();
}

class _SubscriptionPieChartState extends State<SubscriptionPieChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: AspectRatio(
            aspectRatio: 1.2,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(
                  touchCallback: (FlTouchEvent event, pieTouchResponse) {
                    setState(() {
                      if (!event.isInterestedForInteractions ||
                          pieTouchResponse == null ||
                          pieTouchResponse.touchedSection == null) {
                        _touchedIndex = -1;
                        return;
                      }
                      _touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                    });
                  },
                ),
                borderData: FlBorderData(show: false),
                sectionsSpace: 3,
                centerSpaceRadius: 36,
                sections: [
                  PieChartSectionData(
                    color: AdminColors.success,
                    value: widget.activeCount.toDouble(),
                    title: '${widget.activeCount}',
                    radius: _touchedIndex == 0 ? 38 : 32,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  PieChartSectionData(
                    color: AdminColors.info,
                    value: widget.trialCount.toDouble(),
                    title: '${widget.trialCount}',
                    radius: _touchedIndex == 1 ? 38 : 32,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  PieChartSectionData(
                    color: AdminColors.warning,
                    value: widget.expiringCount.toDouble(),
                    title: '${widget.expiringCount}',
                    radius: _touchedIndex == 2 ? 38 : 32,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  PieChartSectionData(
                    color: AdminColors.error,
                    value: widget.suspendedCount.toDouble(),
                    title: '${widget.suspendedCount}',
                    radius: _touchedIndex == 3 ? 38 : 32,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LegendItem(color: AdminColors.success, label: 'Active', count: widget.activeCount),
              const SizedBox(height: 8),
              _LegendItem(color: AdminColors.info, label: 'Trial', count: widget.trialCount),
              const SizedBox(height: 8),
              _LegendItem(color: AdminColors.warning, label: 'Expiring', count: widget.expiringCount),
              const SizedBox(height: 8),
              _LegendItem(color: AdminColors.error, label: 'Suspended', count: widget.suspendedCount),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int count;

  const _LegendItem({required this.color, required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: AdminTextStyles.caption.copyWith(color: AdminColors.textPrimary),
          ),
        ),
        Text(
          '$count',
          style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
