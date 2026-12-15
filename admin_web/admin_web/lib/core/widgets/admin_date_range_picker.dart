import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';
import '../utils/date_formatters.dart';

class AdminDateRangePicker extends StatelessWidget {
  final DateTimeRange? selectedRange;
  final ValueChanged<DateTimeRange?> onRangeSelected;
  final String label;

  const AdminDateRangePicker({
    super.key,
    required this.selectedRange,
    required this.onRangeSelected,
    this.label = 'Date Range',
  });

  @override
  Widget build(BuildContext context) {
    String displayText = label;
    if (selectedRange != null) {
      displayText =
          '${DateFormatters.formatDate(selectedRange!.start)} - ${DateFormatters.formatDate(selectedRange!.end)}';
    }

    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2023),
          lastDate: DateTime(2028),
          initialDateRange: selectedRange ??
              DateTimeRange(
                start: now.subtract(const Duration(days: 30)),
                end: now,
              ),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: AdminColors.primary,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: AdminColors.textPrimary,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) {
          onRangeSelected(picked);
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AdminColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today, size: 16, color: AdminColors.textSecondary),
            const SizedBox(width: 8),
            Text(
              displayText,
              style: AdminTextStyles.bodySmall.copyWith(
                color: selectedRange != null ? AdminColors.textPrimary : AdminColors.textSecondary,
                fontWeight: selectedRange != null ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
            if (selectedRange != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => onRangeSelected(null),
                child: const Icon(Icons.close, size: 14, color: AdminColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
