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

  /// Reads one item from GET /api/tasks.
  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: '${json['id'] ?? ''}',
        title: json['title'] as String? ?? '',
        deadline: DateTime.tryParse(json['deadline'] as String? ?? '')?.toLocal() ?? DateTime.now(),
        courseId: json['course_id'] == null ? null : '${json['course_id']}',
        courseName: json['course_name'] as String? ?? '',
        note: json['note'] as String? ?? '',
        priority: TaskPriority.fromName(json['priority'] as String?),
        isDone: json['is_done'] as bool? ?? false,
        steps: (json['steps'] as List<dynamic>? ?? [])
            .map((e) => TaskStep.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '')?.toLocal(),
      );

  /// Body for POST/PUT /api/tasks. The deadline goes out in UTC.
  Map<String, dynamic> toJson() => {
        'title': title,
        'course_id': courseId,
        'deadline': deadline.toUtc().toIso8601String(),
        'note': note,
        'priority': priority.name,
        'is_done': isDone,
        'steps': steps.map((s) => s.toMap()).toList(),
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

}
