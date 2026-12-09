import 'package:intl/intl.dart';

/// Date and time helpers kept apart from the widgets that use them.
class DateHelper {
  DateHelper._();

  static const dayNames = <int, String>{
    1: 'Senin',
    2: 'Selasa',
    3: 'Rabu',
    4: 'Kamis',
    5: 'Jumat',
    6: 'Sabtu',
    7: 'Minggu',
  };

  static String dayName(int weekday) => dayNames[weekday] ?? '-';

  /// "Rabu, 9 Desember"
  static String longDate(DateTime d) =>
      '${dayName(d.weekday)}, ${DateFormat('d MMMM', 'id_ID').format(d)}';

  /// "9 Des 2026"
  static String shortDate(DateTime d) =>
      DateFormat('d MMM yyyy', 'id_ID').format(d);

  /// "9 Des, 23.59"
  static String dateTime(DateTime d) =>
      DateFormat('d MMM, HH.mm', 'id_ID').format(d);

  static String monthYear(DateTime d) =>
      DateFormat('MMMM yyyy', 'id_ID').format(d);

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static int daysBetween(DateTime from, DateTime to) =>
      dateOnly(to).difference(dateOnly(from)).inDays;

  /// Human label for a deadline relative to now.
  static String deadlineLabel(DateTime deadline, {DateTime? now}) {
    final current = now ?? DateTime.now();
    if (deadline.isBefore(current)) {
      final late = daysBetween(deadline, current);
      return late == 0 ? 'Lewat hari ini' : 'Terlambat $late hari';
    }
    final days = daysBetween(current, deadline);
    if (days == 0) {
      final hours = deadline.difference(current).inHours;
      return hours <= 1 ? 'Kurang dari 1 jam' : '$hours jam lagi';
    }
    if (days == 1) return 'Besok';
    return '$days hari lagi';
  }

  /// "07:30" -> minutes since midnight, used to sort classes.
  static int minutesOf(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return 0;
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  static String formatTime(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Accepts "2026-01-1" as well as "2026-01-01".
  static DateTime? parseLooseDate(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(raw);
    if (match == null) return null;
    return DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }
}
