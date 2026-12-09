import '../core/utils/date_helper.dart';

/// A national holiday from the public holiday API.
class Holiday {
  const Holiday({
    required this.date,
    required this.name,
    this.isCollectiveLeave = false,
  });

  final DateTime date;
  final String name;

  /// Cuti bersama, not an official holiday.
  final bool isCollectiveLeave;

  /// Parses one item of https://dayoffapi.vercel.app/api
  factory Holiday.fromJson(Map<String, dynamic> json) {
    final date = DateHelper.parseLooseDate(json['tanggal'] as String?);
    if (date == null) {
      throw FormatException('Tanggal tidak valid: ${json['tanggal']}');
    }
    return Holiday(
      date: date,
      name: (json['keterangan'] as String? ?? 'Hari libur').trim(),
      isCollectiveLeave: json['is_cuti'] as bool? ?? false,
    );
  }

  int get daysFromToday => DateHelper.daysBetween(DateTime.now(), date);
}
