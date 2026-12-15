import 'package:flutter/material.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';

class OccupancyIndicatorCard extends StatelessWidget {
  final int totalSeats;
  final int occupiedSeats;
  final int vacantSeats;

  const OccupancyIndicatorCard({
    super.key,
    required this.totalSeats,
    required this.occupiedSeats,
    required this.vacantSeats,
  });

  @override
  Widget build(BuildContext context) {
    final rate = totalSeats == 0 ? 0.0 : (occupiedSeats / totalSeats);
    final percentage = (rate * 100).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: Text(
                'Network Seat Occupancy',
                style: AdminTextStyles.h3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AdminColors.primaryLight,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '$percentage%',
                style: AdminTextStyles.caption.copyWith(
                  color: AdminColors.primaryDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: rate,
            minHeight: 12,
            backgroundColor: AdminColors.surfaceVariant,
            valueColor: const AlwaysStoppedAnimation<Color>(AdminColors.primary),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Expanded(child: _statRow('Total Seats', '$totalSeats', AdminColors.textPrimary)),
            Expanded(child: _statRow('Occupied', '$occupiedSeats', AdminColors.primary)),
            Expanded(child: _statRow('Vacant', '$vacantSeats', AdminColors.success)),
          ],
        ),
      ],
    );
  }

  Widget _statRow(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: AdminTextStyles.h2.copyWith(color: color, fontSize: 18)),
        const SizedBox(height: 2),
        Text(label, style: AdminTextStyles.caption, overflow: TextOverflow.ellipsis),
      ],
    );
  }
}
