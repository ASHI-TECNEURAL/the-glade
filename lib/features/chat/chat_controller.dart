import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import 'chat_service.dart';
import 'models/chat_message.dart';

class ChatController extends ChangeNotifier {
  ChatController(this.service, {required this.onUnauthorized});
  final ChatService service;
  final VoidCallback onUnauthorized;
  final draft = TextEditingController();
  final messages = <ChatMessage>[];
  String? agentId, error;
  String status = '', _turnId = '', _sentText = '';
  bool loading = true, busy = false, stopping = false, loadingOlder = false;
  bool hasMore = false, _disposed = false, _recoveryPending = false;
  int? before;
  int _operation = 0, _seq = 0;
  ChatConnection? _connection;
  ChatMessage? _answer;
  bool get canStop => (busy || _recoveryPending) && !loading;
  bool get canSend =>
      !loading &&
      !busy &&
      !_recoveryPending &&
      agentId != null &&
      service.user.wallet.isNotEmpty;
  ChatMessage? get latestAnswer => messages.where((m) => !m.isUser).lastOrNull;
  // Keep the prompt and its following answer together, including while the
  // newest answer is streaming. Never pair a new prompt with an older reply.
  ({ChatMessage? prompt, ChatMessage? response}) get latestExchange {
    final index = messages.lastIndexWhere((message) => message.isUser);
    if (index < 0) return (prompt: null, response: null);
    return (
      prompt: messages[index],
      response: messages
          .skip(index + 1)
          .where((message) => !message.isUser)
          .firstOrNull,
    );
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  bool _current(int op) => !_disposed && op == _operation;

  Future<void> initialize() async {
    if (busy || loadingOlder || stopping || _disposed) return;
    final op = ++_operation;
    loading = true;
    error = null;
    _changed();
    try {
      if (service.user.wallet.isEmpty) {
        throw const ApiException(
          'Your account has no wallet identifier. Please complete your account setup in Kiduna.',
        );
      }
      agentId ??= await service.resolveKipp();
      if (!_current(op)) return;
      final page = await service.history(agentId!);
      if (!_current(op)) return;
      messages
        ..clear()
        ..addAll(page.messages);
      hasMore = page.hasMore;
      before = page.before;
      if (_recoveryPending) {
        final saved = page.messages
            .where((m) => !m.isUser && m.turnId == _turnId)
            .lastOrNull;
        _recoveryPending = saved == null;
        if (_recoveryPending) {
          error = 'This response is not in history yet. Refresh again or press Stop before sending another message.';
        } else {
          _answer = saved;
        }
      }
    } catch (e) {
      if (_current(op)) _failure(e);
    } finally {
      if (_current(op)) {
        loading = false;
        _changed();
      }
    }
  }

  Future<void> loadOlder() async {
    if (busy ||
        loading ||
        loadingOlder ||
        !hasMore ||
        before == null ||
        agentId == null) {
      return;
    }
    final op = _operation;
    loadingOlder = true;
    _changed();
    try {
      final page = await service.history(agentId!, before: before);
      if (!_current(op)) return;
      final ids = messages.map((m) => m.id).toSet();
      messages.insertAll(0, page.messages.where((m) => !ids.contains(m.id)));
      hasMore = page.hasMore;
      before = page.before;
    } catch (e) {
      if (_current(op)) _failure(e);
    } finally {
      if (!_disposed) {
        loadingOlder = false;
        _changed();
      }
    }
  }

  Future<void> send({String? text, Map<String, dynamic>? reply}) async {
    final line = (text ?? draft.text).trim();
    if (!canSend || loadingOlder || line.isEmpty) return;
    final question = latestAnswer?.clarify ?? const <String, dynamic>{};
    if (reply == null && field(question['decisionId']).isNotEmpty) {
      var value = 'free';
      final options = question['options'];
      if (options is List) {
        for (final raw in options.whereType<Map>()) {
          if (field(raw['label']).toLowerCase() == line.toLowerCase()) {
            value = field(raw['id'] ?? raw['value'])
                .replaceFirst(RegExp(r'^route:'), '');
            break;
          }
        }
      }
      reply = {'decisionId': question['decisionId'], 'value': value};
    }
    final op = ++_operation;
    try {
      // Web bitwise shifts are 32-bit: `1 << 32` is zero there.
      // Use a literal so nextInt receives a positive bound on every platform.
      _turnId =
          'glade-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(0x100000000)}';
    } catch (_) {
      error = 'Could not prepare your message. Please try again.';
      _changed();
      return;
    }
    _sentText = line;
    _seq = 0;
    error = null;
    busy = true;
    stopping = false;
    status = 'Connecting to Kipp…';
    messages.add(ChatMessage(id: '$_turnId-user', isUser: true, text: line));
    final answer = ChatMessage(
      id: '$_turnId-assistant',
      isUser: false,
      streaming: true,
      turnId: _turnId,
    );
    _answer = answer;
    messages.add(answer);
    if (text == null) draft.clear();
    _changed();
    ChatConnection? connection;
    Timer? deadline;
    var complete = false;
    try {
      connection = service.send(agentId!, line, _turnId, reply: reply);
      _connection = connection;
      deadline = Timer(const Duration(minutes: 10), connection.close);
      await for (final event in connection.events()) {
        if (!_current(op)) return;
        if (_handle(event, answer)) {
          complete = true;
          break;
        }
      }
      if (!complete && _current(op)) {
        throw const ApiException(
          'The response connection ended before completion.',
        );
      }
    } catch (e) {
      if (!_current(op)) return;
      if (e is ApiException && e.unauthorized) {
        _failure(e);
      } else if (connection?.accepted == true) {
        await _recover(op, answer);
      } else {
        answer.failed = true;
        if (draft.text.isEmpty) draft.text = line;
        if (e is ApiException &&
            e.status == 404 &&
            e.message.toLowerCase().contains('presence agent not found')) {
          agentId = null;
        }
        // Transport errors before headers do not prove the server rejected the turn.
        _recoveryPending = connection != null && e is! ApiException;
        _failure(e);
      }
    } finally {
      deadline?.cancel();
      connection?.close();
      if (_current(op)) {
        busy = false;
        stopping = false;
        answer.streaming = false;
        status = '';
        _changed();
      }
    }
  }

  bool _handle(
    Map<String, dynamic> data,
    ChatMessage answer, {
    bool recovering = false,
  }) {
    final id = field(data['requestId'] ?? data['turnId']);
    if (id.isNotEmpty) {
      _turnId = id;
      answer.turnId = id;
    }
    if (data['seq'] is num) _seq = max(_seq, (data['seq'] as num).toInt());
    switch (data['event']) {
      case 'end':
        if (recovering) return true;
      case 'start':
        status = 'Kipp is working…';
      case 'route':
        answer.source = speaker(data['lead']);
      case 'reroute':
        status = 'Finding the right help…';
      case 'progress':
      case 'trace':
        final message = field(data['message']);
        if (message.isNotEmpty) status = message;
      case 'trace_summary':
        answer.metadata = {...answer.metadata, 'traceSummary': data};
      case 'token':
        if (!recovering) answer.text += data['token']?.toString() ?? '';
        status = 'Replying…';
      case 'clarify':
        answer.metadata = {...answer.metadata, 'clarify': data};
      case 'done':
        final full = data['fullResponse']?.toString() ?? '';
        if (recovering && full.isEmpty) return true;
        if (full.isNotEmpty) answer.text = full;
        answer.metadata = {...answer.metadata, ...data};
        if (data['leadAlly'] is Map) answer.source = speaker(data['leadAlly']);
        if (answer.text.isEmpty) {
          answer.text = field(answer.clarify['question']);
          if (answer.text.isEmpty && !answer.hasUnsupportedCards) {
            answer.text = 'No text reply was returned.';
          }
        }
        answer.streaming = false;
        _changed();
        return true;
      case 'error':
        answer.failed = true;
        if (draft.text.isEmpty) draft.text = _sentText;
        _failure(
          ApiException(
            field(data['message']).isNotEmpty
                ? field(data['message'])
                : 'Kipp could not finish this response.',
            status: (data['statusCode'] as num?)?.toInt(),
            code: field(data['code']),
          ),
        );
        _changed();
        return true;
    }
    _changed();
    return false;
  }

  Future<void> _recover(int op, ChatMessage answer) async {
    status = 'Reconnecting to this response…';
    _changed();
    final connection = service.resume(_turnId, _seq);
    _connection = connection;
    // Bound recovery even when the server keeps sending heartbeats indefinitely.
    final deadline = Timer(const Duration(minutes: 2), connection.close);
    try {
      await for (final event in connection.events()) {
        if (!_current(op)) return;
        if (_handle(event, answer, recovering: true)) break;
      }
      if (!_current(op)) return;
      if (!answer.failed) {
        final page = await service.history(agentId!);
        if (!_current(op)) return;
        final saved = page.messages
            .where((m) => !m.isUser && m.turnId == answer.turnId)
            .lastOrNull;
        if (saved != null) {
          answer.text = saved.text;
          answer.metadata = saved.metadata;
          answer.source = saved.source;
          answer.stopped = saved.stopped;
        } else if (answer.metadata['event'] != 'done') {
          throw const ApiException(
            'The connection was interrupted. Refresh history before sending again; Kipp may still be working.',
          );
        }
      }
    } catch (e) {
      if (_current(op)) {
        _recoveryPending = true;
        answer.failed = true;
        _failure(e);
      }
    } finally {
      deadline.cancel();
      connection.close();
    }
  }

  Future<void> stop() async {
    if ((!busy && !_recoveryPending) || stopping || _turnId.isEmpty) return;
    final op = _operation;
    stopping = true;
    _changed();
    try {
      await service.cancel(_turnId);
      if (!_current(op)) return;
      if (!busy && !_recoveryPending) {
        stopping = false;
        _changed();
        return;
      }
      ++_operation;
      _connection?.close();
      _answer
        ?..streaming = false
        ..stopped = true
        ..failed = false;
      busy = false;
      stopping = false;
      status = '';
      _recoveryPending = false;
      error = null;
    } catch (e) {
      if (_current(op)) {
        stopping = false;
        _failure(e);
      }
    }
    _changed();
  }

  void _failure(Object e) {
    if (e is ApiException && e.unauthorized) {
      if (draft.text.isEmpty && _sentText.isNotEmpty) draft.text = _sentText;
      onUnauthorized();
    } else {
      error = e is ApiException ? e.message : 'Connection interrupted. Your draft is safe. Refresh history before trying again.';
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_operation;
    _connection?.close();
    draft.dispose();
    super.dispose();
  }
}
