import 'dart:async';

import 'package:flutter/material.dart';

import 'core/app_config.dart';
import 'design_system/glade_theme.dart';
import 'features/auth/session_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/chat/chat_controller.dart';
import 'features/chat/chat_service.dart';
import 'features/glade/glade_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    runApp(TheGladeApp(config: await AppConfig.load()));
  } catch (_) {
    runApp(
      MaterialApp(
        theme: buildGladeTheme(),
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'The Glade could not load its configuration. Set BACKEND_URL and AGENTS_API_URL in .env, then restart the app.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TheGladeApp extends StatefulWidget {
  const TheGladeApp({super.key, required this.config});
  final AppConfig config;
  @override
  State<TheGladeApp> createState() => _TheGladeAppState();
}

class _TheGladeAppState extends State<TheGladeApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final SessionController _session;
  ChatController? _chat;
  String? _draftOwner, _savedDraft, _chatToken;

  @override
  void initState() {
    super.initState();
    _session = SessionController(widget.config)..addListener(_sessionChanged);
    unawaited(_session.restore());
  }

  void _sessionChanged() {
    if (!mounted) return;
    if (_session.status == SessionStatus.signedIn &&
        _session.token != _chatToken) {
      _chat?.dispose();
      final user = _session.user!;
      _chatToken = _session.token;
      _chat = ChatController(
        ChatService(widget.config, _session.token!, user),
        onUnauthorized: _expired,
      );
      if (_draftOwner == user.wallet && _savedDraft != null) {
        _chat!.draft.text = _savedDraft!;
      }
      _savedDraft = null;
      _draftOwner = null;
      unawaited(_chat!.initialize());
    } else if (_session.status != SessionStatus.signedIn && _chat != null) {
      // Close modal chat/settings views before destroying their controller.
      _navigator.currentState?.popUntil((route) => route.isFirst);
      final old = _chat!;
      _chat = null;
      _chatToken = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    setState(() {});
  }

  void _expired() {
    if (_session.status != SessionStatus.signedIn) return;
    _draftOwner = _session.user?.wallet;
    _savedDraft = _chat?.draft.text;
    unawaited(_session.expire());
  }

  Future<void> _logout() async {
    _savedDraft = null;
    _draftOwner = null;
    if (_chat?.canStop == true) await _chat!.stop();
    await _session.logout();
  }

  @override
  void dispose() {
    _session.removeListener(_sessionChanged);
    _chat?.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigator,
    title: 'The Glade',
    debugShowCheckedModeBanner: false,
    theme: buildGladeTheme(),
    home: _session.status == SessionStatus.signedIn && _chat != null
        ? GladeScreen(
            key: ValueKey(_session.user!.wallet),
            chat: _chat!,
            onLogout: _logout,
            userName: _session.user!.name,
          )
        : LoginScreen(session: _session),
  );
}
