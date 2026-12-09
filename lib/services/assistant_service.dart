import '../config/api_config.dart';
import '../models/chat_message.dart';
import '../models/course.dart';
import '../models/task.dart';
import '../models/task_step.dart';
import 'api_client.dart';

/// Study assistant endpoints on the Laravel API. The server holds the AI key
/// and calls GripHub Router; the app only sends its login token.
class AssistantService {
  AssistantService(this._api);

  final ApiClient _api;

  Future<String> chat({
    required List<ChatMessage> history,
    required List<Course> courses,
    required List<Task> openTasks,
  }) async {
    final body = await _api.post(
      '/api/assistant/chat',
      {
        'messages': history.where((m) => !m.isError).map((m) => m.toJson()).toList(),
        'context': {
          'today': DateTime.now().toIso8601String().substring(0, 10),
          'courses': courses.map((c) => c.toAssistantJson()).toList(),
          'tasks': openTasks.map((t) => t.toAssistantJson()).toList(),
        },
      },
      ApiConfig.assistantTimeout,
    ) as Map<String, dynamic>;
    return body['reply'] as String? ?? '';
  }

  Future<List<TaskStep>> breakdown(Task task) async {
    final body = await _api.post(
      '/api/assistant/breakdown',
      {
        'task': {
          'title': task.title,
          'course': task.courseName,
          'deadline': task.deadlineLabel,
          'note': task.note,
        },
      },
      ApiConfig.assistantTimeout,
    ) as Map<String, dynamic>;
    return (body['steps'] as List<dynamic>? ?? [])
        .map((e) => TaskStep.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
