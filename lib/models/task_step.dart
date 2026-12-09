/// A checklist step inside a task, usually drafted by the assistant.
class TaskStep {
  const TaskStep({required this.title, this.minutes = 0, this.done = false});

  final String title;
  final int minutes;
  final bool done;

  factory TaskStep.fromJson(Map<String, dynamic> json) => TaskStep(
        title: json['title'] as String? ?? '',
        minutes: (json['minutes'] as num?)?.toInt() ?? 0,
        done: json['done'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'minutes': minutes,
        'done': done,
      };

  TaskStep copyWith({bool? done}) =>
      TaskStep(title: title, minutes: minutes, done: done ?? this.done);
}
