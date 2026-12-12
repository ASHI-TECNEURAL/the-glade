import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flame/sprite.dart';
import 'package:flutter/painting.dart';

import 'expressions/expression_renderer.dart';

/// Presentation only: no messaging, identity, or network authority.
class GladeGame extends FlameGame {
  Sprite? _landscape, _portrait, _foreground;
  final List<Sprite> _frames = [];
  final expressions = ExpressionRenderer();
  Rect presence = Rect.zero;
  bool reducedMotion = false;
  bool artworkAvailable = false;
  double _elapsed = 0;
  static const forest = Color(0xFF10251E);

  @override
  Color backgroundColor() => forest;

  @override
  Future<void> onLoad() async {
    images.prefix = 'assets/glade/';
    try {
      _landscape = await loadSprite('backgrounds/glade-landscape.webp');
      _portrait = await loadSprite('backgrounds/glade-portrait.webp');
      _foreground = await loadSprite('backgrounds/foreground.webp');
      for (var i = 0; i < 4; i++) {
        _frames.add(await loadSprite('sprites/kipp-$i.webp'));
      }
      artworkAvailable = true;
    } catch (_) {
      // Keep the independent Flutter conversation usable if media is unavailable.
      artworkAvailable = false;
    }
    await expressions.load();
  }

  void configure({required Rect presence, required bool reducedMotion}) {
    this.presence = presence;
    this.reducedMotion = reducedMotion;
  }

  @override
  void update(double dt) {
    super.update(dt);
    expressions.controller.update(dt, still: reducedMotion);
    if (!reducedMotion) _elapsed += math.min(dt, .05);
  }

  void _cover(Canvas canvas, Sprite? sprite, Rect target) {
    if (sprite == null || target.isEmpty) return;
    final image = sprite.image;
    final sourceSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, sourceSize, target.size);
    final source = Alignment.center.inscribe(
      fitted.source,
      Offset.zero & sourceSize,
    );
    canvas.drawImageRect(
      image,
      source,
      target,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final screen = Rect.fromLTWH(0, 0, size.x, size.y);
    _cover(canvas, size.x <= 650 ? _portrait : _landscape, screen);
    canvas.drawRect(
      screen,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x18030C08), Color(0x00030C08), Color(0xB010251E)],
          stops: [0, .45, 1],
        ).createShader(screen),
    );

    if (!expressions.render(canvas, presence, still: reducedMotion) &&
        _frames.isNotEmpty &&
        !presence.isEmpty) {
      final breath = reducedMotion
          ? 1.0
          : 1 + .007 * math.sin(_elapsed * math.pi * 2 / 5.5);
      final height = math.min(presence.height, presence.width / .75) * .96;
      final width = height * .75;
      final target = Rect.fromLTWH(
        presence.center.dx - width / 2,
        presence.bottom - height * breath,
        width,
        height * breath,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(target.center.dx, target.bottom - height * .06),
          width: width * .7,
          height: height * .035,
        ),
        Paint()
          ..color = const Color(0x3305100A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      final blink = _elapsed % 6.4;
      final index = reducedMotion || blink < 6.14
          ? 0
          : blink < 6.21
          ? 1
          : blink < 6.28
          ? 2
          : 1;
      _frames[index].renderRect(canvas, target);
    }
    if (size.x > 650 && _foreground != null) {
      _cover(
        canvas,
        _foreground,
        Rect.fromLTWH(0, size.y * .68, size.x, size.y * .32),
      );
    }
    if (!reducedMotion) {
      for (var i = 0; i < 12; i++) {
        final x =
            size.x * ((i * .137 + math.sin(_elapsed * .12 + i) * .01) % 1);
        final y = size.y * ((i * .219 - _elapsed * .006) % .8);
        canvas.drawCircle(
          Offset(x, y),
          i % 3 == 0 ? 1.5 : .8,
          Paint()
            ..color = const Color(0xFFEFCD84)
                .withValues(alpha: .2 + .2 * math.sin(_elapsed + i).abs()),
        );
      }
    }
  }

  @override
  void onRemove() {
    expressions.dispose();
    super.onRemove();
  }
}
