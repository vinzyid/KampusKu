enum ChatRole { user, assistant }

/// One bubble in the assistant conversation.
class ChatMessage {
  const ChatMessage({required this.role, required this.text, this.isError = false});

  final ChatRole role;
  final String text;
  final bool isError;

  Map<String, dynamic> toJson() => {'role': role.name, 'content': text};
}
