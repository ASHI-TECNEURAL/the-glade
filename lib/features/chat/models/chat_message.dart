import '../../../core/api_client.dart';

String field(Object? value) => value?.toString().trim() ?? '';
String speaker(Object? raw) {
  final data = jsonMap(raw);
  return field(data['name']).isNotEmpty
      ? field(data['name'])
      : field(data['displayName']).isNotEmpty
      ? field(data['displayName'])
      : 'Kipp';
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.isUser,
    this.text = '',
    this.turnId = '',
    this.source = 'Kipp',
    this.streaming = false,
    this.stopped = false,
    this.failed = false,
    this.metadata = const {},
  });
  final String id;
  final bool isUser;
  String text, turnId, source;
  bool streaming, stopped, failed;
  Map<String, dynamic> metadata;

  List<String> get suggestions =>
      (metadata['suggestions'] is List
              ? (metadata['suggestions'] as List).whereType<String>()
              : const <String>[])
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet()
          .take(3)
          .toList();
  Map<String, dynamic> get clarify => jsonMap(metadata['clarify']);
  Map<String, dynamic> get expression => jsonMap(metadata['expression']);
  bool get hasUnsupportedCards => [
    'planner',
    'actionCards',
    'maskQuestion',
    'designAsk',
  ].any((key) => metadata[key] != null && metadata[key].toString() != '[]');

  factory ChatMessage.history(Map<String, dynamic> data, int index) =>
      ChatMessage(
        id: field(data['id']).isNotEmpty ? field(data['id']) : 'history-$index',
        isUser: data['role'] == 'user',
        text: field(data['content']),
        turnId: field(
          data['turnId'] ?? jsonMap(data['traceSummary'])['turnId'],
        ),
        source: speaker(data['leadAlly']),
        stopped: data['interrupted'] == true,
        metadata: data,
      );
}

class HistoryPage {
  const HistoryPage(this.messages, this.hasMore, this.before);
  final List<ChatMessage> messages;
  final bool hasMore;
  final int? before;
}
