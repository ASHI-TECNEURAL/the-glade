import 'dart:math' as math;

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'expression_controller.dart';

/// Ten shared poses, including six independent atlas cells (not animation frames).
class ExpressionRenderer {
  final controller = ExpressionController();
  final _images = Images(prefix: 'assets/expressions/');
  final _poses = <String, Sprite>{};
  bool _disposed = false;

  Future<void> load() async {
    try {
      final catalog = await ExpressionCatalog.load();
      if (_disposed) return;
      for (final entry in catalog.poses.entries) {
        if (_disposed) return;
        try {
          final pose = entry.value;
          final image = await _images.load(pose.asset);
          if (_disposed) return;
          if (pose.cell != null &&
              (image.width != 1536 || image.height != 1024)) {
            throw const FormatException('Invalid expression atlas dimensions');
          }
          _poses[entry.key] = Sprite(
            image,
            srcPosition: pose.cell == null
                ? null
                : Vector2((pose.cell! % 3) * 512, (pose.cell! ~/ 3) * 512),
            srcSize: pose.cell == null ? null : Vector2.all(512),
          );
        } catch (_) {
          debugPrint(
            'Kipp expression pose unavailable; keeping the calm fallback.',
          );
        }
      }
      controller.install(catalog);
    } catch (_) {
      debugPrint(
        'Kipp expression catalog unavailable; chat remains available.',
      );
    }
  }

  bool render(Canvas canvas, Rect area, {required bool still}) {
    if (_disposed || area.isEmpty || _poses['attentive'] == null) return false;
    final recipe = controller.recipe;
    final motion = still ? const ExpressionTransform() : controller.transform;
    final fade = still
        ? 1.0
        : Curves.easeInOut.transform(controller.transition);
    final previous = controller.previous;
    if (previous != null && fade < 1) {
      _group(canvas, area, previous, motion, 1 - fade, still);
    }
    _group(canvas, area, recipe, motion, fade, still);
    return true;
  }

  void _group(
    Canvas canvas,
    Rect area,
    ExpressionRecipe recipe,
    ExpressionTransform motion,
    double opacity,
    bool still,
  ) {
    final sprite = _poses[recipe.pose] ?? _poses['attentive']!;
    // Missing artwork uses a quiet fallback, not movement for the missing expression.
    final missing = !_poses.containsKey(recipe.pose);
    if (missing) motion = const ExpressionTransform();
    final collective = recipe.collective && !missing;
    final side =
        math.min(area.height, area.width / (collective ? 1.65 : 1)) * .96;
    final base = Offset(area.center.dx, area.bottom - side * .04);
    if (collective) {
      // ID 98 has companions too, although its primary motion is bounce.
      final phase = (controller.elapsed / 7) % 1;
      final merge = still || recipe.motion != 'converge'
          ? 0.0
          : phase < .45
          ? Curves.easeInOut.transform(phase / .45)
          : phase <= .6
          ? 1.0
          : 1 - Curves.easeInOut.transform((phase - .6) / .4);
      for (final direction in [-1.0, 1.0]) {
        final echoMotion = still
            ? const ExpressionTransform()
            : ExpressionTransform(
                angle:
                    math.sin(
                      controller.elapsed * 2 * math.pi / 4.5 + direction * 1.5,
                    ) *
                    .025,
              );
        _draw(
          canvas,
          sprite,
          base.translate(direction * side * (.58 - .35 * merge), -side * .01),
          side * .5 * (1 - .5 * merge),
          echoMotion,
          opacity * (1 - .85 * merge),
        );
      }
    }
    _draw(canvas, sprite, base, side * (collective ? .83 : 1), motion, opacity);
  }

  void _draw(
    Canvas canvas,
    Sprite sprite,
    Offset anchor,
    double side,
    ExpressionTransform motion,
    double opacity,
  ) {
    final factor = side / 370;
    canvas.save();
    canvas.translate(
      anchor.dx + motion.x * factor,
      anchor.dy + motion.y * factor,
    );
    canvas.rotate(motion.angle);
    canvas.scale(motion.scaleX, motion.scaleY);
    final ratio = sprite.srcSize.x / sprite.srcSize.y;
    final height = ratio >= 1 ? side / ratio : side;
    final width = ratio >= 1 ? side : side * ratio;
    sprite.renderRect(
      canvas,
      Rect.fromLTWH(-width / 2, -height * .94, width, height),
      overridePaint: Paint()
        ..color = Color.fromRGBO(255, 255, 255, opacity.clamp(0, 1))
        ..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  void dispose() {
    _disposed = true;
    _poses.clear();
    _images.clearCache();
  }
}
