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

  /// Reads one item from GET /api/courses.
  factory Course.fromJson(Map<String, dynamic> json) => Course(
        id: '${json['id'] ?? ''}',
        name: json['name'] as String? ?? '',
        lecturer: json['lecturer'] as String? ?? '',
        room: json['room'] as String? ?? '',
        day: (json['day'] as num?)?.toInt() ?? 1,
        startTime: json['start_time'] as String? ?? '07:00',
        endTime: json['end_time'] as String? ?? '08:40',
        credits: (json['credits'] as num?)?.toInt() ?? 2,
        colorIndex: (json['color_index'] as num?)?.toInt() ?? 0,
      );

  /// Body for POST/PUT /api/courses.
  Map<String, dynamic> toJson() => {
        'name': name,
        'lecturer': lecturer,
        'room': room,
        'day': day,
        'start_time': startTime,
        'end_time': endTime,
        'credits': credits,
        'color_index': colorIndex,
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
