import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/services.dart';

const expressionIntensities = [.3, .65, 1.0];
const expressionMotions = {
  'breathe',
  'lean',
  'nod',
  'bounce',
  'sway',
  'settle',
  'peek',
  'startle',
  'stretch',
  'still',
  'converge',
};

class ExpressionRecipe {
  const ExpressionRecipe({
    required this.id,
    required this.pose,
    required this.motion,
    required this.amplitude,
    required this.duration,
  });
  final int id;
  final String pose, motion;
  final double amplitude, duration;
  bool get collective => id >= 98;
  static const calm = ExpressionRecipe(
    id: 1,
    pose: 'attentive',
    motion: 'breathe',
    amplitude: .55,
    duration: 5,
  );
}

class ExpressionPose {
  const ExpressionPose(this.asset, this.cell);
  final String asset;
  final int? cell;
}

/// Only bundled, version-pinned recipes can reach the renderer. No remote code/URLs.
class ExpressionCatalog {
  ExpressionCatalog(this.version, this.hash, this.poses, this.recipes);
  final String version, hash;
  final Map<String, ExpressionPose> poses;
  final Map<String, ExpressionRecipe> recipes;

  static Future<ExpressionCatalog> load() async {
    final data = jsonDecode(
      await rootBundle.loadString('assets/expressions/catalog.json'),
    ) as Map<String, dynamic>;
    if (data['schemaVersion'] != 1 ||
        data['catalogHash'] is! String ||
        (data['catalogHash'] as String).length != 64 ||
        data['version'] is! String) {
      throw const FormatException('Unsupported expression catalog');
    }
    final poses = <String, ExpressionPose>{};
    for (final entry in (data['poses'] as Map<String, dynamic>).entries) {
      final p = entry.value as Map<String, dynamic>;
      final asset = p['asset'] as String;
      final cell = p['atlas_cell'] as int?;
      if (!RegExp(r'^[a-z0-9-]+\.(webp|png)$').hasMatch(asset) ||
          (cell != null && (cell < 0 || cell > 5))) {
        throw const FormatException('Invalid pose reference');
      }
      poses[entry.key] = ExpressionPose(asset, cell);
    }
    final recipes = <String, ExpressionRecipe>{};
    for (final value in data['recipes'] as List) {
      final r = value as Map<String, dynamic>;
      final id = r['expression_id'] as int, level = r['level'] as int;
      final pose = r['pose'] as String, motion = r['motion'] as String;
      final duration = (r['duration_ms'] as num).toDouble() / 1000;
      final amplitude = (r['amplitude'] as num).toDouble();
      final key = '$id:$level';
      if (id < 1 ||
          id > 100 ||
          level < 1 ||
          level > 3 ||
          recipes.containsKey(key) ||
          !poses.containsKey(pose) ||
          !expressionMotions.contains(motion) ||
          !duration.isFinite ||
          duration < 0 ||
          duration > 8 ||
          !amplitude.isFinite ||
          amplitude < 0 ||
          amplitude > 2 ||
          r['intensity'] != expressionIntensities[level - 1] ||
          r['atlas_cell'] != poses[pose]!.cell) {
        throw const FormatException('Invalid expression recipe');
      }
      recipes[key] = ExpressionRecipe(
        id: id,
        pose: pose,
        motion: motion,
        amplitude: amplitude,
        duration: duration,
      );
    }
    if (recipes.length != 300 || poses.length != 10) {
      throw const FormatException('Incomplete expression catalog');
    }
    return ExpressionCatalog(
      data['version'],
      data['catalogHash'],
      poses,
      recipes,
    );
  }

  ExpressionRecipe resolve(Map<String, dynamic>? selection) {
    if (selection == null ||
        selection['catalogVersion'] != version ||
        (selection['catalogHash'] != null &&
            selection['catalogHash'] != hash)) {
      return recipes['1:1']!;
    }
    final id = selection['id'], intensity = selection['intensity'];
    if (id is! int || intensity is! num || !intensity.isFinite) {
      return recipes['1:1']!;
    }
    final level = expressionIntensities.indexOf(intensity.toDouble()) + 1;
    return recipes['$id:$level'] ?? recipes['1:1']!;
  }
}

class ExpressionTransform {
  const ExpressionTransform({
    this.x = 0,
    this.y = 0,
    this.angle = 0,
    this.scaleX = 1,
    this.scaleY = 1,
  });
  final double x, y, angle, scaleX, scaleY;
  static ExpressionTransform blend(
    ExpressionTransform a,
    ExpressionTransform b,
    double t,
  ) {
    double mix(double x, double y) => x + (y - x) * t;
    return ExpressionTransform(
      x: mix(a.x, b.x),
      y: mix(a.y, b.y),
      angle: mix(a.angle, b.angle),
      scaleX: mix(a.scaleX, b.scaleX),
      scaleY: mix(a.scaleY, b.scaleY),
    );
  }
}

/// Port of the kit's eleven whole-pose CSS presets; values use a 370px reference stage.
ExpressionTransform expressionMotion(ExpressionRecipe r, double elapsed) {
  final a = r.amplitude;
  final t = r.duration <= 0 ? 0.0 : (elapsed / r.duration) % 1;
  const zero = ExpressionTransform();
  ExpressionTransform pose({
    double x = 0,
    double y = 0,
    double angle = 0,
    double sx = 1,
    double sy = 1,
  }) => ExpressionTransform(
    x: x,
    y: y,
    angle: angle * math.pi / 180,
    scaleX: sx,
    scaleY: sy,
  );
  List<(double, ExpressionTransform)> frames;
  switch (r.motion) {
    case 'breathe':
      frames = [
        (0, zero),
        (.5, pose(sx: 1 + .008 * a, sy: 1 + .012 * a)),
        (1, zero),
      ];
    case 'nod':
      frames = [
        (0, zero),
        (.25, pose(angle: 1.5 * a, y: 2 * a)),
        (.5, pose(angle: -.8 * a)),
        (.75, pose(angle: 1.5 * a, y: 2 * a)),
        (1, zero),
      ];
    case 'lean':
      frames = [(0, zero), (.5, pose(angle: 2.2 * a, x: 3 * a)), (1, zero)];
    case 'bounce':
      frames = [
        (0, zero),
        (.4, pose(y: -9 * a, sx: 1.015, sy: 1.015)),
        (.65, pose(sx: 1.015, sy: .99)),
        (1, zero),
      ];
    case 'sway':
      frames = [
        (0, zero),
        (.25, pose(angle: -2 * a)),
        (.75, pose(angle: 2 * a)),
        (1, zero),
      ];
    case 'settle':
      frames = [(0, zero), (.5, pose(y: 3 * a, sy: .99)), (1, zero)];
    case 'peek':
      frames = [
        (0, zero),
        (.35, pose(x: 10 * a, angle: 3 * a)),
        (.7, pose(x: -5 * a)),
        (1, zero),
      ];
    case 'startle':
      frames = [
        (0, zero),
        (.12, pose(y: -7 * a, sx: 1.025, sy: 1.025)),
        (.3, zero),
        (1, zero),
      ];
    case 'stretch':
      frames = [
        (0, zero),
        (.5, pose(sx: 1 - .015 * a, sy: 1 + .025 * a)),
        (1, zero),
      ];
    case 'converge':
      // Companion motion is drawn separately; the main pose retains quiet breathing.
      frames = [
        (0, zero),
        (.5, pose(sx: 1 + .008 * a, sy: 1 + .012 * a)),
        (1, zero),
      ];
    default:
      return zero;
  }
  for (var i = 1; i < frames.length; i++) {
    if (t <= frames[i].$1) {
      final before = frames[i - 1], after = frames[i];
      return ExpressionTransform.blend(
        before.$2,
        after.$2,
        Curves.easeInOut.transform((t - before.$1) / (after.$1 - before.$1)),
      );
    }
  }
  return zero;
}

class ExpressionController {
  ExpressionCatalog? _catalog;
  Map<String, dynamic>? _requested;
  String _key = '';
  DateTime? _expires;
  ExpressionRecipe recipe = ExpressionRecipe.calm;
  ExpressionRecipe? previous;
  ExpressionTransform _previousTransform = const ExpressionTransform();
  double elapsed = 0, transition = 1;

  void install(ExpressionCatalog catalog) {
    _catalog = catalog;
    _change(catalog.resolve(_requested));
  }

  void show(
    Map<String, dynamic>? selection, {
    required String key,
    bool temporary = true,
  }) {
    if (_key == key) return;
    _key = key;
    _requested = selection;
    _expires = temporary
        ? DateTime.now().add(const Duration(seconds: 8))
        : null;
    _change(_catalog?.resolve(selection) ?? ExpressionRecipe.calm);
  }

  void _change(ExpressionRecipe next) {
    if (next.id == recipe.id && next.amplitude == recipe.amplitude) return;
    _previousTransform = transform;
    previous = recipe;
    recipe = next;
    elapsed = 0;
    transition = 0;
  }

  void expire() {
    if (_expires != null && !DateTime.now().isBefore(_expires!)) {
      _expires = null;
      _requested = null;
      _change(_catalog?.resolve(null) ?? ExpressionRecipe.calm);
    }
  }

  void update(double dt, {required bool still}) {
    expire();
    if (!dt.isFinite || dt <= 0) return;
    final step = dt.clamp(0.0, .05);
    transition = still ? 1 : math.min(1, transition + step / .35);
    if (transition >= 1) previous = null;
    if (!still) elapsed += step;
  }

  ExpressionTransform get transform => ExpressionTransform.blend(
    _previousTransform,
    expressionMotion(recipe, elapsed),
    Curves.easeInOut.transform(transition),
  );
}
