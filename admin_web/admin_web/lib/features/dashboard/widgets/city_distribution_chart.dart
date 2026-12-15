import 'package:flutter/material.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';

class CityDistributionChart extends StatelessWidget {
  const CityDistributionChart({super.key});

  @override
  Widget build(BuildContext context) {
    final cityData = [
      {'city': 'Kota', 'rooms': 4, 'pct': 0.35, 'color': AdminColors.primary},
      {'city': 'Pune', 'rooms': 3, 'pct': 0.25, 'color': AdminColors.secondary},
      {'city': 'Hyderabad', 'rooms': 2, 'pct': 0.18, 'color': AdminColors.purple},
      {'city': 'Bengaluru', 'rooms': 1, 'pct': 0.10, 'color': AdminColors.teal},
      {'city': 'Delhi NCR', 'rooms': 1, 'pct': 0.06, 'color': AdminColors.warning},
      {'city': 'Indore', 'rooms': 1, 'pct': 0.06, 'color': AdminColors.error},
    ];

    return Column(
      children: cityData.map((item) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: Row(
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  item['city'] as String,
                  style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.w600, color: AdminColors.textPrimary),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: item['pct'] as double,
                    minHeight: 8,
                    backgroundColor: AdminColors.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(item['color'] as Color),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 48,
                child: Text(
                  '${item['rooms']} rms',
                  textAlign: TextAlign.end,
                  style: AdminTextStyles.caption.copyWith(color: AdminColors.textSecondary),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
