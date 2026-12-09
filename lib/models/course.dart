import '../core/utils/date_helper.dart';

/// One weekly class meeting (mata kuliah) in the schedule.
class Course {
  const Course({
    required this.id,
    required this.name,
    required this.lecturer,
    required this.room,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.credits = 2,
    this.colorIndex = 0,
  });

  final String id;
  final String name;
  final String lecturer;
  final String room;

  /// 1 = Senin ... 7 = Minggu (same as DateTime.weekday).
  final int day;
  final String startTime; // "07:30"
  final String endTime;
  final int credits;
  final int colorIndex;

  int get startMinutes => DateHelper.minutesOf(startTime);
  int get endMinutes => DateHelper.minutesOf(endTime);
  String get dayName => DateHelper.dayName(day);

  /// Reads a Firestore document from users/{uid}/courses.
  factory Course.fromMap(String id, Map<String, dynamic> map) => Course(
        id: id,
        name: map['name'] as String? ?? '',
        lecturer: map['lecturer'] as String? ?? '',
        room: map['room'] as String? ?? '',
        day: (map['day'] as num?)?.toInt() ?? 1,
        startTime: map['startTime'] as String? ?? '07:00',
        endTime: map['endTime'] as String? ?? '08:40',
        credits: (map['credits'] as num?)?.toInt() ?? 2,
        colorIndex: (map['colorIndex'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'lecturer': lecturer,
        'room': room,
        'day': day,
        'startTime': startTime,
        'endTime': endTime,
        'credits': credits,
        'colorIndex': colorIndex,
      };

  /// Shape sent to the assistant as context.
  Map<String, dynamic> toAssistantJson() => {
        'name': name,
        'day': dayName,
        'start': startTime,
        'end': endTime,
        'room': room,
      };

  Course copyWith({
    String? id,
    String? name,
    String? lecturer,
    String? room,
    int? day,
    String? startTime,
    String? endTime,
    int? credits,
    int? colorIndex,
  }) =>
      Course(
        id: id ?? this.id,
        name: name ?? this.name,
        lecturer: lecturer ?? this.lecturer,
        room: room ?? this.room,
        day: day ?? this.day,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        credits: credits ?? this.credits,
        colorIndex: colorIndex ?? this.colorIndex,
      );
}
