import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../app/theme/admin_colors.dart';
import '../../app/theme/admin_text_styles.dart';

class AdminDataTableContainer extends StatelessWidget {
  final List<DataColumn> columns;
  final List<DataRow> rows;
  final bool isLoading;
  final Widget? emptyState;
  final Widget? pagination;
  final double minWidth;

  const AdminDataTableContainer({
    super.key,
    required this.columns,
    required this.rows,
    this.isLoading = false,
    this.emptyState,
    this.pagination,
    this.minWidth = 960,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AdminColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AdminColors.border),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(strokeWidth: 2.5),
            SizedBox(height: 12),
            Text('Loading records...', style: AdminTextStyles.bodySmall),
          ],
        ),
      );
    }

    if (rows.isEmpty && emptyState != null) {
      return Container(
        decoration: BoxDecoration(
          color: AdminColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AdminColors.border),
        ),
        child: emptyState!,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final effectiveMinWidth = math.max(minWidth, constraints.maxWidth);
              return Scrollbar(
                thumbVisibility: constraints.maxWidth < minWidth,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: effectiveMinWidth),
                    child: DataTable(
                      headingRowHeight: 50,
                      dataRowMinHeight: 68,
                      dataRowMaxHeight: 84,
                      headingRowColor: WidgetStateProperty.all(
                        AdminColors.surfaceVariant,
                      ),
                      dataRowColor: WidgetStateProperty.resolveWith<Color?>((
                        states,
                      ) {
                        if (states.contains(WidgetState.hovered)) {
                          return AdminColors.surfaceVariant.withValues(
                            alpha: 0.55,
                          );
                        }
                        return null;
                      }),
                      headingTextStyle: AdminTextStyles.tableHeader,
                      dataTextStyle: AdminTextStyles.tableCell,
                      horizontalMargin: 16,
                      columnSpacing: 20,
                      dividerThickness: 1,
                      showBottomBorder: true,
                      columns: columns,
                      rows: rows,
                    ),
                  ),
                ),
              );
            },
          ),
          if (pagination != null) pagination!,
        ],
      ),
    );
  }
}
