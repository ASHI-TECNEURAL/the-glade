import 'package:flutter/material.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../design_system/glade_theme.dart';
import '../models/chat_message.dart';

class ChatMessageBody extends StatelessWidget {
  const ChatMessageBody({
    super.key,
    required this.message,
    required this.enabled,
    required this.onSend,
  });
  final ChatMessage message;
  final bool enabled;
  final void Function(String text, Map<String, dynamic>? reply) onSend;

  Future<void> _link(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !['https', 'http'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return;
    }
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final question = message.clarify;
    final options = question['options'] is List
        ? question['options'] as List
        : const [];
    final content = message.text.isNotEmpty
        ? message.text
        : field(question['question']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (content.isNotEmpty && message.isUser)
          SelectableText(
            content,
            style: text.bodyLarge?.copyWith(fontSize: 15, height: 1.6),
          )
        else if (content.isNotEmpty)
          SelectionArea(
            child: GptMarkdown(
              content,
              style: text.bodyLarge?.copyWith(fontSize: 15, height: 1.6),
              onLinkTap: (url, _) => _link(context, url),
              imageBuilder: (context, url) => TextButton.icon(
                onPressed: () => _link(context, url),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Open image'),
              ),
            ),
          ),
        if (message.stopped)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Response stopped.', style: text.labelMedium),
          ),
        if (message.failed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Response incomplete.', style: text.labelMedium),
          ),
        if (message.hasUnsupportedCards)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'This reply includes additional cards. Open Kiduna to view those details.',
              style: text.labelMedium,
            ),
          ),
        if (!message.streaming &&
            !message.failed &&
            !message.stopped &&
            !message.isUser) ...[
          if (options.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final raw in options.take(4))
                    if (raw is Map &&
                        field(raw['id'] ?? raw['value']).isNotEmpty &&
                        field(raw['label']).isNotEmpty)
                      OutlinedButton(
                        onPressed:
                            !enabled ||
                                field(raw['action']).isNotEmpty ||
                                raw['inputRequired'] == true ||
                                field(raw['id'] ?? raw['value']) == 'free'
                            ? null
                            : () => onSend(field(raw['label']), {
                                if (field(question['decisionId']).isNotEmpty)
                                  'decisionId': question['decisionId'],
                                'value': field(raw['id'] ?? raw['value'])
                                    .replaceFirst(RegExp(r'^route:'), ''),
                              }),
                        child: Text(field(raw['label'])),
                      ),
                ],
              ),
            ),
          if (options.isNotEmpty && question['allowFreeText'] != false)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'You can also type your answer below.',
                style: text.labelMedium,
              ),
            ),
          if (message.suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final suggestion in message.suggestions)
                    ActionChip(
                      label: Text(
                        suggestion,
                        style: TextStyle(color: GladeColors.of(context).ivory),
                      ),
                      onPressed: enabled
                          ? () => onSend(suggestion, null)
                          : null,
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
