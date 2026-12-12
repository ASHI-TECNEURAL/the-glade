import 'package:flutter/material.dart';

import '../chat_controller.dart';
import 'chat_message_tile.dart';

class ChatTranscript extends StatefulWidget {
  const ChatTranscript({super.key, required this.chat});
  final ChatController chat;
  @override
  State<ChatTranscript> createState() => _ChatTranscriptState();
}

class _ChatTranscriptState extends State<ChatTranscript> {
  final _scroll = ScrollController();
  bool _follow = true;
  @override
  void initState() {
    super.initState();
    widget.chat.addListener(_updated);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bottom());
  }

  void _bottom() {
    if (mounted && _scroll.hasClients && _follow) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    }
  }

  void _updated() {
    if (!mounted) return;
    setState(() {});
    if (_follow) WidgetsBinding.instance.addPostFrameCallback((_) => _bottom());
  }

  Future<void> _older() async {
    if (!_scroll.hasClients) return;
    _follow = false;
    final oldExtent = _scroll.position.maxScrollExtent;
    final offset = _scroll.offset;
    await widget.chat.loadOlder();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.jumpTo(
          (offset + _scroll.position.maxScrollExtent - oldExtent).clamp(
            0,
            _scroll.position.maxScrollExtent,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    widget.chat.removeListener(_updated);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = widget.chat;
    return NotificationListener<ScrollNotification>(
      onNotification: (notice) {
        if (notice is ScrollUpdateNotification && notice.dragDetails != null ||
            notice is UserScrollNotification) {
          _follow = notice.metrics.extentAfter < 64;
        }
        return false;
      },
      child: ListView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          if (chat.hasMore)
            Center(
              child: TextButton(
                onPressed: chat.loadingOlder || chat.busy ? null : _older,
                child: Text(
                  chat.loadingOlder
                      ? 'Loading earlier messages…'
                      : 'Load earlier messages',
                ),
              ),
            ),
          if (chat.messages.isEmpty && !chat.loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Make yourself at home. What would you like to talk about?',
              ),
            ),
          for (final message in chat.messages)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: ChatMessageTile(
                message: message,
                enabled: chat.canSend && identical(message, chat.latestAnswer),
                onSend: (line, reply) => chat.send(text: line, reply: reply),
              ),
            ),
        ],
      ),
    );
  }
}
