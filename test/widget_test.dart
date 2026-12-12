import 'package:flame/game.dart';
import 'package:flame/flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_glade/design_system/glade_theme.dart';
import 'package:the_glade/features/glade/glade_screen.dart';
import 'package:the_glade/game/glade_game.dart';
import 'package:the_glade/core/app_config.dart';
import 'package:the_glade/features/auth/session_controller.dart';
import 'package:the_glade/features/chat/chat_controller.dart';
import 'package:the_glade/features/chat/chat_service.dart';
import 'package:the_glade/features/chat/models/chat_message.dart';

// Keep the existing layout fixtures offline after the authenticated chat wiring.
class _LayoutChatService extends ChatService {
  _LayoutChatService()
    : super(
        const AppConfig(
          backendUrl: 'http://localhost',
          agentsUrl: 'http://localhost',
        ),
        'layout-fixture',
        const SessionUser(id: 'layout', wallet: 'layout', name: 'Layout'),
      );

  @override
  ChatConnection send(
    String agentId,
    String message,
    String turnId, {
    Map<String, dynamic>? reply,
  }) => _LayoutConnection();
}

class _LayoutConnection extends ChatConnection {
  _LayoutConnection() : super(url: 'http://localhost', token: 'layout-fixture');
  @override
  Stream<Map<String, dynamic>> events() async* {
    yield {'event': 'done', 'fullResponse': 'A fixture reply.'};
  }
}

ChatController _layoutChat() {
  final chat = ChatController(_LayoutChatService(), onUnauthorized: () {})
    ..loading = false
    ..agentId = 'layout';
  chat.messages.add(
    ChatMessage(
      id: 'welcome',
      isUser: false,
      text: 'I can help you find your way around tonight.',
    ),
  );
  addTearDown(chat.dispose);
  return chat;
}

Future<void> preload(WidgetTester tester) async {
  await tester.runAsync(() async {
    Flame.images.prefix = 'assets/glade/';
    await Flame.images
        .loadAll([
          'backgrounds/glade-landscape.webp',
          'backgrounds/glade-portrait.webp',
          'backgrounds/foreground.webp',
          for (var i = 0; i < 4; i++) 'sprites/kipp-$i.webp',
        ])
        .timeout(const Duration(seconds: 15));
  });
}

Future<GladeGame> load(
  WidgetTester tester,
  Size size, {
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await preload(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildGladeTheme(),
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
        child: GladeScreen(
          chat: _layoutChat(),
          onLogout: () async {},
          userName: 'Layout',
        ),
      ),
    ),
  );
  final game = tester
      .widget<GameWidget<GladeGame>>(find.byType(GameWidget<GladeGame>))
      .game!;
  await tester.pump();
  await tester.pump();
  return game;
}

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1440, 900),
  ]) {
    testWidgets('Scene and accessible controls fit $size', (tester) async {
      final game = await load(tester, size);
      expect(game.artworkAvailable, isTrue);
      expect(find.text('Home'), findsOneWidget);
      expect(
        find.text(
          'Welcome back, Layout.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('Large text fits the phone layout', (tester) async {
    await load(tester, const Size(320, 568), scale: 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Draft survives settings; sending uses the injected service', (
    tester,
  ) async {
    final game = await load(tester, const Size(390, 844));
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Send message',
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), 'Hello Kipp');
    await tester.tap(find.byTooltip('Experience settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    expect(game.reducedMotion, isTrue);
    Navigator.of(tester.element(find.byType(SwitchListTile))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Hello Kipp',
    );
    expect(
      tester
          .widget<GameWidget<GladeGame>>(find.byType(GameWidget<GladeGame>))
          .game,
      same(game),
    );
    await tester.tap(find.byTooltip('Send message'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    await tester.tap(find.byTooltip('Expand conversation'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Hello Kipp', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Keyboard keeps the composer reachable and preserves the draft', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await load(tester, const Size(390, 844));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'A draft');
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pump();
    expect(find.text('Home'), findsNothing);
    expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(524));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'A draft',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
