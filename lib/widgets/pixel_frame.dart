import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:krakion_flutter/controllers/game_controller.dart';
import 'package:krakion_flutter/models/game_models.dart';

class PixelFrame extends StatelessWidget {
  const PixelFrame({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderColor = const Color(0xFF4DE3FF),
    this.backgroundColor = const Color(0xE6050A14),
    this.glowColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color backgroundColor;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          const BoxShadow(
            color: Color(0xFF050A14),
            spreadRadius: 2,
          ),
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withValues(alpha: 0.25),
              blurRadius: 16,
            ),
        ],
      ),
      child: child,
    );
  }
}

class CrtScanlines extends StatelessWidget {
  const CrtScanlines({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _CrtPainter(),
        size: Size.infinite,
      ),
    );
  }
}

class _CrtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x1E000000);
    for (double y = 0; y < size.height; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class KrakionHud extends StatelessWidget {
  const KrakionHud({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final g = controller.game;
    final results = g?.results ?? const <RoundResult>[];
    final roundLabel = g == null
        ? 'SURFACE'
        : (g.completed
            ? 'DIVE COMPLETE'
            : 'PROMPT ${(g.round + 1).clamp(1, 7)} OF 7');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _HudPod(
              label: 'DEPTH',
              value: '${_fmt(controller.depth.round())}m',
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(7, (i) {
                    final done = results.any((r) => r.round == i);
                    final active = g != null && i == g.round && !g.completed;
                    return Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      decoration: BoxDecoration(
                        color: done
                            ? const Color(0xFFFFD166)
                            : active
                                ? const Color(0xFF4DE3FF)
                                : const Color(0xFF26364B),
                        border: Border.all(
                          color: active
                              ? const Color(0xFFE8F1FF)
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 4),
                Text(
                  roundLabel,
                  style: const TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 15,
                    letterSpacing: 1.5,
                    color: Color(0xFF9FD0FF),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            _HudPod(
              label: 'SCORE',
              value: '${controller.visualScore.round()}',
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _HudPod extends StatelessWidget {
  const _HudPod({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return PixelFrame(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      borderColor: const Color(0x804DE3FF),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'VT323',
              fontSize: 13,
              letterSpacing: 2,
              color: Color(0xFF8FA3C4),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'VT323',
              fontSize: 22,
              height: 1.0,
              color: Color(0xFFE8F1FF),
            ),
          ),
        ],
      ),
    );
  }
}

class KrakionSplashOverlay extends StatefulWidget {
  const KrakionSplashOverlay({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<KrakionSplashOverlay> createState() => _KrakionSplashOverlayState();
}

class _KrakionSplashOverlayState extends State<KrakionSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
    _anim.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_dismissed) {
        _dismissed = true;
        widget.onDone();
      }
    });
  }

  void _skip() {
    if (_dismissed) return;
    _dismissed = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _skip,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final p = _anim.value;
          final eased = p < 0.5
              ? 2 * p * p
              : 1 - ((-2 * p + 2) * (-2 * p + 2)) / 2;
          final depthM = (eased * 100).round() * 10;
          final pct = (p * 20).floor() * 5;
          final fade = p > 0.85 ? (1.0 - (p - 0.85) / 0.15) : 1.0;

          return Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF3471C4),
                    Color(0xFF1F4F99),
                    Color(0xFF123370),
                    Color(0xFF0A1D45),
                    Color(0xFF050A14),
                  ],
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 48),
                      child: Column(
                        children: [
                          Text(
                            'KRAKION',
                            style: TextStyle(
                              fontFamily: 'VT323',
                              fontSize: 76,
                              letterSpacing: 4,
                              color: const Color(0xFFE8F1FF),
                              shadows: [
                                const Shadow(
                                  offset: Offset(-3, 3),
                                  color: Color(0xFFFF5D8F),
                                ),
                                Shadow(
                                  offset: const Offset(3, -2),
                                  color: const Color(0xD94DE3FF),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${depthM}m',
                            style: const TextStyle(
                              fontFamily: 'VT323',
                              fontSize: 20,
                              letterSpacing: 4,
                              color: Color(0xFF9FD0FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, (p - 0.5) * 40),
                      child: SvgPicture.asset(
                        'assets/images/krill.svg',
                        width: 120,
                        height: 120,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 48),
                      child: Column(
                        children: [
                          Text(
                            'LOADING $pct%',
                            style: const TextStyle(
                              fontFamily: 'VT323',
                              fontSize: 18,
                              letterSpacing: 4,
                              color: Color(0xFF9FD0FF),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: 246,
                            height: 20,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF050A14),
                              border: Border.all(
                                color: const Color(0xFF4DE3FF),
                                width: 2,
                              ),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: p.clamp(0.0, 1.0),
                                child: Container(
                                  color: const Color(0xFF4DE3FF),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
