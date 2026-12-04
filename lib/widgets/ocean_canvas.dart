import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';
import 'package:krakion_flutter/theme/pack_themes.dart';

class OceanParticle {
  OceanParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.color,
    this.bubble = false,
    this.r = 2.0,
  });

  double x;
  double y;
  double vx;
  double vy;
  double life;
  Color color;
  bool bubble;
  double r;
}

class OceanDropFx {
  const OceanDropFx({
    this.tier,
    required this.progress,
    required this.startDepth,
    required this.resultDepth,
  });

  final TierId? tier;
  final double progress;
  final double startDepth;
  final double resultDepth;
}

const List<ColorStop> _kDeepStops = [
  ColorStop(0, Color.fromRGBO(29, 85, 128, 1)),
  ColorStop(150, Color.fromRGBO(18, 58, 94, 1)),
  ColorStop(350, Color.fromRGBO(11, 21, 38, 1)),
  ColorStop(800, Color.fromRGBO(8, 16, 32, 1)),
  ColorStop(1400, Color.fromRGBO(5, 10, 20, 1)),
  ColorStop(2600, Color.fromRGBO(3, 7, 15, 1)),
  ColorStop(5200, Color.fromRGBO(2, 5, 11, 1)),
];

const List<(double, String, bool)> _kLandmarks = [
  (60, 'light begins to fade', true),
  (200, 'most sunlight stops here', false),
  (332, 'deepest scuba dive ever — 332m', false),
  (385, 'sperm whales hunt below here', true),
  (535, 'emperor penguins dive this deep', false),
  (660, 'pressure: 67x the surface', true),
  (800, 'siphonophore drift zone', false),
  (1040, 'THE MIDNIGHT ZONE', true),
  (1240, 'anglerfish territory', false),
  (1550, 'sperm whales duel giant squid here', true),
  (1850, 'giant squid territory', false),
  (2150, 'colossal squid eyes: football-sized', true),
  (2500, 'the water is 2°C and utterly black', false),
  (3000, 'THE ABYSSAL ZONE', true),
  (3800, 'the Titanic rests here — 3,800m', false),
  (4400, 'cusk eels patrol the plain', true),
  (4900, 'the abyssal plain stretches out', false),
  (5500, 'deeper than most submarines survive', true),
  (6000, 'THE HADAL ZONE', false),
  (6500, 'named for Hades. fitting.', true),
  (7000, 'the trench floor — a perfect dive ends here', false),
];

double _seed(num n) {
  final v = sin(n * 127.1 + 311.7) * 43758.5453123;
  return v - v.floorToDouble();
}

Color _colorAt(double depth, List<ColorStop> list) {
  final idx = list.indexWhere((s) => s.pos > depth);
  if (idx < 0) return list.last.color;
  if (idx == 0) return list.first.color;
  final a = list[idx - 1];
  final b = list[idx];
  final t = (depth - a.pos) / (b.pos - a.pos);
  return Color.lerp(a.color, b.color, t) ?? a.color;
}

class OceanPainter extends CustomPainter {
  OceanPainter({
    required this.time,
    required this.cameraDepth,
    required this.depth,
    required this.targetDepth,
    required this.active,
    required this.phase,
    required this.look,
    required this.lowPower,
    required this.particles,
    this.roundIndex,
    this.fx,
  });

  final double time;
  final double cameraDepth;
  final double depth;
  final double targetDepth;
  final double active;
  final GamePhase phase;
  final OceanThemeLook look;
  final bool lowPower;
  final List<OceanParticle> particles;
  final int? roundIndex;
  final OceanDropFx? fx;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mobile = w < 700;
    final bottom = mobile ? (h < 600 ? 10.0 : 50.0) : 90.0;
    final lHeight = h - bottom;
    final rail = w >= 1200 ? 180.0 : 0.0;
    final lWidth = w - rail * 2;
    final sea = lHeight / 2 - cameraDepth * 2;
    double worldY(double d) => lHeight / 2 + (d - cameraDepth) * 2;

    final bgPaint = Paint()..color = const Color(0xFF050A14);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    final u = max(1.0, min(w, 700.0) / 390.0);
    final p = max(2.0, (u).round() * 2.0);
    final horizon = (sea - 24).roundToDouble();
    final sunR = ((w * 0.16).clamp(44.0, 120.0) / 2).round() * 2.0;

    if (sea > 0) {
      _drawSunsetScene(canvas, w, sea, horizon, sunR, u, p);
    }

    // Water gradient bands
    final shade = ui.lerpDouble(
      max(0.5, (230 + ((w / h - 1) * 200).clamp(0.0, 220.0)) / max(1.0, h - sea)),
      0.5,
      active,
    )!;
    final waterList = [...look.water, ..._kDeepStops.skip(3)];
    final startY = max(0, sea.floor() - 3);
    final stepY = lowPower ? 10 : 6;
    final waterPaint = Paint();
    for (var y = startY; y < h; y += stepY) {
      final d = max(0.0, (y - sea) * shade);
      waterPaint.color = _colorAt(d, waterList);
      canvas.drawRect(
        Rect.fromLTWH(0, y.toDouble(), w, stepY + 1.0),
        waterPaint,
      );
    }

    // Waves & crest
    if (sea > -10 && sea < h + 10) {
      double waveY(double x) =>
          sea + sin(x * 0.011 + time * 0.7) * 3 + sin(x * 0.024 - time * 0.3) * 2;
      final wavePath = Path()..moveTo(0, sea + 8);
      for (double x = 0; x <= w + 12; x += 12) {
        wavePath.lineTo(x, waveY(x));
      }
      wavePath
        ..lineTo(w, sea + 14)
        ..lineTo(0, sea + 14)
        ..close();
      canvas.drawPath(wavePath, Paint()..color = look.wave);

      final crestPaint = Paint()..color = look.crest;
      for (double x = 0; x < w; x += 6) {
        canvas.drawRect(
          Rect.fromLTWH(x, waveY(x + 3).roundToDouble() - 1, 6, 2),
          crestPaint,
        );
      }
    }

    // Sun rays underwater
    if (sea <= h) {
      _drawSunRays(canvas, w, h, sea);
    }

    // Reef on surface
    final introCam = (lHeight / 2 - h * 0.44) / 2;
    final reefDepth = introCam + (h - lHeight / 2) / 2 - 6;
    _drawReef(canvas, w, h, worldY(reefDepth), u, p);

    // Marine snow / dust
    final dustCount = lowPower ? 65 : 180;
    final dustPaint = Paint();
    for (var i = 0; i < dustCount; i++) {
      final x = _seed(i + 91) * w;
      final yy = ((_seed(i + 331) * h +
                  time * (1 + _seed(i) * 4) +
                  cameraDepth * 0.35) %
              h +
          h) %
          h;
      if (yy < sea) continue;
      final alpha = 0.08 + _seed(i + 2) * 0.26;
      final sz = _seed(i + 20) > 0.8 ? 2.0 : 1.0;
      dustPaint.color = Color.fromRGBO(190, 224, 248, alpha);
      canvas.drawRect(Rect.fromLTWH(x, yy, sz, sz), dustPaint);
    }

    // Swimming fish
    final fishCount = mobile ? 14 : 24;
    for (var i = 0; i < fishCount; i++) {
      final d = i < (mobile ? 5 : 10)
          ? 75 + _seed(i + 7) * 45
          : cameraDepth + (_seed(i + 7) - 0.5) * 400;
      final yy = worldY(d);
      if (yy < sea + 20 || yy < -20 || yy > h + 20) continue;
      final dir = i.isOdd ? 1.0 : -1.0;
      final x = ((_seed(i + 32) * w + time * (4 + _seed(i + 40) * 13) * dir) %
                  (w + 60) +
              w +
              60) %
          (w + 60) -
          30;
      _drawFish(
        canvas,
        x,
        yy,
        0.6 + _seed(i + 9) * 0.8,
        dir,
        cameraDepth > 600 && i % 7 == 0,
      );
    }

    // Deep sea life
    _drawSeaLife(canvas, w, h, worldY);

    // Trench floor
    if (cameraDepth > 3200) {
      final floorY = worldY(7000);
      if (floorY < h + 60) {
        final floorPath = Path()..moveTo(0, floorY);
        for (double x = 0; x <= w + 20; x += 12) {
          floorPath.lineTo(
            x,
            floorY + sin(x * 0.014) * 30 + sin(x * 0.045) * 9,
          );
        }
        floorPath
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(floorPath, Paint()..color = const Color(0xFF09192B));
      }
    }

    // Depth ruler
    final showRuler = !(phase == GamePhase.intro || phase == GamePhase.done);
    final rulerX = w - rail - 14;
    if (showRuler) {
      final linePaint = Paint()
        ..color = const Color(0xB37D93B8)
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(rulerX, max(0, sea)),
        Offset(rulerX, lHeight),
        linePaint,
      );

      final minD = max(0, ((cameraDepth - lHeight / 4) / 10).floor() * 10);
      final maxD = cameraDepth + lHeight / 4;
      for (var d = minD; d <= maxD; d += 10) {
        final yy = worldY(d.toDouble()).roundToDouble() + 0.5;
        if (yy < 0 || yy > lHeight) continue;
        final tickLen = d % 100 == 0
            ? 16.0
            : d % 50 == 0
                ? 10.0
                : 5.0;
        canvas.drawLine(
          Offset(rulerX - tickLen, yy),
          Offset(rulerX, yy),
          linePaint,
        );
        if (d % 100 == 0 &&
            (roundIndex == null || (yy - worldY(targetDepth)).abs() > 14)) {
          final label = d == 0 ? '0m' : '-${_formatNumber(d)}m';
          _drawText(
            canvas,
            label,
            Offset(rulerX - tickLen - 5, yy - 9),
            const TextStyle(
              fontFamily: 'VT323',
              fontSize: 16,
              color: Color(0xF29BB0D1),
            ),
            alignRight: true,
          );
        }
      }

      if (roundIndex != null) {
        final yy = worldY(targetDepth).roundToDouble();
        if (yy > 0 && yy < lHeight) {
          final markerPaint = Paint()..color = const Color(0xFFFF5D8F);
          final tri = Path()
            ..moveTo(rulerX + 4, yy)
            ..lineTo(rulerX + 12, yy - 5)
            ..lineTo(rulerX + 12, yy + 5)
            ..close();
          canvas.drawPath(tri, markerPaint);
          canvas.drawLine(
            Offset(rulerX - 20, yy + 0.5),
            Offset(rulerX + 4, yy + 0.5),
            markerPaint..strokeWidth = 1.5,
          );
          _drawText(
            canvas,
            'YOU',
            Offset(rulerX - 24, yy - 9),
            const TextStyle(
              fontFamily: 'VT323',
              fontSize: 16,
              color: Color(0xFFFF5D8F),
            ),
            alignRight: true,
          );
        }
      }

      // Landmarks
      final lmColor = phase == GamePhase.plunge
          ? const Color(0xD97D93B8)
          : const Color(0x457D93B8);
      final lmSize = mobile ? 15.0 : 18.0;
      for (final (d, text, isLeft) in _kLandmarks) {
        final yy = worldY(d);
        if (yy < 90 || yy > lHeight - 100) continue;
        final x = isLeft ? rail + lWidth * 0.05 : w - rail - 96;
        _drawText(
          canvas,
          isLeft ? '── $text' : '$text ──',
          Offset(x, yy - lmSize * 0.5),
          TextStyle(fontFamily: 'VT323', fontSize: lmSize, color: lmColor),
          alignRight: !isLeft,
        );
      }
    }

    // Tier drop ambient effects
    if (fx != null &&
        (phase == GamePhase.plunge ||
            (phase == GamePhase.landed && fx!.tier == TierId.krillion))) {
      _drawDropEffect(canvas, w, h, lHeight);
    }

    // Particles
    for (final pt in particles) {
      if (pt.bubble) {
        _drawBubble(canvas, pt.x, pt.y, pt.r, pt.life * 0.65);
      } else {
        canvas.drawRect(
          Rect.fromLTWH(pt.x, pt.y, 3, 4),
          Paint()..color = pt.color.withValues(alpha: pt.life.clamp(0.0, 1.0)),
        );
      }
    }

    // Ambient bubbles
    final bubbleCount = lowPower ? 3 : 10;
    for (var i = 0; i < bubbleCount; i++) {
      final x = _seed(i + 741) * w + sin(time * 0.3 + i) * 10;
      final yy = h - ((time * 16 + _seed(i + 94) * h) % (h * 0.9));
      if (yy > sea) {
        _drawBubble(canvas, x, yy, 2.0 + (i % 3), 0.38);
      }
    }
  }

  void _drawSunsetScene(
    Canvas canvas,
    double w,
    double sea,
    double horizon,
    double sunR,
    double u,
    double p,
  ) {
    final cx = (w / 2).roundToDouble();
    final span = max(280.0, horizon);
    final skyPaint = Paint();
    for (double y = 0; y < horizon; y += 4) {
      final k = ((horizon - y) / span).clamp(0.0, 1.0);
      final col = _colorAt(k, look.sky);
      skyPaint.color = col;
      canvas.drawRect(Rect.fromLTWH(0, y, w, 4), skyPaint);
    }

    // Sun glow
    final glowRect = Rect.fromLTWH(
      cx - sunR * 2.6,
      horizon - sunR * 2.6,
      sunR * 5.2,
      sunR * 2.6,
    );
    canvas.drawRect(
      glowRect,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx, horizon),
          sunR * 2.6,
          [look.glow.withValues(alpha: 0.5), look.glow.withValues(alpha: 0)],
        ),
    );

    // Pixel sun
    if (look.sun != null) {
      final sunPaint = Paint();
      for (double dy = -sunR; dy < 0; dy += p) {
        final inside = max(0.0, sunR * sunR - pow(dy + p / 2, 2));
        final half = (sqrt(inside) / p).round() * p;
        final k = (dy + sunR) / sunR;
        sunPaint.color =
            k < 0.45 ? look.sun![0] : (k < 0.75 ? look.sun![1] : look.sun![2]);
        canvas.drawRect(
          Rect.fromLTWH(cx - half, horizon + dy, half * 2, p),
          sunPaint,
        );
      }
    }

    // Pixel clouds
    if (look.clouds != null && look.clouds!.length >= 3) {
      final s = max(3.0, (3 * u).roundToDouble());
      final a = look.clouds![0];
      final b = look.clouds![1];
      final d = look.clouds![2];
      _drawCloud(canvas, w * 0.05, span * 0.12, s + 1, a[0], a[1]);
      _drawCloud(canvas, w * 0.64, span * 0.18, s + 1, a[0], a[1]);
      _drawCloud(canvas, w * 0.4, span * 0.05, s - 1, b[0], b[1]);
      _drawCloud(canvas, -12 * u, horizon - span * 0.16, s, d[0], d[1]);
      _drawCloud(canvas, w * 0.72, horizon - span * 0.2, s, d[0], d[1]);
    }

    // Islands
    _drawIslands(canvas, w, horizon, u, look.island[0], look.island[1]);

    // Lighthouse
    if (look.lighthouse != null) {
      _drawLighthouse(canvas, w, horizon, u, look.lighthouse!);
    }

    // Horizon water band
    final bandRect = Rect.fromLTWH(0, horizon, w, sea - horizon + 8);
    canvas.drawRect(
      bandRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, horizon),
          Offset(0, sea + 6),
          look.band,
        ),
    );

    // Sun reflection on water
    final reflectPaint = Paint()..color = look.reflect.withValues(alpha: 0.8);
    for (double y = horizon + 2; y < sea; y += 3) {
      final k = (y - horizon) / max(1.0, sea - horizon);
      final half = ((sunR * (0.85 - 0.45 * k) * (0.65 + 0.35 * sin(y * 0.9 + time * 3))) / 2)
              .round() *
          2.0;
      canvas.drawRect(Rect.fromLTWH(cx - half, y, half * 2, 2), reflectPaint);
    }

    // Glints
    final glintPaint = Paint()..color = look.glint.withValues(alpha: 0.55);
    for (var i = 0; i < 10; i++) {
      if (sin(time * 2 + i) > 0.3) {
        canvas.drawRect(
          Rect.fromLTWH(
            (_seed(i + 501) * w).roundToDouble(),
            (horizon + 3 + _seed(i + 502) * (sea - horizon - 6)).roundToDouble(),
            6,
            1,
          ),
          glintPaint,
        );
      }
    }
  }

  void _drawCloud(
    Canvas canvas,
    double x,
    double y,
    double scale,
    Color fill,
    Color shade,
  ) {
    const blocks = [
      [0, 4, 5, 2],
      [2, 3, 7, 3],
      [4, 1, 5, 5],
      [6, 0, 4, 5],
      [9, 2, 4, 4],
      [12, 3, 5, 2],
      [15, 4, 5, 1],
      [1, 5, 6, 1],
      [8, 5, 5, 1],
    ];
    final p1 = Paint()..color = fill;
    for (final b in blocks) {
      canvas.drawRect(
        Rect.fromLTWH(
          (x + b[0] * scale).roundToDouble(),
          (y + b[1] * scale).roundToDouble(),
          b[2] * scale,
          b[3] * scale,
        ),
        p1,
      );
    }
    const shades = [
      [1, 5, 4, 1],
      [5, 4, 2, 1],
      [8, 5, 4, 1],
      [13, 4, 3, 1],
    ];
    final p2 = Paint()..color = shade;
    for (final b in shades) {
      canvas.drawRect(
        Rect.fromLTWH(
          x + b[0] * scale,
          y + b[1] * scale,
          b[2] * scale,
          b[3] * scale,
        ),
        p2,
      );
    }
  }

  void _drawIslands(
    Canvas canvas,
    double w,
    double horizon,
    double u,
    Color front,
    Color back,
  ) {
    const islands = [
      [
        [0.0, -12.0],
        [0.05, -16.0],
        [0.09, -24.0],
        [0.14, -28.0],
        [0.19, -22.0],
        [0.24, -18.0],
        [0.29, -9.0],
        [0.33, 0.0],
        [0.0, 0.0],
      ],
      [
        [0.6, 0.0],
        [0.64, -8.0],
        [0.69, -16.0],
        [0.75, -26.0],
        [0.8, -40.0],
        [0.88, -48.0],
        [0.94, -42.0],
        [1.0, -38.0],
        [1.0, 0.0],
      ],
    ];

    for (final isl in islands) {
      final frontPath = Path();
      final backPath = Path();
      for (var i = 0; i < isl.length; i++) {
        final px = (isl[i][0] * w / 2).round() * 2.0;
        final py = ((horizon + isl[i][1] * u) / 2).round() * 2.0;
        final bx = ((isl[i][0] * w + 3 * u) / 2).round() * 2.0;
        final by = ((horizon + isl[i][1] * u + 4 * u) / 2).round() * 2.0;
        if (i == 0) {
          frontPath.moveTo(px, py);
          backPath.moveTo(bx, by);
        } else {
          frontPath.lineTo(px, py);
          backPath.lineTo(bx, by);
        }
      }
      frontPath.close();
      backPath.close();
      canvas.drawPath(frontPath, Paint()..color = front);
      canvas.drawPath(backPath, Paint()..color = back);
    }
  }

  void _drawLighthouse(
    Canvas canvas,
    double w,
    double horizon,
    double u,
    LighthousePalette l,
  ) {
    final lx = (w * 0.86).roundToDouble();
    final ly = (horizon - 46 * u).roundToDouble();
    final tw = (7 * u).roundToDouble();
    final th = (26 * u).roundToDouble();
    final cap = max(2.0, (2 * u).roundToDouble());
    final lamp = 0.55 + 0.45 * sin(time * 2.2);

    final beamPath = Path()
      ..moveTo(lx, ly - th - 5 * u)
      ..lineTo(lx - 130 * u, ly - th - 34 * u)
      ..lineTo(lx - 130 * u, ly - th + 16 * u)
      ..close();
    canvas.drawPath(
      beamPath,
      Paint()..color = l.beam.withValues(alpha: 0.14 * lamp),
    );

    canvas.drawRect(
      Rect.fromLTWH(lx - tw / 2, ly - th, tw, th),
      Paint()..color = l.body,
    );
    canvas.drawRect(
      Rect.fromLTWH(lx - tw / 2, ly - th * 0.55, tw, cap),
      Paint()..color = l.stripe,
    );
    canvas.drawRect(
      Rect.fromLTWH(lx - tw / 2 - u, ly - th - cap, tw + 2 * u, cap),
      Paint()..color = l.cap,
    );
    canvas.drawRect(
      Rect.fromLTWH(lx - tw / 2, ly - th - cap * 4, tw, cap),
      Paint()..color = l.cap,
    );
    canvas.drawRect(
      Rect.fromLTWH(lx - tw / 2, ly - th - cap * 3, tw, cap * 2),
      Paint()..color = l.lamp.withValues(alpha: 0.6 + 0.4 * lamp),
    );
  }

  void _drawSunRays(Canvas canvas, double w, double h, double sea) {
    final wide = ((w / h - 1) / 0.8).clamp(0.0, 1.0);
    final top = sea + 12;
    final bottom = min(h, sea + h * ui.lerpDouble(0.82, 0.6, wide)!);
    for (final (i, alpha) in const [
      (-3, 0.07),
      (-2, 0.10),
      (-1, 0.14),
      (0, 0.18),
      (1, 0.14),
      (2, 0.10),
      (3, 0.07),
    ]) {
      final x0 = w / 2 + i * w * 0.07;
      final x1 = w / 2 + i * w * 0.27;
      final tw = w * 0.022;
      final bw = w * 0.075;
      final a = alpha * ui.lerpDouble(1.0, 0.8, wide)!;
      final path = Path()
        ..moveTo(x0 - tw, top)
        ..lineTo(x0 + tw, top)
        ..lineTo(x1 + bw, bottom)
        ..lineTo(x1 - bw, bottom)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, top),
            Offset(0, bottom),
            [
              look.ray.withValues(alpha: a),
              look.ray.withValues(alpha: a * ui.lerpDouble(0.6, 0.28, wide)!),
              look.ray.withValues(alpha: 0),
            ],
            const [0.0, 0.4, 1.0],
          ),
      );
    }
  }

  void _drawReef(
    Canvas canvas,
    double w,
    double h,
    double base,
    double u,
    double p,
  ) {
    if (base < -80 * u || base - 320 * u > h) return;
    double snap(double v) => (v / p).round() * p;
    final r0 = look.rock[0];
    final r1 = look.rock[1];
    final r2 = look.rock[2];
    final r3 = look.rock[3];
    final r4 = look.rock[4];

    void blob(double cx, double cy, double rx, double ry, Color col) {
      final paint = Paint()..color = col;
      for (double y = -ry; y < ry; y += p) {
        final k = (y + p / 2) / ry;
        final half = snap(rx * sqrt(max(0.0, 1 - k * k)));
        if (half > 0) {
          canvas.drawRect(
            Rect.fromLTWH(snap(cx) - half, snap(cy + y), half * 2, p),
            paint,
          );
        }
      }
    }

    void boulder(double cx, double y, double rx, double ry) {
      final cy = base + y * u * 0.66;
      final sx = rx * u * 0.82;
      final sy = ry * u * 0.82;
      blob(cx, cy, sx, sy, r1);
      blob(cx - sx * 0.12, cy - sy * 0.14, sx * 0.84, sy * 0.8, r2);
      blob(cx - sx * 0.3, cy - sy * 0.38, sx * 0.42, sy * 0.32, r3);
      blob(cx - sx * 0.4, cy - sy * 0.55, sx * 0.16, sy * 0.12, r4);
    }

    blob(6 * u, base - 110 * u, 82 * u, 140 * u, r0);
    blob(w - 6 * u, base - 124 * u, 90 * u, 152 * u, r0);

    for (final [x, y, rx, ry] in const [
      [18.0, -252.0, 46.0, 58.0],
      [60.0, -178.0, 54.0, 50.0],
      [14.0, -114.0, 58.0, 64.0],
      [98.0, -62.0, 64.0, 40.0],
      [30.0, -28.0, 80.0, 38.0],
    ]) {
      boulder(x * u, y, rx, ry);
    }
    for (final [x, y, rx, ry] in const [
      [24.0, -272.0, 52.0, 70.0],
      [70.0, -192.0, 50.0, 48.0],
      [20.0, -124.0, 64.0, 70.0],
      [112.0, -60.0, 70.0, 40.0],
      [46.0, -26.0, 86.0, 40.0],
    ]) {
      boulder(w - x * u, y, rx, ry);
    }

    void drawCoral(double x, double y, double sz, Color col, Color tip) {
      final colPaint = Paint()..color = col;
      final tipPaint = Paint()..color = tip;
      void grow(double cx, double cy, double len, double ang, int d) {
        final steps = max(1, (len / p).round());
        var nx = cx;
        var ny = cy;
        for (var i = 0; i < steps; i++) {
          nx += cos(ang) * p;
          ny += sin(ang) * p;
          canvas.drawRect(
            Rect.fromLTWH(snap(nx), snap(ny), d > 1 ? p * 2 : p, p),
            colPaint,
          );
        }
        if (d > 0) {
          grow(nx, ny, len * 0.7, ang - 0.42, d - 1);
          grow(nx, ny, len * 0.7, ang + 0.38, d - 1);
        } else {
          canvas.drawRect(
            Rect.fromLTWH(snap(nx) - p / 2, snap(ny) - p / 2, p * 2, p * 2),
            tipPaint,
          );
        }
      }

      for (final a in const [-1.95, -1.57, -1.2]) {
        grow(x, y, sz * u, a, 3);
      }
    }

    drawCoral(w - 74 * u, base - 26 * u, 24, look.coral[0][0], look.coral[0][1]);
    drawCoral(w - 30 * u, base - 38 * u, 16, look.coral[1][0], look.coral[1][1]);
    drawCoral(66 * u, base - 22 * u, 15, look.coral[2][0], look.coral[2][1]);
    drawCoral(34 * u, base - 36 * u, 10, look.coral[3][0], look.coral[3][1]);

    void drawKelp(double x, double height, double phaseOffset) {
      final seg = snap(6 * u) > 0 ? snap(6 * u) : p;
      final k0 = Paint()..color = look.kelp[0];
      final k1 = Paint()..color = look.kelp[1];
      for (var j = 0; j * seg < height * u; j++) {
        final kx = snap(x + sin(time * 1.1 + phaseOffset + j * 0.35) * j * 0.5 * u);
        final ky = snap(base - 12 * u - j * seg);
        canvas.drawRect(Rect.fromLTWH(kx, ky, j < 2 ? p * 2 : p, seg), k0);
        if (j > 1 && j.isEven) {
          canvas.drawRect(
            Rect.fromLTWH(j % 4 != 0 ? kx - p * 2 : kx + p, ky, p * 2, p),
            k1,
          );
        }
      }
    }

    drawKelp(w * 0.24, 96, 0);
    drawKelp(w * 0.27, 70, 1.3);
    drawKelp(w * 0.30, 52, 2.6);
    drawKelp(w * 0.74, 88, 2.1);
    drawKelp(w * 0.71, 62, 0.7);
    drawKelp(w * 0.68, 44, 3.4);

    final haze = 0.9 * (1 - active);
    if (haze > 0.01) {
      final top = base - 90 * u;
      final bottom = base + 70 * u;
      canvas.drawRect(
        Rect.fromLTWH(0, top, w, bottom - top),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, top),
            Offset(0, bottom),
            [
              const Color.fromRGBO(5, 10, 26, 0),
              Color.fromRGBO(5, 10, 26, haze),
              const Color.fromRGBO(5, 10, 26, 0),
            ],
            const [0.0, 0.56, 1.0],
          ),
      );
    }
  }

  void _drawFish(
    Canvas canvas,
    double x,
    double y,
    double s,
    double dir,
    bool glow,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(dir * s, s);
    final paint = Paint()
      ..color = glow ? const Color(0xFF0B515E) : const Color(0xFF031522);
    canvas.drawOval(const Rect.fromLTWH(-8, -3.5, 16, 7), paint);
    final tail = Path()
      ..moveTo(-7, 0)
      ..lineTo(-14, -4)
      ..lineTo(-14, 4)
      ..close();
    canvas.drawPath(tail, paint);
    if (glow) {
      canvas.drawRect(
        const Rect.fromLTWH(4, -1, 1, 1),
        Paint()..color = const Color(0xFF52CDD6),
      );
    }
    canvas.restore();
  }

  void _drawSeaLife(
    Canvas canvas,
    double w,
    double h,
    double Function(double) worldY,
  ) {
    final y = worldY(800);
    if (y > -100 && y < h + 100) {
      for (var i = 0; i < 22; i++) {
        canvas.drawCircle(
          Offset(w * (0.12 + i * 0.034), y + sin(time * 0.7 + i * 0.55) * 22),
          2.2,
          Paint()
            ..color = Color.fromRGBO(77, 227, 255, 0.22 + 0.18 * sin(time * 3 + i)),
        );
      }
    }

    final eyeY = worldY(980);
    if (eyeY > -100 && eyeY < h + 100) {
      for (var i = 0; i < 6; i++) {
        final x = ((time * 14 + i * 110) % (w + 200)) - 100;
        final yy = eyeY + sin(time + i * 2) * 20 + i * 8;
        _drawFish(canvas, x, yy, 0.6, -1, false);
        canvas.drawRect(
          Rect.fromLTWH(x - 1, yy - 1, 2, 2),
          Paint()
            ..color =
                Color.fromRGBO(232, 241, 255, 0.25 + 0.25 * sin(time * 5 + i)),
        );
      }
    }

    final wreckY = worldY(3800);
    if (wreckY > -160 && wreckY < h + 160) {
      canvas.save();
      canvas.translate(w * 0.5, wreckY);
      canvas.rotate(0.06);
      final wreckPaint = Paint()..color = const Color(0xDF040912);
      canvas.drawRect(const Rect.fromLTWH(-108, -8, 137, 22), wreckPaint);
      final bow = Path()
        ..moveTo(-108, -8)
        ..lineTo(-132, 14)
        ..lineTo(-108, 14)
        ..close();
      canvas.drawPath(bow, wreckPaint);
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(-92.0 + i * 34, -22, 8, 14),
          wreckPaint,
        );
      }
      canvas.drawRect(const Rect.fromLTWH(58, -4, 60, 18), wreckPaint);
      canvas.restore();
    }

    final sparkY = worldY(4400);
    if (sparkY > -80 && sparkY < h + 80) {
      for (var i = 0; i < 8; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
            w * (0.05 + i * 0.13) + sin(time * 0.8 + i * 2) * 14,
            sparkY + sin(time * 1.3 + i) * 18 + (i % 3) * 10,
            2,
            2,
          ),
          Paint()
            ..color = Color.fromRGBO(
              255,
              93,
              143,
              0.15 + 0.2 * sin(time * 4 + i * 3),
            ),
        );
      }
    }
  }

  void _drawDropEffect(Canvas canvas, double w, double h, double lHeight) {
    final tier = fx!.tier;
    final x = w / 2 - 24;
    final y = lHeight / 2 - 60;
    if (tier == TierId.deepcut) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(x, y),
            330,
            const [
              Color(0x0002040A),
              Color(0xB802040A),
              Color(0xF502040A),
            ],
            const [0.2, 0.55, 1.0],
          ),
      );
    } else if (tier == TierId.rare) {
      for (var i = 0; i < 9; i++) {
        final xx = x + sin(i * 4 + time) * 55;
        final yy = y + cos(i * 3 + time) * 35;
        final r = 30 + _seed(i) * 50;
        canvas.drawRect(
          Rect.fromLTWH(xx - r, yy - r, r * 2, r * 2),
          Paint()
            ..shader = ui.Gradient.radial(
              Offset(xx, yy),
              r,
              const [Color(0xD03C040E), Color(0x00140006)],
            ),
        );
      }
    }
    if (phase == GamePhase.plunge) {
      canvas.drawRect(
        Rect.fromLTWH(x - 80, y - 112, 160, 160),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(x, y - 32),
            80,
            const [Color(0x244DE3FF), Color(0x004DE3FF)],
          ),
      );
    }
    final count = phase == GamePhase.landed ? 24 : 18;
    for (var i = 0; i < count; i++) {
      final yy = y -
          ((_seed(i + 62) * 180 + time * (phase == GamePhase.landed ? 38 : 24)) %
              180);
      final xx = x + sin(i * 3 + time) * 30;
      _drawBubble(
        canvas,
        xx,
        yy,
        1.5 + _seed(i) * 3,
        phase == GamePhase.landed ? 0.35 : 0.5,
      );
    }
  }

  void _drawBubble(
    Canvas canvas,
    double x,
    double y,
    double r,
    double alpha,
  ) {
    final a = alpha.clamp(0.0, 1.0);
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()
        ..color = Color.fromRGBO(173, 218, 238, a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    if (r > 4) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(x - 1, y - 1), radius: r - 2),
        pi,
        pi * 0.5,
        false,
        Paint()
          ..color = Color.fromRGBO(224, 247, 255, a * 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style, {
    bool alignRight = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = alignRight ? offset.dx - tp.width : offset.dx;
    tp.paint(canvas, Offset(dx, offset.dy));
  }

  String _formatNumber(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  bool shouldRepaint(covariant OceanPainter oldDelegate) => true;
}
