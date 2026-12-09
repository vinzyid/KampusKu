import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/chat_message.dart';
import '../models/course.dart';
import '../models/task.dart';
import '../models/task_step.dart';
import 'auth_service.dart';

/// Talks to the KampusKu Laravel backend, which calls Claude on our behalf.
/// The app sends a Firebase ID token; the AI key never leaves the server.
class AssistantService {
  AssistantService(this._auth, this._baseUrl, {http.Client? client})
      : _client = client ?? http.Client();

  final AuthService _auth;
  final String Function() _baseUrl;
  final http.Client _client;

  Future<String> chat({
    required List<ChatMessage> history,
    required List<Course> courses,
    required List<Task> openTasks,
  }) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final body = await _post('/api/assistant/chat', {
      'messages': history.where((m) => !m.isError).map((m) => m.toJson()).toList(),
      'context': {
        'today': today,
        'courses': courses.map((c) => c.toAssistantJson()).toList(),
        'tasks': openTasks.map((t) => t.toAssistantJson()).toList(),
      },
    });
    return body['reply'] as String? ?? '';
  }

  Future<List<TaskStep>> breakdown(Task task) async {
    final body = await _post('/api/assistant/breakdown', {
      'task': {
        'title': task.title,
        'course': task.courseName,
        'deadline': task.deadlineLabel,
        'note': task.note,
      },
    });
    return (body['steps'] as List<dynamic>? ?? [])
        .map((e) => TaskStep.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> payload) async {
    final token = await _auth.idToken();
    if (token == null) throw const AssistantException('Silakan masuk dulu');

    try {
      final response = await _client
          .post(
            Uri.parse('${_baseUrl()}$path'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
          )
          .timeout(ApiConfig.assistantTimeout);

      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      throw AssistantException(
        decoded['message'] as String? ?? 'Server membalas ${response.statusCode}',
      );
    } on TimeoutException {
      throw const AssistantException('Asisten terlalu lama menjawab, coba lagi');
    } on SocketException {
      throw const AssistantException(
        'Server asisten tidak terjangkau. Cek alamat server di Pengaturan.',
      );
    } on FormatException {
      throw const AssistantException('Balasan server tidak bisa dibaca');
    }
  }
}

class AssistantException implements Exception {
  const AssistantException(this.message);
  final String message;

  @override
  String toString() => message;
}
