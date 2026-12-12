import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design_system/glade_controls.dart';
import '../../../design_system/glade_theme.dart';

class MessageComposer extends StatelessWidget {
  const MessageComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSend,
    required this.onAttach,
    required this.onVoice,
    required this.onCancel,
    this.busy = false,
    this.enabled = true,
    this.stopping = false,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend, onAttach, onVoice, onCancel;
  final bool busy, enabled, stopping;

  void _send() {
    if (enabled && !busy && !stopping && controller.text.trim().isNotEmpty) {
      onSend();
      focusNode.requestFocus();
    }
  }

  void _insertNewline() {
    final value = controller.value;
    if (value.composing.isValid && !value.composing.isCollapsed) return;
    final selection = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    final updated = value.text.replaceRange(
      selection.start,
      selection.end,
      '\n',
    );
    if (updated.characters.length > 2000) return;
    controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: selection.start + 1),
    );
  }

  void _submitted(String _) {
    if (HardwareKeyboard.instance.isShiftPressed) {
      _insertNewline();
    } else {
      _send();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = GladeColors.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) => Container(
        decoration: BoxDecoration(
          color: c.forest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: focusNode.hasFocus ? c.gold : c.border,
            width: focusNode.hasFocus ? 1.5 : 1,
          ),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GladeIconButton(
              icon: Icons.add,
              label: 'Attach a file',
              onPressed: onAttach,
            ),
            Expanded(
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.enter, shift: true):
                      _insertNewline,
                  const SingleActivator(
                    LogicalKeyboardKey.numpadEnter,
                    shift: true,
                  ): _insertNewline,
                },
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.send,
                  // Use the text-input submission path on web and soft keyboards.
                  // Shift+Enter is intercepted above and edits the draft only.
                  onSubmitted: _submitted,
                  onEditingComplete: () {},
                  minLines: 1,
                  maxLines: 3,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  style: Theme.of(context).textTheme.bodyLarge,
                  decoration: InputDecoration(
                    hintText: 'Talk with Kipp…',
                    hintMaxLines: 1,
                    hintStyle: TextStyle(color: c.muted),
                    counterText: '',
                    semanticCounterText: 'Message draft',
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            GladeIconButton(
              icon: Icons.mic_none,
              label: 'Voice input',
              onPressed: onVoice,
            ),
            GladeIconButton(
              icon: busy ? Icons.stop_rounded : Icons.arrow_upward,
              label: busy ? 'Stop response' : 'Send message',
              filled: true,
              onPressed: busy
                  ? (stopping ? null : onCancel)
                  : !enabled || controller.text.trim().isEmpty
                  ? null
                  : _send,
            ),
          ],
        ),
      ),
    );
  }
}
