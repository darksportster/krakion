import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:krakion_flutter/controllers/game_controller.dart';
import 'package:krakion_flutter/models/achievements.dart';
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';
import 'package:krakion_flutter/widgets/dialogs.dart';
import 'package:krakion_flutter/widgets/ocean_canvas.dart';
import 'package:krakion_flutter/widgets/paywall_dialog.dart';
import 'package:krakion_flutter/widgets/pixel_frame.dart';
import 'package:krakion_flutter/widgets/results_view.dart';
import 'package:krakion_flutter/widgets/reward_gate_dialog.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
    this.showSplash = true,
  });

  final GameController controller;
  final bool showSplash;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final TextEditingController _answerCtrl = TextEditingController();
  final FocusNode _answerFocus = FocusNode();
  late bool _splashVisible;
  bool _mascotPoked = false;
  AchievementDef? _activeToast;
  GamePhase? _lastPhase;

  @override
  void initState() {
    super.initState();
    _splashVisible = widget.showSplash;
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.boot();
      if (!widget.controller.storage.isTutorialSeen() && !_splashVisible) {
        showTutorialDialog(context, widget.controller);
      }
    });
  }

  void _onControllerChanged() {
    final ctrl = widget.controller;
    if (_answerCtrl.text != ctrl.draftText) {
      _answerCtrl.value = TextEditingValue(
        text: ctrl.draftText,
        selection: TextSelection.collapsed(offset: ctrl.draftText.length),
      );
    }
    if (_lastPhase != ctrl.phase) {
      _lastPhase = ctrl.phase;
      if (ctrl.phase == GamePhase.answering) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _answerFocus.requestFocus();
        });
      }
    }
    if (_activeToast == null && ctrl.pendingBadgeToasts.isNotEmpty) {
      _activeToast = ctrl.pendingBadgeToasts.first;
      ctrl.popBadgeToast();
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _activeToast = null);
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _answerCtrl.dispose();
    _answerFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final phase = ctrl.phase;
        final isUrgent = phase == GamePhase.answering &&
            ctrl.remainingMs <= 3050 &&
            !ctrl.paused;

        return Scaffold(
          backgroundColor: const Color(0xFF050A14),
          body: Stack(
            children: [
              // Animated Pixel Ocean Canvas
              Positioned.fill(
                child: CustomPaint(
                  painter: OceanPainter(
                    time: ctrl.oceanTime,
                    cameraDepth: ctrl.cameraDepth,
                    depth: ctrl.depth,
                    targetDepth: ctrl.targetDepth,
                    active: ctrl.active,
                    phase: phase,
                    look: ctrl.currentLook,
                    lowPower: ctrl.settings.lowPower,
                    particles: ctrl.particles,
                    roundIndex: ctrl.game?.round,
                    fx: ctrl.fx,
                  ),
                ),
              ),

              // Danger glow in final 3 seconds
              if (isUrgent)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          radius: 1.0,
                          colors: [
                            Colors.transparent,
                            const Color(0xFFFF5D8F).withValues(
                              alpha: 0.18 + 0.1 * sin(ctrl.oceanTime * 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // CRT Scanlines
              if (!ctrl.settings.lowPower) const Positioned.fill(child: CrtScanlines()),

              // Main SafeArea UI
              SafeArea(
                child: Column(
                  children: [
                    // Top bar: Menu, HUD, Mute
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: Row(
                        children: [
                          _SquareIconBtn(
                            icon: Icons.menu,
                            tooltip: 'Open menu',
                            onTap: () => showMenuDialog(context, ctrl),
                          ),
                          Expanded(child: KrakionHud(controller: ctrl)),
                          _ProTopBtn(
                            isPro: ctrl.iapService.isPro,
                            onTap: () => showPaywallDialog(context, ctrl),
                          ),
                          const SizedBox(width: 6),
                          _SquareIconBtn(
                            icon: ctrl.settings.muted
                                ? Icons.volume_off
                                : Icons.volume_up,
                            tooltip: ctrl.settings.muted
                                ? 'Turn sound on'
                                : 'Turn sound off',
                            onTap: ctrl.toggleMute,
                          ),
                        ],
                      ),
                    ),

                    // Phase body
                    Expanded(
                      child: switch (phase) {
                        GamePhase.intro => _buildIntro(ctrl),
                        GamePhase.preview ||
                        GamePhase.answering =>
                          _buildQuestionPhase(ctrl),
                        GamePhase.plunge => _buildPlunge(ctrl),
                        GamePhase.landed => _buildLanded(ctrl),
                        GamePhase.done => ResultsView(
                            controller: ctrl,
                            onOpenLogbook: () =>
                                showLogbookDialog(context, ctrl),
                            onOpenGuide: () => showGuideDialog(context, ctrl),
                            onOpenPacks: () => showPacksDialog(context, ctrl),
                          ),
                      },
                    ),
                  ],
                ),
              ),

              // Floating Dive Buddy Mascot (bottom-left on intro/landed)
              if (phase == GamePhase.intro || phase == GamePhase.landed)
                Positioned(
                  left: 16,
                  bottom: 18,
                  child: SafeArea(
                    child: GestureDetector(
                      onTap: () {
                        ctrl.pokeMascot();
                        setState(() => _mascotPoked = true);
                        Future.delayed(const Duration(milliseconds: 900), () {
                          if (mounted) setState(() => _mascotPoked = false);
                        });
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_mascotPoked)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              margin: const EdgeInsets.only(bottom: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xE6050A14),
                                border:
                                    Border.all(color: const Color(0xFF4DE3FF)),
                              ),
                              child: const Text(
                                'blub!',
                                style: TextStyle(
                                  fontFamily: 'VT323',
                                  fontSize: 16,
                                  color: Color(0xFF4DE3FF),
                                ),
                              ),
                            ),
                          AnimatedScale(
                            scale: _mascotPoked ? 1.18 : 1.0,
                            duration: const Duration(milliseconds: 180),
                            child: SvgPicture.asset(
                              ctrl.buddyAssetPath,
                              width: 58,
                              height: 58,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Achievement Toast
              if (_activeToast != null)
                Positioned(
                  top: 64,
                  left: 16,
                  right: 16,
                  child: SafeArea(
                    child: Center(
                      child: PixelFrame(
                        borderColor: const Color(0xFFFFD166),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SvgPicture.asset(
                              _activeToast!.assetPath,
                              width: 36,
                              height: 36,
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'ACHIEVEMENT UNLOCKED',
                                  style: TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 13,
                                    letterSpacing: 1.5,
                                    color: Color(0xFFFFD166),
                                  ),
                                ),
                                Text(
                                  _activeToast!.name,
                                  style: const TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 22,
                                    color: Color(0xFFE8F1FF),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Splash Screen
              if (_splashVisible)
                Positioned.fill(
                  child: KrakionSplashOverlay(
                    onDone: () {
                      setState(() => _splashVisible = false);
                      if (!ctrl.storage.isTutorialSeen()) {
                        showTutorialDialog(context, ctrl);
                      }
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIntro(GameController ctrl) {
    final tagline = switch (ctrl.mode) {
      GameMode.unlimited => 'THE ENDLESS DIVE',
      GameMode.pack => (ctrl.selectedPack ?? 'PACK').toUpperCase(),
      GameMode.daily => 'THE DAILY DIVE',
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          const SizedBox(height: 18),
          Text(
            'KRAKION',
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: 72,
              height: 0.9,
              letterSpacing: 4,
              color: const Color(0xFFE8F1FF),
              shadows: [
                const Shadow(
                  offset: Offset(-3, 3),
                  color: Color(0xFFFF5D8F),
                ),
                Shadow(
                  offset: const Offset(3, -2),
                  color: ctrl.currentLook.accent.withValues(alpha: 0.85),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tagline,
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: 22,
              letterSpacing: 4,
              color: ctrl.currentLook.accent,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Answer 7 prompts · 25 seconds each\nRarer answers sink deeper',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: 18,
              color: Color(0xFF9FD0FF),
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: 260,
            child: ElevatedButton(
              onPressed: ctrl.busy ? null : ctrl.beginDive,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5D8F),
                foregroundColor: const Color(0xFF050A14),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const RoundedRectangleBorder(),
                elevation: 0,
              ),
              child: Text(
                ctrl.busy ? 'DIVING…' : '▼ BEGIN DESCENT ▼',
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 24,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Mode switch
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _ModeChip(
                label: 'Daily dive',
                selected: ctrl.mode == GameMode.daily,
                onTap: () => ctrl.setMode(GameMode.daily),
              ),
              _ModeChip(
                label: '∞ Unlimited',
                selected: ctrl.mode == GameMode.unlimited,
                onTap: () async {
                  if (ctrl.mode == GameMode.unlimited) return;
                  final ok = await ensureModeAccess(
                    context,
                    ctrl,
                    gateKey: 'unlimited',
                    title: 'UNLOCK UNLIMITED',
                    subtitle:
                        'Watch 3 rewarded ads to dive Unlimited, or get Deep Pass.',
                  );
                  if (ok && mounted) ctrl.setMode(GameMode.unlimited);
                },
              ),
              _ModeChip(
                label: 'Themed packs',
                selected: ctrl.mode == GameMode.pack,
                onTap: () => showPacksDialog(context, ctrl),
              ),
            ],
          ),
          const SizedBox(height: 12),

          TextButton(
            onPressed: () => showTutorialDialog(context, ctrl),
            child: const Text(
              'HOW TO PLAY',
              style: TextStyle(
                fontFamily: 'VT323',
                fontSize: 18,
                letterSpacing: 2,
                color: Color(0xFF9FD0FF),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0x404DE3FF)),
              color: const Color(0x99050A14),
            ),
            child: Text(
              ctrl.introBadgeLabel,
              style: const TextStyle(
                fontFamily: 'VT323',
                fontSize: 16,
                letterSpacing: 2,
                color: Color(0xFF8FA3C4),
              ),
            ),
          ),
          if (ctrl.sampleNote) ...[
            const SizedBox(height: 8),
            const Text(
              'Offline practice dive · using bundled sample prompts',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'VT323',
                fontSize: 15,
                color: Color(0xFFFFD166),
              ),
            ),
          ],
          if (ctrl.bootError != null) ...[
            const SizedBox(height: 8),
            Text(
              ctrl.bootError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'VT323',
                fontSize: 17,
                color: Color(0xFFFF5D8F),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuestionPhase(GameController ctrl) {
    final g = ctrl.game;
    if (g == null || g.round >= g.prompts.length) {
      return const SizedBox.shrink();
    }
    final prompt = g.prompts[g.round];
    final isPreview = ctrl.phase == GamePhase.preview;
    final secs =
        isPreview ? ctrl.previewSeconds : ctrl.answeringSeconds;
    final frac = isPreview ? 1.0 : ctrl.timeFraction;
    final isHot = !isPreview && secs <= 3;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 36, 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(height: 4),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: PixelFrame(
                borderColor: const Color(0xFF4DE3FF),
                glowColor: const Color(0xFF4DE3FF),
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'PROMPT ${g.round + 1} OF 7',
                      style: const TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 16,
                        letterSpacing: 3,
                        color: Color(0xFF4DE3FF),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      prompt.text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 30,
                        height: 1.15,
                        color: Color(0xFFE8F1FF),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '▼ rarer answers sink deeper ▼',
                      style: TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 15,
                        letterSpacing: 1.5,
                        color: Color(0xFF8FA3C4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (isPreview)
            PixelFrame(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              borderColor: const Color(0xFFFFD166),
              child: Text(
                'descending · the clock starts in $secs',
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 20,
                  color: Color(0xFFFFD166),
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (ctrl.answerStatus != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        ctrl.answerStatus!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 18,
                          color: ctrl.isCorrectionStatus
                              ? const Color(0xFFFFD166)
                              : ctrl.isChecking
                                  ? const Color(0xFF4DE3FF)
                                  : const Color(0xFFFF5D8F),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      // Circular timer
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: frac,
                              strokeWidth: 4,
                              backgroundColor: const Color(0xFF1A2940),
                              color: isHot
                                  ? const Color(0xFFFF5D8F)
                                  : const Color(0xFF4DE3FF),
                            ),
                            Text(
                              '$secs',
                              style: TextStyle(
                                fontFamily: 'VT323',
                                fontSize: 24,
                                color: isHot
                                    ? const Color(0xFFFF5D8F)
                                    : const Color(0xFFE8F1FF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                              controller: _answerCtrl,
                              focusNode: _answerFocus,
                              enabled: !ctrl.paused,
                              textInputAction: TextInputAction.send,
                              onChanged: ctrl.onAnswerChanged,
                              onSubmitted: (_) => ctrl.submitAnswer(),
                              style: const TextStyle(
                                fontFamily: 'VT323',
                                fontSize: 22,
                                color: Color(0xFFE8F1FF),
                              ),
                              decoration: const InputDecoration(
                                hintText: 'type one answer…',
                                filled: true,
                                fillColor: Color(0xE6050A14),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: frac,
                              minHeight: 4,
                              backgroundColor: const Color(0xFF1A2940),
                              color: isHot
                                  ? const Color(0xFFFF5D8F)
                                  : const Color(0xFF4DE3FF),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed:
                            ctrl.busy || _answerCtrl.text.trim().isEmpty
                                ? null
                                : () => ctrl.submitAnswer(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4DE3FF),
                          foregroundColor: const Color(0xFF050A14),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          shape: const RoundedRectangleBorder(),
                        ),
                        child: const Text(
                          'DIVE',
                          style: TextStyle(
                            fontFamily: 'VT323',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlunge(GameController ctrl) {
    final g = ctrl.game;
    final last = g != null && g.results.isNotEmpty ? g.results.last : null;
    final tier = last?.tier;
    final col = tier != null
        ? kTiers[tier]!.displayColor(colorblind: ctrl.settings.colorblind)
        : const Color(0xFF7D93B8);
    final p = ctrl.fx?.progress ?? 0.0;
    final sway = tier == TierId.plankton
        ? 28 * sin(p * 7) * (1 - 0.25 * p)
        : tier == TierId.tooclever
            ? 7 * sin(p * 42)
            : sin(p * (tier == TierId.krillion ? 24 : 16)) *
                (1 - p) *
                (tier == TierId.krillion ? 24 : 14);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (last?.answer != null)
            Transform.translate(
              offset: Offset(sway, 0),
              child: Transform.rotate(
                angle: sway * 0.01,
                child: PixelFrame(
                  borderColor: col,
                  glowColor: col,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  child: Text(
                    '“${last!.answer!.toUpperCase()}”',
                    style: TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 28,
                      color: col,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
          if (tier != null)
            Column(
              children: TierId.values.map((id) {
                final info = kTiers[id]!;
                final active = (ctrl.fx?.resultDepth ?? 0) -
                        (ctrl.fx?.startDepth ?? 0) >=
                    info.score * 10 * p - 4;
                final tCol =
                    info.displayColor(colorblind: ctrl.settings.colorblind);
                return Opacity(
                  opacity: active ? 1.0 : 0.3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(info.assetPath, width: 20, height: 20),
                        const SizedBox(width: 8),
                        Text(
                          '${info.name.toUpperCase()} · ${info.score}',
                          style: TextStyle(
                            fontFamily: 'VT323',
                            fontSize: 18,
                            color: tCol,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildLanded(GameController ctrl) {
    final g = ctrl.game;
    if (g == null || g.results.isEmpty) return const SizedBox.shrink();
    final r = g.results.last;
    final tier = r.tier;
    final info = tier != null ? kTiers[tier]! : null;
    final col = info?.displayColor(colorblind: ctrl.settings.colorblind) ??
        const Color(0xFF7D93B8);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PixelFrame(
                borderColor: col,
                glowColor: col,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (info != null) ...[
                      SvgPicture.asset(
                        info.assetPath,
                        width: 78,
                        height: 78,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      info?.name.toUpperCase() ?? 'NOTHING LANDED',
                      style: TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 18,
                        letterSpacing: 3,
                        color: col,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      r.answer != null ? '“${r.answer}”' : '—',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 34,
                        color: Color(0xFFE8F1FF),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '+${r.score} PTS${r.score > 0 ? ' · sink ${r.score * 10}m' : ''}',
                      style: TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 22,
                        color: col,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      r.quip ??
                          info?.blurb ??
                          (r.rawAnswer != null
                              ? 'never made it onto the reef.'
                              : 'the clock beat you to it.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 18,
                        color: Color(0xFF9FD0FF),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (ctrl.bonusKindFor(r) != null) ...[
                OutlinedButton(
                  onPressed: ctrl.busy
                      ? null
                      : () async {
                          final err = await ctrl.claimRoundBonus(r);
                          if (err != null && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                          }
                        },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFFFD166)),
                    foregroundColor: const Color(0xFFFFD166),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                  ),
                  child: Text(
                    ctrl.bonusKindFor(r) == 'extend'
                        ? '⏱ +15 SECONDS${ctrl.iapService.isPro ? '' : ' ▶'}'
                        : '↻ SECOND CHANCE${ctrl.iapService.isPro ? '' : ' ▶'}',
                    style: const TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              ElevatedButton(
                onPressed: ctrl.busy ? null : ctrl.nextRound,
                style: ElevatedButton.styleFrom(
                  backgroundColor: col,
                  foregroundColor: const Color(0xFF050A14),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: const RoundedRectangleBorder(),
                ),
                child: Text(
                  g.completed ? 'SURFACE ▲' : 'DESCEND ▼',
                  style: const TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 24,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SquareIconBtn extends StatelessWidget {
  const _SquareIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xCC050A14),
            border: Border.all(color: const Color(0x804DE3FF), width: 1.5),
          ),
          child: Icon(icon, color: const Color(0xFFE8F1FF), size: 22),
        ),
      ),
    );
  }
}

class _ProTopBtn extends StatelessWidget {
  const _ProTopBtn({required this.isPro, required this.onTap});

  final bool isPro;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isPro ? 'Deep Pass active' : 'Unlock Deep Pass',
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isPro ? const Color(0x33FFD166) : const Color(0xCC050A14),
            border: Border.all(
              color: isPro ? const Color(0xFFFFD166) : const Color(0xAAFFD166),
              width: 1.5,
            ),
          ),
          child: Text(
            isPro ? 'PRO ★' : 'PASS',
            style: const TextStyle(
              fontFamily: 'VT323',
              fontSize: 18,
              letterSpacing: 1,
              color: Color(0xFFFFD166),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0x284DE3FF) : const Color(0xAA050A14),
          border: Border.all(
            color: selected ? const Color(0xFF4DE3FF) : const Color(0x557D93B8),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'VT323',
            fontSize: 18,
            color: selected ? const Color(0xFF4DE3FF) : const Color(0xFFE8F1FF),
          ),
        ),
      ),
    );
  }
}
