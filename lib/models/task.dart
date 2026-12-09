import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/date_helper.dart';
import 'task_step.dart';

enum TaskPriority {
  low('Rendah'),
  medium('Sedang'),
  high('Tinggi');

  const TaskPriority(this.label);
  final String label;

  static TaskPriority fromName(String? name) => TaskPriority.values.firstWhere(
        (p) => p.name == name,
        orElse: () => TaskPriority.medium,
      );
}

/// A course assignment with a deadline.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.deadline,
    this.courseId,
    this.courseName = '',
    this.note = '',
    this.priority = TaskPriority.medium,
    this.isDone = false,
    this.steps = const [],
    this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime deadline;
  final String? courseId;
  final String courseName;
  final String note;
  final TaskPriority priority;
  final bool isDone;
  final List<TaskStep> steps;
  final DateTime? updatedAt;

  bool get isOverdue => !isDone && deadline.isBefore(DateTime.now());
  String get deadlineLabel => DateHelper.deadlineLabel(deadline);
  int get doneSteps => steps.where((s) => s.done).length;

  /// Reads a Firestore document (deadline stored as Timestamp).
  factory Task.fromFirestore(String id, Map<String, dynamic> map) => Task(
        id: id,
        title: map['title'] as String? ?? '',
        deadline: _readDate(map['deadline']) ?? DateTime.now(),
        courseId: map['courseId'] as String?,
        courseName: map['courseName'] as String? ?? '',
        note: map['note'] as String? ?? '',
        priority: TaskPriority.fromName(map['priority'] as String?),
        isDone: map['isDone'] as bool? ?? false,
        steps: (map['steps'] as List<dynamic>? ?? [])
            .map((e) => TaskStep.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        updatedAt: _readDate(map['updatedAt']),
      );

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'deadline': Timestamp.fromDate(deadline),
        'courseId': courseId,
        'courseName': courseName,
        'note': note,
        'priority': priority.name,
        'isDone': isDone,
        'steps': steps.map((s) => s.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// Shape sent to the assistant as context.
  Map<String, dynamic> toAssistantJson() => {
        'title': title,
        'course': courseName,
        'deadline': DateHelper.dateTime(deadline),
        'priority': priority.label,
      };

  Task copyWith({
    String? id,
    String? title,
    DateTime? deadline,
    String? courseId,
    String? courseName,
    String? note,
    TaskPriority? priority,
    bool? isDone,
    List<TaskStep>? steps,
  }) =>
      Task(
        id: id ?? this.id,
        title: title ?? this.title,
        deadline: deadline ?? this.deadline,
        courseId: courseId ?? this.courseId,
        courseName: courseName ?? this.courseName,
        note: note ?? this.note,
        priority: priority ?? this.priority,
        isDone: isDone ?? this.isDone,
        steps: steps ?? this.steps,
        updatedAt: updatedAt,
      );

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
