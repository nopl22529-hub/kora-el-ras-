import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models.dart';

/// Sprite assets: Kenney "Toon Characters 1" (CC0) + our recolored variants.
/// See CREDITS.md. Path: assets/characters/<id>/<pose>.png
String spritePath(String charId, String pose) => 'assets/characters/$charId/$pose.png';

const List<String> kPoses = ['idle', 'kick', 'attackKick', 'jump', 'fall', 'run0', 'run1', 'run2', 'cheer0', 'hurt', 'walk0', 'walk1'];

/// Cache of decoded ui.Image sprites for use inside CustomPainter.
class SpriteCache {
  static final Map<String, ui.Image> _cache = {};
  static bool _loading = false;

  static Future<void> preloadAll() async {
    if (_loading) return;
    _loading = true;
    for (final c in kCharacters) {
      for (final pose in kPoses) {
        await _load(spritePath(c.id, pose));
      }
    }
    _loading = false;
  }

  static Future<ui.Image?> _load(String path) async {
    if (_cache.containsKey(path)) return _cache[path];
    try {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _cache[path] = frame.image;
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  static ui.Image? get(String charId, String pose) => _cache[spritePath(charId, pose)];
}

/// Draw a character sprite (or fallback painter) centered at [center] (head center
/// approx), feet at [groundY]. [dir] 1 = facing right, -1 = facing left.
/// [pose] one of kPoses. [scale] overall size multiplier (giant power).
void drawCharacterSprite(
  Canvas canvas, {
  required CharacterDef def,
  required Offset headCenter,
  required double groundY,
  required int dir,
  String pose = 'idle',
  double scale = 1,
  double bob = 0,
  double squash = 1, // 1 normal, <1 squashed, >1 stretched
  String? accessoryId,
  bool frozen = false,
}) {
  final img = SpriteCache.get(def.id, pose) ?? SpriteCache.get(def.id, 'idle');
  // Sprite logical size: width 96, height 128 (HD 192x256). Draw height ~150 logical px.
  const double drawH = 150;
  const double drawW = 112;
  final feetY = groundY + bob;
  final topY = feetY - drawH * scale * squash;
  final leftX = headCenter.dx - (drawW * scale) / 2;

  // Shadow
  final heightAbove = (groundY - 62 - headCenter.dy).clamp(0, 140) / 140;
  final shadowPaint = Paint()..color = Colors.black.withValues(alpha: 0.28 - heightAbove * 0.13);
  canvas.drawOval(Rect.fromCenter(center: Offset(headCenter.dx, groundY + 8), width: (70 - heightAbove * 22) * scale, height: 13), shadowPaint);

  if (img != null) {
    canvas.save();
    if (dir < 0) {
      canvas.translate(headCenter.dx * 2, 0);
      canvas.scale(-1, 1);
    }
    final dst = Rect.fromLTWH(leftX, topY, drawW * scale, drawH * scale * squash);
    final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    canvas.drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
  } else {
    _drawFallback(canvas, def, headCenter, groundY, dir, scale);
  }

  // Accessory overlays (drawn on head approx position)
  final headR = 34 * scale;
  final hx = headCenter.dx;
  final hy = topY + headR * 0.95;
  if (accessoryId == 'glasses') {
    final p = Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 3;
    canvas.drawRect(Rect.fromLTWH(hx - 20 * scale, hy - 7 * scale, 16 * scale, 13 * scale), p);
    canvas.drawRect(Rect.fromLTWH(hx + 4 * scale, hy - 7 * scale, 16 * scale, 13 * scale), p);
    canvas.drawLine(Offset(hx - 4 * scale, hy - 2 * scale), Offset(hx + 4 * scale, hy - 2 * scale), p);
  } else if (accessoryId == 'capacc') {
    final p = Paint()..color = const Color(0xFFE53935);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(hx - headR + 2, hy - headR + 4, headR * 2 - 4, 12 * scale), Radius.circular(6 * scale)), p);
    canvas.drawRect(Rect.fromLTWH(hx + dir * 10 * scale, hy - headR + 13 * scale, dir * 26 * scale, 6 * scale), p);
  } else if (accessoryId == 'crownacc') {
    final path = Path()
      ..moveTo(hx - 20 * scale, hy - headR + 8 * scale)
      ..lineTo(hx - 20 * scale, hy - headR - 6 * scale)
      ..lineTo(hx - 10 * scale, hy - headR + 2 * scale)
      ..lineTo(hx, hy - headR - 9 * scale)
      ..lineTo(hx + 10 * scale, hy - headR + 2 * scale)
      ..lineTo(hx + 20 * scale, hy - headR - 6 * scale)
      ..lineTo(hx + 20 * scale, hy - headR + 8 * scale)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawPath(path, Paint()..color = const Color(0xFFC17900)..style = PaintingStyle.stroke..strokeWidth = 1.5);
  }

  if (frozen) {
    canvas.drawCircle(Offset(hx, hy + 20 * scale), 52 * scale, Paint()..color = const Color(0x668CD2FF));
    canvas.drawCircle(Offset(hx, hy + 20 * scale), 52 * scale, Paint()..color = const Color(0xFFE1F5FE)..style = PaintingStyle.stroke..strokeWidth = 3);
  }
}

/// Simple fallback if a sprite fails to load: big head + jersey + big shoe.
void _drawFallback(Canvas canvas, CharacterDef def, Offset headCenter, double groundY, int dir, double scale) {
  final r = def.headRadius * scale;
  final grad = Paint()
    ..shader = ui.Gradient.radial(Offset(headCenter.dx - 10, headCenter.dy - 12), r + 6, [const Color(0xFFFFE9C9), def.skin, def.skin2], [0, 0.45, 1]);
  // Shoe
  canvas.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(headCenter.dx + dir * 4 - (dir > 0 ? 6 : 30), groundY - 16, 36, 16), const Radius.circular(7)),
    Paint()..color = def.shoe,
  );
  // Jersey
  canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(headCenter.dx - 21, headCenter.dy + 18, 42, 26), const Radius.circular(8)), Paint()..color = def.shirt);
  // Head
  canvas.drawCircle(headCenter, r, grad);
  canvas.drawCircle(headCenter, r, Paint()..color = const Color(0x805A2D14)..style = PaintingStyle.stroke..strokeWidth = 2);
  // Eyes
  final eye = Paint()..color = Colors.black;
  canvas.drawCircle(Offset(headCenter.dx - 11, headCenter.dy + 2), 3.4, eye);
  canvas.drawCircle(Offset(headCenter.dx + 11, headCenter.dy + 2), 3.4, eye);
  // Mouth
  canvas.drawArc(Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy + 12), width: 20, height: 14), 0.2, 2.7, false,
      Paint()..color = const Color(0xFF7B3F21)..style = PaintingStyle.stroke..strokeWidth = 2.5);
}

/// Widget preview used in cards / home / shop.
class CharacterPreview extends StatelessWidget {
  final CharacterDef def;
  final double size;
  final String pose;
  final String? accessoryId;
  const CharacterPreview({super.key, required this.def, this.size = 120, this.pose = 'idle', this.accessoryId});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            spritePath(def.id, pose),
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) => CustomPaint(
              size: Size(size, size),
              painter: _FallbackPainter(def),
            ),
          ),
          if (accessoryId == 'glasses')
            Positioned(top: size * 0.22, child: Icon(Icons.visibility, size: size * 0.28, color: Colors.black87)),
          if (accessoryId == 'crownacc')
            Positioned(top: size * 0.02, child: Icon(Icons.workspace_premium, size: size * 0.3, color: Colors.amber)),
          if (accessoryId == 'capacc')
            Positioned(top: size * 0.06, child: Icon(Icons.flight, size: size * 0.26, color: Colors.red)),
        ],
      ),
    );
  }
}

class _FallbackPainter extends CustomPainter {
  final CharacterDef def;
  _FallbackPainter(this.def);
  @override
  void paint(Canvas canvas, Size size) {
    drawCharacterSprite(canvas, def: def, headCenter: Offset(size.width / 2, size.height * 0.42), groundY: size.height * 0.92, dir: 1);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
