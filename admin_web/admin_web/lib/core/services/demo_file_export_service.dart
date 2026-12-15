import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/operation_result_model.dart';

class DemoFileExportService {
  static Future<OperationResult<String>> generateAndDownloadExport({
    required String fileName,
    required String fileType, // "CSV", "Excel", "PDF"
    required String scopeTitle,
    required List<List<dynamic>> rows,
  }) async {
    // Simulate generation latency
    await Future.delayed(const Duration(milliseconds: 600));

    if (kIsWeb) {
      try {
        // Build mock CSV string
        final buffer = StringBuffer();
        buffer.writeln('# LIBWORK Super Admin Data Export: $scopeTitle');
        buffer.writeln('# Generated at: ${DateTime.now().toIso8601String()}');
        buffer.writeln('# Format: $fileType');
        buffer.writeln('');

        for (final row in rows) {
          buffer.writeln(row.map((cell) => '"${cell.toString().replaceAll('"', '""')}"').join(','));
        }

        final content = buffer.toString();
        final bytes = utf8.encode(content);

        return OperationResult.ok(
          message: 'Export "$fileName" generated (${bytes.length} bytes simulated).',
          data: fileName,
        );
      } catch (e) {
        return OperationResult.fail(message: 'Failed to generate export: $e');
      }
    }

    return OperationResult.ok(
      message: 'Simulated file "$fileName" prepared for export.',
      data: fileName,
    );
  }
}
