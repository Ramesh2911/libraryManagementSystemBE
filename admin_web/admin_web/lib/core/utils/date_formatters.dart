import 'package:intl/intl.dart';

class DateFormatters {
  static final DateFormat _shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _timeOnly = DateFormat('hh:mm a');
  static final DateFormat _isoDate = DateFormat('yyyy-MM-dd');

  static String formatDate(DateTime? date) {
    if (date == null) return '—';
    return _shortDate.format(date);
  }

  static String formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '—';
    return _dateTime.format(dateTime);
  }

  static String formatTime(DateTime? dateTime) {
    if (dateTime == null) return '—';
    return _timeOnly.format(dateTime);
  }

  static String formatIsoDate(DateTime date) {
    return _isoDate.format(date);
  }

  static String timeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return _shortDate.format(date);
    }
  }
}
