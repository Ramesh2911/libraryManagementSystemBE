import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';

class RevenueTrendChart extends StatelessWidget {
  const RevenueTrendChart({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.8,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 20000,
            getDrawingHorizontalLine: (value) => FlLine(
              color: AdminColors.border,
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 45,
                interval: 20000,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '₹${(value / 1000).toInt()}k',
                    style: AdminTextStyles.caption.copyWith(fontSize: 10),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  const months = ['May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct'];
                  final index = value.toInt();
                  if (index >= 0 && index < months.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(months[index], style: AdminTextStyles.caption),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          minX: 0,
          maxX: 5,
          minY: 0,
          maxY: 80000,
          lineBarsData: [
            LineChartBarData(
              spots: const [
                FlSpot(0, 24000),
                FlSpot(1, 31000),
                FlSpot(2, 42000),
                FlSpot(3, 49500),
                FlSpot(4, 62000),
                FlSpot(5, 74340),
              ],
              isCurved: true,
              color: AdminColors.primary,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AdminColors.primary.withOpacity(0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
