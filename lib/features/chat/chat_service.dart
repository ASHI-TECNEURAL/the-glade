import 'dart:async';
import 'dart:convert';

import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:http/http.dart' as http;

import '../../core/api_client.dart';
import '../../core/app_config.dart';
import '../auth/session_controller.dart';
import 'models/chat_message.dart';

class ChatService {
  ChatService(this.config, this.token, this.user);
  final AppConfig config;
  final String token;
  final SessionUser user;
  final _api = const ApiClient();

  Future<String> resolveKipp() async {
    try {
      final data = await _api.json(
        'GET',
        '${config.agentsUrl}/api/agents/ally',
        token: token,
      );
      if (_isKipp(data)) return field(data['id']);
    } on ApiException catch (e) {
      if (e.status != 404) rethrow;
    }
    final catalog = await _api.json(
      'GET',
      '${config.agentsUrl}/api/agents/public',
      token: token,
    );
    final agents = catalog['agents'];
    final matches = agents is List
        ? agents.whereType<Map>().map(jsonMap).where(_isKipp).toList()
        : <Map<String, dynamic>>[];
    if (matches.length == 1) return field(matches.single['id']);
    throw const ApiException(
      'Kipp is not available yet. Please retry shortly.',
    );
  }

  bool _isKipp(Map<String, dynamic> data) =>
      field(data['id']).isNotEmpty &&
      (data['isAlly'] ?? data['is_ally']) == true &&
      (data['allyKind'] ?? data['ally_kind']) == null &&
      (data['isDunaAgent'] ?? data['is_duna_agent']) != true &&
      field(data['status']).toUpperCase() != 'ARCHIVED';

  Future<HistoryPage> history(String agentId, {int? before}) async {
    Map<String, dynamic> data;
    try {
      data = await _api.json(
        'GET',
        '${config.agentsUrl}/api/conversations/'
            '${Uri.encodeComponent(agentId)}/${Uri.encodeComponent(user.wallet)}/messages'
            '?limit=40${before == null ? '' : '&before=$before'}',
        token: token,
      );
    } on ApiException catch (e) {
      if (e.status == 404) return const HistoryPage([], false, null);
      rethrow;
    }
    if (data['messages'] is! List) {
      throw const ApiException(
        'Could not read your conversation. Please retry.',
      );
    }
    final raw = data['messages'] as List;
    final start = before != null
        ? before - raw.length
        : (data['nextBefore'] as num?)?.toInt() ?? 0;
    return HistoryPage(
      [
        for (var i = 0; i < raw.length; i++)
          if (raw[i] is Map) ChatMessage.history(jsonMap(raw[i]), start + i),
      ],
      data['hasMore'] == true,
      (data['nextBefore'] as num?)?.toInt(),
    );
  }

  ChatConnection send(
    String agentId,
    String message,
    String turnId, {
    Map<String, dynamic>? reply,
  }) => ChatConnection(
    url: '${config.agentsUrl}/api/chatmessages/stream',
    token: token,
    body: {
      'presenceId': agentId,
      'message': message,
      'userWallet': user.wallet,
      if (user.id.isNotEmpty) 'userId': user.id,
      'clientTurnId': turnId,
      'where': {'screen': 'chat'},
      'reply': ?reply,
    },
  );

  ChatConnection resume(String turnId, int seq) => ChatConnection(
    url:
        '${config.agentsUrl}/api/trace/turn/${Uri.encodeComponent(turnId)}/stream?fromSeq=$seq',
    token: token,
  );

  Future<void> cancel(String turnId) async {
    final data = await _api.json(
      'POST',
      '${config.agentsUrl}/api/chatmessages/turns/'
          '${Uri.encodeComponent(turnId)}/cancel',
      token: token,
      body: {'discard': false},
    );
    if (data['cancelled'] != true) {
      throw const ApiException('Could not confirm Stop. Please try again.');
    }
  }
}

/// One cancellable HTTP connection. Only explicit user Stop cancels server work.
class ChatConnection {
  ChatConnection({required this.url, required this.token, this.body});
  final String url, token;
  final Map<String, dynamic>? body;
  final _client = http.Client();
  bool accepted = false, _closed = false;

  void close() {
    _closed = true;
    _client.close();
  }

  Stream<Map<String, dynamic>> events() async* {
    try {
      final request =
          http.Request(body == null ? 'GET' : 'POST', Uri.parse(url))
            ..headers.addAll({
              'Authorization': 'Bearer $token',
              'Accept': 'text/event-stream',
            });
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        try {
          final zone = await FlutterTimezone.getLocalTimezone().timeout(
            const Duration(seconds: 3),
          );
          if (zone.isNotEmpty) request.headers['X-Timezone'] = zone;
        } catch (_) {
          /* The server has a timezone fallback. */
        }
        request.body = jsonEncode(body);
      }
      if (_closed) return;
      final response = await _client
          .send(request)
          .timeout(const Duration(minutes: 5));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final text = await response.stream.bytesToString().timeout(
          const Duration(seconds: 30),
        );
        throw ApiException.response(response.statusCode, text);
      }
      accepted = true;
      final lines = response.stream
          .timeout(const Duration(seconds: 75))
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      var eventName = '';
      final parts = <String>[];
      Map<String, dynamic>? record() {
        final raw = parts.join('\n').trim();
        if (raw.isEmpty || raw == '[DONE]') return null;
        try {
          final data = jsonDecode(raw);
          if (data is! Map) return null;
          return {
            if (eventName.isNotEmpty) 'event': eventName,
            ...jsonMap(data),
          };
        } on FormatException {
          return null;
        }
      }

      await for (final line in lines) {
        if (_closed) return;
        if (line.startsWith(':')) continue;
        if (line.isEmpty) {
          final data = record();
          if (data != null) yield data;
          eventName = '';
          parts.clear();
        } else if (line.startsWith('event:')) {
          eventName = line.substring(6).trim();
        } else if (line.startsWith('data:')) {
          parts.add(line.substring(5).trimLeft());
        }
      }
      final remaining = record();
      if (remaining != null) yield remaining;
    } finally {
      close();
    }
  }
}
