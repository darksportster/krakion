import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:krakion_flutter/controllers/game_controller.dart';
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';
import 'package:krakion_flutter/services/rules.dart';
import 'package:krakion_flutter/widgets/pixel_frame.dart';
import 'package:krakion_flutter/widgets/reward_gate_dialog.dart';
import 'package:share_plus/share_plus.dart';
import 'package:yodo1mas/Yodo1MasNativeAd.dart';

class ResultsView extends StatefulWidget {
  const ResultsView({
    super.key,
    required this.controller,
    required this.onOpenLogbook,
    required this.onOpenGuide,
    required this.onOpenPacks,
  });

  final GameController controller;
  final VoidCallback onOpenLogbook;
  final VoidCallback onOpenGuide;
  final VoidCallback onOpenPacks;

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView> {
  final Set<int> _expandedRounds = {};
  final Map<int, String> _searchQueries = {};
  final TextEditingController _suggestionCtrl = TextEditingController();
  bool _copied = false;
  String? _suggestionStatus;
  bool _submittingSuggestion = false;
  int? _selectedRating;
  String? _ratingStatus;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _suggestionCtrl.dispose();
    super.dispose();
  }

  String _resetCountdownText() {
    final g = widget.controller.game;
    if (g == null) return '';
    final diff = max(
      0,
      ((g.resetsAt - DateTime.now().millisecondsSinceEpoch) / 1000).floor(),
    );
    final h = diff ~/ 3600;
    final m = (diff % 3600) ~/ 60;
    final s = diff % 60;
    return 'next dive in $h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final g = ctrl.game;
    if (g == null) return const SizedBox.shrink();

    final score = ctrl.currentScore;
    final band = bandForScore(score);
    final bandColor = kTiers[band.tier]!.displayColor(
      colorblind: ctrl.settings.colorblind,
    );
    final stats = ctrl.storage.computeHistoryStats();
    final review = ctrl.review;

    final subtitle = g.topic != null
        ? '${g.topic} · Game #${g.gameId ?? 1} complete'
        : g.mode == 'practice'
            ? 'Unlimited · Game #${g.gameId ?? 1} complete'
            : g.offline
                ? 'Offline practice dive complete'
                : 'Dive #${g.dayNumber} complete';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: PixelFrame(
            borderColor: bandColor,
            glowColor: bandColor,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'KRAKION',
                      style: TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 22,
                        letterSpacing: 3,
                        color: Color(0xFF4DE3FF),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        subtitle,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 16,
                          color: Color(0xFF8FA3C4),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$score',
                        style: TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 72,
                          height: 0.9,
                          color: bandColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '-${_formatNumber(score * 10)}m',
                        style: const TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 28,
                          color: Color(0xFF9FD0FF),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Distribution chart
                if (review == null)
                  const Text(
                    'Sounding this ocean’s depths…',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 18,
                      color: Color(0xFF8FA3C4),
                    ),
                  )
                else ...[
                  SizedBox(
                    height: 130,
                    child: CustomPaint(
                      painter: _DistributionPainter(
                        bins: review.dist,
                        score: score,
                      ),
                      size: Size.infinite,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    review.betterThan == null || g.mode != 'daily'
                        ? (g.offline
                            ? 'Offline practice dive · connect to compare with other divers.'
                            : g.mode == 'practice'
                                ? 'Unlimited dive · your daily score stays unchanged.'
                                : 'YOUR SCORE · MORE DAILY DIVES NEEDED FOR COMPARISON')
                        : 'BETTER THAN ${review.betterThan}% OF ${review.population} OTHER KRAKION DIVERS',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 16,
                      letterSpacing: 1.2,
                      color: Color(0xFF9FD0FF),
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // Dive Log 7-round chart
                const _SectionRule('DIVE LOG · DEEPER = RARER'),
                const SizedBox(height: 10),
                _DiveLogChart(
                  results: g.results,
                  colorblind: ctrl.settings.colorblind,
                ),
                const SizedBox(height: 20),

                // The Bearing
                const _SectionRule('THE BEARING'),
                const SizedBox(height: 8),
                ...kBands.map((b) {
                  final current = b == band;
                  final col = kTiers[b.tier]!
                      .displayColor(colorblind: ctrl.settings.colorblind);
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: current
                          ? col.withValues(alpha: 0.14)
                          : Colors.transparent,
                      border: current
                          ? Border.all(color: col, width: 1.5)
                          : null,
                    ),
                    child: Row(
                      children: [
                        SvgPicture.asset(
                          kTiers[b.tier]!.assetPath,
                          width: 22,
                          height: 22,
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 68,
                          child: Text(
                            b.min == 450 ? '450+' : '${b.min}–${b.max}',
                            style: TextStyle(
                              fontFamily: 'VT323',
                              fontSize: 18,
                              color: col,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '${b.name}. ${b.text}',
                            style: TextStyle(
                              fontFamily: 'VT323',
                              fontSize: 17,
                              color: current
                                  ? const Color(0xFFE8F1FF)
                                  : const Color(0xFF8FA3C4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),

                // Share actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final txt = buildShareText(
                            game: g,
                            includeLink: ctrl.settings.shareLink,
                          );
                          await Clipboard.setData(ClipboardData(text: txt));
                          if (!mounted) return;
                          setState(() => _copied = true);
                          Future.delayed(const Duration(seconds: 2), () {
                            if (mounted) setState(() => _copied = false);
                          });
                        },
                        child: Text(_copied ? 'Copied ✓' : 'Copy result'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          final txt = buildShareText(
                            game: g,
                            includeLink: ctrl.settings.shareLink,
                          );
                          SharePlus.instance.share(ShareParams(text: txt));
                        },
                        child: const Text('Share…'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Mode navigation
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (g.topic != null)
                      OutlinedButton(
                        onPressed: widget.onOpenPacks,
                        child: const Text('THEMED PACKS ▾'),
                      )
                    else
                      OutlinedButton(
                        onPressed: () async {
                          final ok = await ensureModeAccess(
                            context,
                            ctrl,
                            gateKey: 'unlimited',
                            title: 'UNLOCK UNLIMITED',
                            subtitle:
                                'Watch 3 rewarded ads to dive Unlimited, or get Deep Pass.',
                          );
                          if (ok) {
                            ctrl.setMode(GameMode.unlimited);
                            ctrl.beginDive();
                          }
                        },
                        child: const Text('KEEP DIVING ∞'),
                      ),
                    OutlinedButton(
                      onPressed: widget.onOpenLogbook,
                      child: const Text('STATISTICS'),
                    ),
                    OutlinedButton(
                      onPressed: widget.onOpenGuide,
                      child: const Text('GUIDE & DOCS →'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Native Ad (Results screen only, hidden for Deep Pass)
                if (!ctrl.iapService.isPro && !g.offline)
                  const _ResultsNativeAdCard(),

                // The Catch - Answer review
                const _SectionRule('THE CATCH · TAP A ROUND FOR EVERY ANSWER'),
                const SizedBox(height: 8),
                ...List.generate(g.results.length, (i) {
                  final r = g.results[i];
                  final tier = r.tier;
                  final dotColor = tier != null
                      ? kTiers[tier]!
                          .displayColor(colorblind: ctrl.settings.colorblind)
                      : const Color(0xFF43556B);
                  final expanded = _expandedRounds.contains(i);
                  final promptText = i < g.prompts.length
                      ? g.prompts[i].text
                      : (r.promptText ?? 'Prompt ${i + 1}');

                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: dotColor.withValues(alpha: 0.45),
                      ),
                      color: const Color(0x88081224),
                    ),
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (expanded) {
                                _expandedRounds.remove(i);
                              } else {
                                _expandedRounds.add(i);
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 20,
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontFamily: 'VT323',
                                      fontSize: 18,
                                      color: Color(0xFF8FA3C4),
                                    ),
                                  ),
                                ),
                                if (tier != null)
                                  SvgPicture.asset(
                                    kTiers[tier]!.assetPath,
                                    width: 22,
                                    height: 22,
                                  )
                                else
                                  const Text('⬛',
                                      style: TextStyle(fontSize: 16)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        promptText,
                                        style: const TextStyle(
                                          fontFamily: 'VT323',
                                          fontSize: 18,
                                          color: Color(0xFFE8F1FF),
                                        ),
                                      ),
                                      Text(
                                        r.answer ?? '—',
                                        style: TextStyle(
                                          fontFamily: 'VT323',
                                          fontSize: 16,
                                          color: dotColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${r.score}',
                                  style: TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 22,
                                    color: dotColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  expanded ? '−' : '+',
                                  style: const TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 22,
                                    color: Color(0xFF8FA3C4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (expanded)
                          _buildExpandedAnswers(i, r.answer, review, ctrl),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),

                // Statistics summary
                const _SectionRule('STATISTICS'),
                const SizedBox(height: 6),
                Text(
                  g.mode == 'daily'
                      ? 'streak ${stats.currentStreak} · played ${stats.daily.length} · avg ${stats.averageDailyScore} · best ${stats.bestDailyScore}'
                      : 'unlimited · games ${stats.unlimited.length} · avg ${stats.averageUnlimitedScore} · best ${stats.bestUnlimitedScore}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 18,
                    color: Color(0xFF9FD0FF),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _resetCountdownText(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 16,
                    color: Color(0xFF8FA3C4),
                  ),
                ),
                const SizedBox(height: 18),

                // Suggestion form
                if (!g.offline) ...[
                  const Text(
                    'got an idea for a question? tell us what to ask',
                    style: TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 16,
                      color: Color(0xFF8FA3C4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _suggestionCtrl,
                          maxLength: 1000,
                          style: const TextStyle(
                            fontFamily: 'VT323',
                            fontSize: 18,
                            color: Color(0xFFE8F1FF),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'name a type of cloud…',
                            counterText: '',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _submittingSuggestion
                            ? null
                            : () async {
                                final text = _suggestionCtrl.text.trim();
                                if (text.isEmpty) return;
                                setState(() => _submittingSuggestion = true);
                                try {
                                  await ctrl.api.post('feedback', {
                                    'kind': 'suggestion',
                                    'text': text,
                                  });
                                  _suggestionCtrl.clear();
                                  if (mounted) {
                                    setState(() =>
                                        _suggestionStatus = 'Thanks — noted.');
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    setState(
                                        () => _suggestionStatus = e.toString());
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(
                                        () => _submittingSuggestion = false);
                                  }
                                }
                              },
                        child: const Text('submit'),
                      ),
                    ],
                  ),
                  if (_suggestionStatus != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _suggestionStatus!,
                        style: const TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 15,
                          color: Color(0xFF9FD0FF),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const Text(
                    'how was that dive? 1 = meh · 5 = great',
                    style: TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 16,
                      color: Color(0xFF8FA3C4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (idx) {
                      final n = idx + 1;
                      final selected = _selectedRating == n;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(42, 36),
                            padding: EdgeInsets.zero,
                            backgroundColor: selected
                                ? const Color(0x334DE3FF)
                                : Colors.transparent,
                            side: BorderSide(
                              color: selected
                                  ? const Color(0xFF4DE3FF)
                                  : const Color(0xFF3E526E),
                            ),
                          ),
                          onPressed: () async {
                            setState(() => _selectedRating = n);
                            try {
                              await ctrl.api.post('feedback', {
                                'kind': 'rating',
                                'text': '$n',
                              });
                              if (mounted) {
                                setState(() => _ratingStatus =
                                    'Thanks for the feedback.');
                              }
                              unawaited(ctrl.reviewService.requestNativeReview());
                            } catch (e) {
                              if (mounted) {
                                setState(() => _ratingStatus = e.toString());
                              }
                            }
                          },
                          child: Text('$n'),
                        ),
                      );
                    }),
                  ),
                  if (_ratingStatus != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _ratingStatus!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 15,
                          color: Color(0xFF9FD0FF),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedAnswers(
    int roundIndex,
    String? ownAnswer,
    ReviewData? review,
    GameController ctrl,
  ) {
    if (review == null || roundIndex >= review.prompts.length) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: Text(
          'Loading accepted answers…',
          style: TextStyle(
            fontFamily: 'VT323',
            fontSize: 16,
            color: Color(0xFF8FA3C4),
          ),
        ),
      );
    }

    final answers = review.prompts[roundIndex].answers;
    final q = (_searchQueries[roundIndex] ?? '').toLowerCase();
    final filtered = q.isEmpty
        ? answers
        : answers.where((a) => a.answer.toLowerCase().contains(q)).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
      color: const Color(0x66050A14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (answers.length > 30) ...[
            TextField(
              onChanged: (val) =>
                  setState(() => _searchQueries[roundIndex] = val),
              style: const TextStyle(
                fontFamily: 'VT323',
                fontSize: 17,
                color: Color(0xFFE8F1FF),
              ),
              decoration: InputDecoration(
                hintText: 'search ${answers.length} answers…',
                isDense: true,
              ),
            ),
            const SizedBox(height: 6),
          ],
          ...filtered.map((a) {
            final col = kTiers[a.tier]!
                .displayColor(colorblind: ctrl.settings.colorblind);
            final isYou = a.answer == ownAnswer;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 17,
                          color: col,
                        ),
                        children: [
                          TextSpan(text: a.answer),
                          if (isYou)
                            const TextSpan(
                              text: '  YOU',
                              style: TextStyle(
                                color: Color(0xFFFF5D8F),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          if (a.quip != null)
                            TextSpan(
                              text: ' — ${a.quip}',
                              style: const TextStyle(color: Color(0xFF8FA3C4)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    '+${a.score}',
                    style: TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 17,
                      color: col,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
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
}

class _SectionRule extends StatelessWidget {
  const _SectionRule(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: const Color(0x407D93B8))),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'VT323',
                fontSize: 15,
                letterSpacing: 1.5,
                color: Color(0xFF8FA3C4),
              ),
            ),
          ),
        ),
        Expanded(child: Container(height: 1, color: const Color(0x407D93B8))),
      ],
    );
  }
}

class _DiveLogChart extends StatelessWidget {
  const _DiveLogChart({required this.results, required this.colorblind});

  final List<RoundResult> results;
  final bool colorblind;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(7, (i) {
          final r = i < results.length ? results[i] : null;
          final tier = r?.tier;
          final drop = tier != null ? kTiers[tier]!.chartDropPercent : 0.03;
          final col = tier != null
              ? kTiers[tier]!.displayColor(colorblind: colorblind)
              : const Color(0xFF43556B);
          return Expanded(
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stemH = (constraints.maxHeight - 28) * drop;
                      return Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Positioned(
                            top: 0,
                            child: Container(
                              width: 2,
                              height: stemH,
                              color: col.withValues(alpha: 0.65),
                            ),
                          ),
                          Positioned(
                            top: stemH,
                            child: tier != null
                                ? SvgPicture.asset(
                                    kTiers[tier]!.assetPath,
                                    width: 24,
                                    height: 24,
                                  )
                                : const Text('⬛',
                                    style: TextStyle(fontSize: 14)),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Text(
                  '${i + 1}',
                  style: const TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 15,
                    color: Color(0xFF8FA3C4),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _DistributionPainter extends CustomPainter {
  _DistributionPainter({required this.bins, required this.score});

  final List<int> bins;
  final int score;

  @override
  void paint(Canvas canvas, Size size) {
    final raw = bins.isNotEmpty ? bins : List<int>.filled(71, 0);
    final smoothed = List<double>.generate(raw.length, (i) {
      var sum = 0.0;
      for (var j = 0; j < raw.length; j++) {
        sum += raw[j] * exp(-0.5 * pow((i - j) / 2.2, 2));
      }
      return sum;
    });

    final maxVal = smoothed.fold<double>(1.0, (a, b) => max(a, b));
    const topPad = 14.0;
    final baseline = size.height - 24.0;
    final w = size.width;

    final linePath = Path();
    final fillPath = Path();
    final pts = <Offset>[];
    for (var i = 0; i < smoothed.length; i++) {
      final x = i * w / max(1, smoothed.length - 1);
      final y = baseline - (smoothed[i] / maxVal) * (baseline - topPad);
      pts.add(Offset(x, y));
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath
      ..lineTo(w, baseline)
      ..lineTo(0, baseline)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()..color = const Color(0x254DE3FF),
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = const Color(0xFF4DE3FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final axisPaint = Paint()
      ..color = const Color(0x557D93B8)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, baseline), Offset(w, baseline), axisPaint);

    for (var i = 0; i <= 7; i++) {
      final tx = i * w / 7;
      canvas.drawLine(
        Offset(tx, baseline),
        Offset(tx, baseline + 5),
        axisPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${i * 100}',
          style: const TextStyle(
            fontFamily: 'VT323',
            fontSize: 13,
            color: Color(0xFF7D93B8),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((tx - tp.width / 2).clamp(0, w - tp.width), baseline + 6));
    }

    final ux = (score / 700.0 * w).clamp(0.0, w);
    final idx = ((score / 700.0) * (pts.length - 1))
        .round()
        .clamp(0, pts.length - 1);
    final uy = pts[idx].dy;

    canvas.drawLine(
      Offset(ux, baseline),
      Offset(ux, uy),
      Paint()
        ..color = const Color(0xFFFF5D8F)
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      Offset(ux, uy),
      4,
      Paint()..color = const Color(0xFFFF5D8F),
    );
    final youTp = TextPainter(
      text: const TextSpan(
        text: 'YOU',
        style: TextStyle(
          fontFamily: 'VT323',
          fontSize: 14,
          letterSpacing: 1.5,
          color: Color(0xFFFF5D8F),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    youTp.paint(
      canvas,
      Offset(
        (ux - youTp.width / 2).clamp(0, w - youTp.width),
        uy - 16,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _DistributionPainter oldDelegate) =>
      oldDelegate.score != score || oldDelegate.bins != bins;
}

class _ResultsNativeAdCard extends StatefulWidget {
  const _ResultsNativeAdCard();

  @override
  State<_ResultsNativeAdCard> createState() => _ResultsNativeAdCardState();
}

class _ResultsNativeAdCardState extends State<_ResultsNativeAdCard> {
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = !kIsWeb && (Platform.isIOS || Platform.isAndroid);
    if (!isMobile || _hidden) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xCC081224),
            border: Border.all(color: const Color(0x404DE3FF)),
          ),
          child: Yodo1MASNativeAd(
            size: NativeSize.NativeSmall,
            backgroundColor: '#081224',
            onLoadFailed: (_) {
              if (mounted) setState(() => _hidden = true);
            },
            onClosed: () {
              if (mounted) setState(() => _hidden = true);
            },
          ),
        ),
      ),
    );
  }
}
