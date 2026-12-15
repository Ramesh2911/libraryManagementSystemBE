class AdminFormatters {
  static String formatNumber(num value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return value.toString();
  }

  static String formatPercentage(double percent, {int decimals = 1}) {
    return '${percent.toStringAsFixed(decimals)}%';
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  static String maskSensitive(String value, {int visibleEnd = 4}) {
    if (value.length <= visibleEnd) return value;
    final maskedPart = '*' * (value.length - visibleEnd);
    final visiblePart = value.substring(value.length - visibleEnd);
    return '$maskedPart$visiblePart';
  }
}
