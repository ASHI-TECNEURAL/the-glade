import 'package:flutter/material.dart';

import '../../../design_system/glade_controls.dart';
import '../../chat/chat_controller.dart';
import '../../chat/widgets/chat_message_tile.dart';

class ConversationCard extends StatefulWidget {
  const ConversationCard({
    super.key,
    required this.chat,
    required this.userName,
    required this.composer,
    required this.onExpand,
    this.compact = false,
  });
  final ChatController chat;
  final String userName;
  final Widget composer;
  final VoidCallback onExpand;
  final bool compact;
  @override
  State<ConversationCard> createState() => _ConversationCardState();
}

class _ConversationCardState extends State<ConversationCard> {
  final _scroll = ScrollController();
  bool _follow = true;
  String? _lastId;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = widget.chat;
    final exchange = chat.latestExchange;
    final prompt = exchange.prompt;
    final answer = exchange.response;
    if (prompt?.id != _lastId) {
      _lastId = prompt?.id;
      _follow = true;
    }
    if (_follow && chat.busy) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
    return GladePanel(
      padding: EdgeInsets.all(widget.compact ? 12 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(child: SourceLabel(text: answer?.source ?? 'Kipp')),
                GladeIconButton(
                  icon: Icons.fullscreen,
                  label: 'Expand conversation',
                  onPressed: widget.onExpand,
                ),
              ],
            ),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notice) {
                if (notice is UserScrollNotification ||
                    notice is ScrollUpdateNotification &&
                        notice.dragDetails != null) {
                  _follow = notice.metrics.extentAfter < 48;
                }
                return false;
              },
              child: Scrollbar(
                controller: _scroll,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.only(right: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.userName.trim().isEmpty
                            ? 'Welcome back.'
                            : 'Welcome back, ${widget.userName.trim()}.',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontSize: prompt == null ? 30 : 24),
                      ),
                      const SizedBox(height: 12),
                      if (chat.loading)
                        const Text('Connecting to your conversation…')
                      else ...[
                        if (prompt != null)
                          ChatMessageTile(
                            message: prompt,
                            enabled: false,
                            onSend: (_, _) {},
                          ),
                        if (answer != null) ...[
                          const SizedBox(height: 16),
                          ChatMessageTile(
                            message: answer,
                            enabled:
                                chat.canSend &&
                                identical(answer, chat.latestAnswer),
                            onSend: (line, reply) =>
                                chat.send(text: line, reply: reply),
                          ),
                        ],
                      ],
                      ChatStatus(chat: chat),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          widget.composer,
        ],
      ),
    );
  }
}

class ChatStatus extends StatelessWidget {
  const ChatStatus({super.key, required this.chat});
  final ChatController chat;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (chat.busy && chat.status.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            liveRegion: true,
            child: Text(
              chat.stopping ? 'Stopping…' : chat.status,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ),
      if (chat.error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  chat.error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              if (!chat.busy)
                TextButton(
                  onPressed: chat.loading ? null : chat.initialize,
                  child: const Text('Refresh conversation'),
                ),
            ],
          ),
        ),
    ],
  );
}
