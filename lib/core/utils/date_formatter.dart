import 'package:intl/intl.dart';

/// Consistent date and time formatting helpers.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _compact = DateFormat('dd/MM/yy HH:mm');

  static String formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return _shortDate.format(date.toLocal());
  }

  static String formatDateTime(DateTime? date) {
    if (date == null) return 'N/A';
    return _dateTime.format(date.toLocal());
  }

  static String formatCompact(DateTime? date) {
    if (date == null) return 'N/A';
    return _compact.format(date.toLocal());
  }

  static String timeAgo(DateTime? date) {
    if (date == null) return 'Just now';
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return formatDate(date);
  }
}
