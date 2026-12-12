import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../design_system/glade_theme.dart';
import '../../game/glade_game.dart';
import '../chat/chat_controller.dart';
import '../chat/widgets/chat_transcript.dart';
import 'widgets/conversation_card.dart';
import 'widgets/coming_soon_overlay.dart';
import 'widgets/glade_header.dart';
import 'widgets/glade_navigation.dart';
import 'widgets/message_composer.dart';

class GladeScreen extends StatefulWidget {
  const GladeScreen({
    super.key,
    required this.chat,
    required this.onLogout,
    required this.userName,
  });
  final ChatController chat;
  final Future<void> Function() onLogout;
  final String userName;
  @override
  State<GladeScreen> createState() => _GladeScreenState();
}

class _GladeScreenState extends State<GladeScreen> with WidgetsBindingObserver {
  final _game = GladeGame();
  final _focus = FocusNode(), _expandedFocus = FocusNode();
  ChatController get _chat => widget.chat;
  bool _still = false, _loggingOut = false;
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chat.addListener(_syncExpression);
    _syncExpression();
  }

  @override
  void didUpdateWidget(covariant GladeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chat != widget.chat) {
      oldWidget.chat.removeListener(_syncExpression);
      _chat.addListener(_syncExpression);
      _game.expressions.controller.show(
        null,
        key: 'session-reset',
        temporary: false,
      );
      _syncExpression();
    }
  }

  void _syncExpression() {
    final controller = _game.expressions.controller;
    final answer = _chat.latestAnswer;
    final turn = answer?.turnId.isNotEmpty == true
        ? answer!.turnId
        : answer?.id ?? 'empty';
    if (_chat.loading ||
        answer == null ||
        answer.stopped ||
        answer.failed ||
        _chat.stopping) {
      controller.show(
        null,
        key: 'idle:$turn:${_chat.loading}:${_chat.stopping}',
        temporary: false,
      );
      return;
    }
    if (answer.streaming) {
      // Lifecycle cues last until the final contextual selection arrives.
      final id = answer.text.trim().isEmpty ? 5 : 47;
      controller.show(
        {'id': id, 'catalogVersion': '0.1.0', 'intensity': .3},
        key: 'stream:$turn:$id',
        temporary: false,
      );
      return;
    }
    final expression = answer.expression;
    controller.show(
      expression,
      key:
          'reply:$turn:${expression['catalogVersion']}:${expression['catalogHash']}:${expression['id']}:${expression['intensity']}',
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _game.expressions.controller.expire();
      _game.resumeEngine();
    } else {
      _game.pauseEngine();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chat.removeListener(_syncExpression);
    _focus.dispose();
    _expandedFocus.dispose();
    super.dispose();
  }

  void _inform(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _selectTab(int index) {
    _focus.unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _selected = index);
  }

  Widget _composer({bool expanded = false}) => MessageComposer(
    controller: _chat.draft,
    focusNode: expanded ? _expandedFocus : _focus,
    enabled: _chat.canSend && !_chat.loadingOlder,
    onSend: () {
      _chat.send();
    },
    onAttach: () => _inform('File uploads are not available in The Glade yet.'),
    onVoice: () => _inform('Voice input is not available in The Glade yet.'),
    busy: _chat.canStop,
    stopping: _chat.stopping,
    onCancel: _chat.stop,
  );

  void _settings() {
    _focus.unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, refresh) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Experience settings',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Still presence'),
                  subtitle: const Text(
                    'Pause movement. Device reduced-motion settings are always respected.',
                  ),
                  value: _still,
                  onChanged: (value) {
                    setState(() => _still = value);
                    refresh(() {});
                  },
                ),
                const Divider(),
                Text(
                  widget.userName.isEmpty
                      ? 'Signed in to Kiduna'
                      : 'Signed in as ${widget.userName}',
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _loggingOut
                      ? null
                      : () async {
                          setState(() => _loggingOut = true);
                          refresh(() {});
                          Navigator.pop(sheet);
                          try {
                            await widget.onLogout();
                          } finally {
                            if (mounted) setState(() => _loggingOut = false);
                          }
                        },
                  child: Text(_loggingOut ? 'Signing out…' : 'Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _expand() {
    _focus.unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: FractionallySizedBox(
          heightFactor: .90,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ListenableBuilder(
                listenable: _chat,
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Your conversation',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close conversation',
                          onPressed: () => Navigator.pop(sheet),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Expanded(child: ChatTranscript(chat: _chat)),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(sheet).height * .16,
                      ),
                      child: SingleChildScrollView(
                        child: ChatStatus(chat: _chat),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _composer(expanded: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return ListenableBuilder(
      listenable: _chat,
      builder: (context, _) => Scaffold(
        resizeToAvoidBottomInset: true,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final keyboard = media.viewInsets.bottom > 0;
            final phone = width <= GladeSpace.phoneBreakpoint;
            final compact = phone || height < 650;
            final margin = phone ? GladeSpace.md : GladeSpace.xl;
            final top = media.padding.top + margin;
            final bottom = media.padding.bottom + margin;
            final navHeight = 68.0 + math.max(0, media.textScaler.scale(9) - 9);
            final navSpace = keyboard ? 0.0 : navHeight + 12;
            final cardWidth = phone
                ? width - margin * 2
                : math.min(480.0, width * .48);
            final available = math.max(
              0.0,
              height - top - 60 - bottom - navSpace,
            );
            final desired = keyboard
                ? 250.0
                : compact
                ? 340.0
                : 440.0;
            final cardHeight = math.min(
              desired + math.max(0, media.textScaler.scale(16) - 16) * 3,
              available,
            );
            final cardTop = height - bottom - navSpace - cardHeight;
            _game.configure(
              presence: phone
                  ? Rect.fromLTWH(
                      margin,
                      top + 56,
                      width - margin * 2,
                      math.max(0, cardTop - top - 48),
                    )
                  : Rect.fromLTWH(
                      width * .06,
                      top + 70,
                      width - cardWidth - margin * 3 - width * .06,
                      math.max(0, height - top - bottom - navSpace - 85),
                    ),
              reducedMotion:
                  _still || media.disableAnimations || _selected != 0,
            );
            return Stack(
              children: [
                Positioned.fill(
                  child: ExcludeFocus(
                    excluding: _selected != 0,
                    child: ExcludeSemantics(
                      excluding: _selected != 0,
                      child: IgnorePointer(
                        ignoring: _selected != 0,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ExcludeSemantics(
                                child: GameWidget<GladeGame>(game: _game),
                              ),
                            ),
                            Positioned(
                              top: top,
                              left: margin,
                              right: margin,
                              child: GladeHeader(
                                onHome: () => _selectTab(0),
                                onSettings: _settings,
                              ),
                            ),
                            Positioned(
                              left: phone ? margin : null,
                              right: margin,
                              top: cardTop,
                              width: phone ? null : cardWidth,
                              height: cardHeight,
                              child: ConversationCard(
                                chat: _chat,
                                userName: widget.userName,
                                composer: _composer(),
                                onExpand: _expand,
                                compact: compact,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (_selected != 0)
                  Positioned.fill(
                    child: ComingSoonOverlay(
                      section: GladeNavigation.labels[_selected],
                      bottomPadding: bottom + navSpace,
                      onHome: () => _selectTab(0),
                    ),
                  ),
                if (!keyboard)
                  Positioned(
                    bottom: bottom,
                    left: math.max(margin, (width - 580) / 2),
                    right: math.max(margin, (width - 580) / 2),
                    child: GladeNavigation(
                      selected: _selected,
                      onSelect: _selectTab,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
