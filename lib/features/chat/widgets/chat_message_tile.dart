import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/glade_theme.dart';
import '../models/chat_message.dart';
import 'chat_message_body.dart';

/// Shared sender presentation for the Home preview and full conversation.
class ChatMessageTile extends StatelessWidget {
  const ChatMessageTile({
    super.key,
    required this.message,
    required this.enabled,
    required this.onSend,
  });

  final ChatMessage message;
  final bool enabled;
  final void Function(String text, Map<String, dynamic>? reply) onSend;

  @override
  Widget build(BuildContext context) {
    final colors = GladeColors.of(context);
    final isUser = message.isUser;
    final accent = isUser ? colors.gold : colors.sage;
    final label = isUser ? 'You' : message.source;
    return LayoutBuilder(
      builder: (context, bounds) => Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: math.min(680, bounds.maxWidth * (isUser ? .88 : .96)),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isUser ? colors.userMessage : colors.forest,
            border: Border.all(
              color: accent.withValues(alpha: isUser ? .45 : .26),
            ),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    isUser
                        ? Icons.person_outline_rounded
                        : Icons.auto_awesome_outlined,
                    size: 16,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ChatMessageBody(
                message: message,
                enabled: enabled,
                onSend: onSend,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
