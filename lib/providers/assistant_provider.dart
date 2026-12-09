import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../models/course.dart';
import '../models/task.dart';
import '../services/api_client.dart';
import '../services/assistant_service.dart';

/// Conversation with the study assistant, kept while the app is open.
class AssistantProvider extends ChangeNotifier {
  AssistantProvider(this._service);

  final AssistantService _service;

  final List<ChatMessage> _messages = [];
  bool thinking = false;

  String? _uid;

  List<ChatMessage> get messages => List.unmodifiable(_messages);

  /// A new account starts with an empty conversation.
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _messages.clear();
  }

  Future<void> send(
    String text, {
    required List<Course> courses,
    required List<Task> openTasks,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || thinking) return;

    _messages.add(ChatMessage(role: ChatRole.user, text: trimmed));
    thinking = true;
    notifyListeners();

    try {
      final reply = await _service.chat(
        history: _recentHistory(),
        courses: courses,
        openTasks: openTasks,
      );
      _messages.add(ChatMessage(role: ChatRole.assistant, text: reply));
    } on ApiException catch (e) {
      _messages.add(ChatMessage(role: ChatRole.assistant, text: e.message, isError: true));
    } catch (e) {
      _messages.add(const ChatMessage(
        role: ChatRole.assistant,
        text: 'Terjadi kesalahan. Coba lagi.',
        isError: true,
      ));
    } finally {
      thinking = false;
      notifyListeners();
    }
  }

  void clear() {
    _messages.clear();
    notifyListeners();
  }

  /// Last turns only, starting with a user message, to keep requests small.
  List<ChatMessage> _recentHistory() {
    final valid = _messages.where((m) => !m.isError).toList();
    var start = valid.length > 12 ? valid.length - 12 : 0;
    while (start < valid.length && valid[start].role != ChatRole.user) {
      start++;
    }
    return valid.sublist(start);
  }
}
