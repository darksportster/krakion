import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:krakion_flutter/models/achievements.dart';
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';
import 'package:krakion_flutter/services/ad_service.dart';
import 'package:krakion_flutter/services/api_client.dart';
import 'package:krakion_flutter/services/demo_bank.dart';
import 'package:krakion_flutter/services/iap_service.dart';
import 'package:krakion_flutter/services/review_service.dart';
import 'package:krakion_flutter/services/rules.dart';
import 'package:krakion_flutter/services/sound_service.dart';
import 'package:krakion_flutter/services/storage_service.dart';
import 'package:krakion_flutter/theme/pack_themes.dart';
import 'package:krakion_flutter/widgets/ocean_canvas.dart';

class GameController extends ChangeNotifier {
  GameController({
    required this.storage,
    required this.api,
    required this.sound,
    ReviewService? reviewService,
    IapService? iapService,
    AdService? adService,
  })  : reviewService = reviewService ?? ReviewService(storage),
        iapService = iapService ?? IapService(storage: storage, api: api) {
    this.adService = adService ?? AdService(isAdsRemoved: () => this.iapService.isPro);
    settings = storage.loadSettings();
    sound.muted = settings.muted;
    cachedTopics = storage.loadCachedTopics();
    _initFrameLoop();
  }

  final StorageService storage;
  final KrakionApiClient api;
  final SoundService sound;
  final ReviewService reviewService;
  final IapService iapService;
  late final AdService adService;
  final OfflineDiveEngine _offlineEngine = OfflineDiveEngine();

  late AppSettings settings;
  GameMode mode = GameMode.daily;
  String? selectedPack;
  List<TopicPack>? cachedTopics;

  GamePhase phase = GamePhase.intro;
  GameState? game;
  ReviewData? review;
  int? todayDayNumber;
  String? todayDate;
  int? unlimitedCount;
  bool offline = false;
  bool busy = false;
  bool paused = false;
  String? bootError;
  bool sampleNote = false;

  // Timer & clock sync
  int _clockAtServer = 0;
  int _lastTickSecond = -1;
  bool _autoSent = false;
  Timer? _tickTimer;

  // Answering state
  String draftText = '';
  String? correction;
  String? correctedFrom;
  String? answerStatus;
  bool isChecking = false;
  bool isCorrectionStatus = false;
  int shakeNonce = 0;
  int flashNonce = 0;
  Color? flashColor;

  // Plunge & score animation
  double oceanTime = 0;
  double depth = 0;
  double targetDepth = 0;
  double cameraDepth = -45;
  double cameraTarget = -45;
  double active = 0;
  double targetActive = 0;
  double visualScore = 0;
  double roundBase = 0;
  OceanDropFx? fx;
  final List<OceanParticle> particles = [];
  final List<AchievementDef> pendingBadgeToasts = [];

  double? _camFrom;
  int? _camStartMs;
  int _camDurationMs = 0;
  Curve _camCurve = Curves.easeInOutCubic;

  int get currentScore =>
      game?.results.fold<int>(0, (s, r) => s + r.score) ?? 0;

  bool get isBuddyGold =>
      game?.results.any((r) => r.tier == TierId.krillion) ?? false;

  OceanThemeLook get currentLook => lookForPack(selectedPack);

  String get buddyAssetPath {
    if (settings.buddy == 'krill' && isBuddyGold) {
      return 'assets/images/krill-gold.svg';
    }
    return kBuddyOptions
        .firstWhere(
          (b) => b.id == settings.buddy,
          orElse: () => kBuddyOptions.first,
        )
        .assetPath;
  }

  String get introBadgeLabel {
    if (offline) return 'OFFLINE';
    if (mode == GameMode.unlimited) {
      if (game?.gameId != null) return 'GAME #${game!.gameId}';
      if (unlimitedCount != null) {
        return '∞ $unlimitedCount ${unlimitedCount == 1 ? 'GAME' : 'GAMES'}';
      }
      return 'GAME …';
    }
    if (todayDayNumber != null) return 'DIVE #$todayDayNumber';
    return 'DIVE …';
  }

  int get serverNow => DateTime.now().millisecondsSinceEpoch + _clockAtServer;

  int get remainingMs {
    final g = game;
    if (g == null || g.roundStart == null) return kRoundMs;
    return g.roundStart! + kRoundMs - serverNow;
  }

  int get previewSeconds {
    final g = game;
    if (g == null || g.roundStart == null) return 3;
    return max(1, ((g.roundStart! - serverNow) / 1000).ceil());
  }

  int get answeringSeconds => max(0, (remainingMs / 1000).ceil());

  double get timeFraction => (remainingMs / kRoundMs).clamp(0.0, 1.0);

  void _initFrameLoop() {
    _tickTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      final dt = settings.lowPower ? 0.05 : 0.033;
      oceanTime += dt;
      active = active + (targetActive - active) * (1 - exp(-3.6 * dt));

      if (_camStartMs != null) {
        final elapsed = DateTime.now().millisecondsSinceEpoch - _camStartMs!;
        final t = (elapsed / max(1, _camDurationMs)).clamp(0.0, 1.0);
        final eased = _camCurve.transform(t);
        cameraDepth = _camFrom! + (cameraTarget - _camFrom!) * eased;
        if (t >= 1.0) {
          _camStartMs = null;
        }
      }

      for (final p in particles) {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        if (!p.bubble) p.vy += 90 * dt;
        p.life -= dt * 0.65;
      }
      particles.removeWhere((p) => p.life <= 0);

      _tickGameClock();
      notifyListeners();
    });
  }

  void _tickGameClock() {
    if (game == null ||
        paused ||
        (phase != GamePhase.preview && phase != GamePhase.answering)) {
      return;
    }
    final rs = game!.roundStart;
    if (rs == null) return;
    final rem = rs + kRoundMs - serverNow;
    if (serverNow < rs) {
      if (phase != GamePhase.preview) {
        phase = GamePhase.preview;
      }
    } else {
      if (phase == GamePhase.preview) {
        phase = GamePhase.answering;
      }
      final secs = max(0, (rem / 1000).ceil());
      if (secs > 0 && secs <= 3 && secs != _lastTickSecond) {
        _lastTickSecond = secs;
        sound.playEvent('tick');
        _hapticTick();
      }
      if (rem <= 0 && !_autoSent && !busy) {
        _autoSent = true;
        unawaited(submitAnswer(timeout: true));
      }
    }
  }

  Future<void> boot() async {
    bootError = null;
    offline = false;
    unawaited(iapService.init());
    adService.init();
    await _offlineEngine.ensureLoaded();
    if (cachedTopics == null && _offlineEngine.bundledTopics.isNotEmpty) {
      cachedTopics = _offlineEngine.bundledTopics;
    }
    notifyListeners();
    try {
      final todayRes = await api.get('today');
      todayDayNumber = (todayRes['dayNumber'] as num?)?.toInt();
      todayDate = todayRes['date']?.toString();
      sampleNote = todayRes['sample'] == true && mode == GameMode.daily;

      if (mode == GameMode.pack) {
        await loadTopics().catchError((_) => null);
      } else if (mode == GameMode.unlimited) {
        final info = await api.get('unlimited');
        unlimitedCount = (info['count'] as num?)?.toInt();
      }

      final saved = storage.loadSavedRun();
      if (game == null &&
          saved != null &&
          saved.date == todayDate &&
          saved.runId.isNotEmpty) {
        final matchesMode = switch (mode) {
          GameMode.pack => saved.topic == selectedPack,
          GameMode.unlimited =>
            saved.mode == 'practice' && saved.topic == null,
          GameMode.daily => saved.mode != 'practice',
        };
        if (matchesMode) {
          try {
            final stateJson = await api.get(
              'state?run=${Uri.encodeComponent(saved.runId)}',
            );
            _setGame(GameState.fromJson(stateJson));
            if (game!.pausedAt != null && !game!.completed) {
              final unpaused = await api.post('pause', {
                'runId': game!.runId,
                'paused': false,
              });
              _setGame(GameState.fromJson(unpaused));
            }
            if (game!.completed) {
              await _showResults();
            } else if (game!.roundStart == null && game!.results.isNotEmpty) {
              _showLanding(game!.results.last);
            } else {
              _showRound();
            }
          } catch (_) {
            await storage.saveRun(null);
          }
        }
      }
    } on ApiException catch (e) {
      if (e.offline) {
        offline = true;
        sampleNote = true;
      } else {
        bootError = e.message;
      }
    } catch (e) {
      bootError = e.toString();
    }
    notifyListeners();
  }

  Future<List<TopicPack>?> loadTopics() async {
    try {
      final res = await api.get('topics');
      final list = (res['topics'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TopicPack.fromJson)
          .toList();
      cachedTopics = list;
      await storage.saveCachedTopics(list);
      notifyListeners();
      return list;
    } catch (_) {
      return cachedTopics;
    }
  }

  void setMode(GameMode nextMode, {String? packId}) {
    if (busy) return;
    if (nextMode == mode && (nextMode != GameMode.pack || packId == selectedPack)) {
      return;
    }
    mode = nextMode;
    selectedPack = nextMode == GameMode.pack ? packId : null;
    game = null;
    review = null;
    paused = false;
    correction = null;
    correctedFrom = null;
    answerStatus = null;
    visualScore = 0;
    fx = null;
    depth = 0;
    targetDepth = 0;
    _setPhase(GamePhase.intro);
    notifyListeners();
    unawaited(boot());
  }

  Future<void> beginDive() async {
    if (busy) return;
    busy = true;
    bootError = null;
    notifyListeners();

    if (offline) {
      try {
        await api.get('today');
        offline = false;
      } catch (_) {}
    }

    try {
      GameState started;
      if (offline) {
        await _offlineEngine.ensureLoaded();
        started = _offlineEngine.start(mode: mode, topic: selectedPack);
      } else {
        final payload = <String, dynamic>{
          'practice': mode != GameMode.daily,
          'gameId': null,
          if (mode == GameMode.pack && selectedPack != null) ...{
            'unlimited': true,
            'topic': selectedPack,
          },
        };
        final res = await api.post('start', payload);
        started = GameState.fromJson(res);
      }
      _setGame(started);
      if (game!.pausedAt != null && !game!.completed) {
        final res = await api.post('pause', {
          'runId': game!.runId,
          'paused': false,
        });
        _setGame(GameState.fromJson(res));
      }
      unawaited(sound.playEvent('begin'));
      targetActive = 1;
      review = null;
      if (game!.completed) {
        await _showResults();
      } else if (game!.roundStart == null && game!.results.isNotEmpty) {
        _showLanding(game!.results.last);
      } else {
        _showRound();
      }
    } on ApiException catch (e) {
      _setPhase(GamePhase.intro);
      if (e.offline) {
        offline = true;
        sampleNote = true;
        bootError = 'No connection. Tap begin for an offline practice dive.';
      } else {
        bootError = e.message;
      }
    } catch (e) {
      _setPhase(GamePhase.intro);
      bootError = e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void _setGame(GameState state) {
    game = state;
    _clockAtServer = state.serverNow - DateTime.now().millisecondsSinceEpoch;
    visualScore =
        state.results.fold<int>(0, (sum, r) => sum + r.score).toDouble();
    unawaited(storage.saveRun(state));
  }

  void _setPhase(GamePhase nextPhase) {
    phase = nextPhase;
    targetActive =
        (nextPhase == GamePhase.intro || nextPhase == GamePhase.done) ? 0 : 1;
    if (nextPhase == GamePhase.intro) {
      _moveCamera(-45, durationMs: 700);
    }
  }

  void _moveCamera(
    double to, {
    int durationMs = 2200,
    Curve curve = Curves.easeInOutCubic,
  }) {
    cameraTarget = to;
    _camFrom = cameraDepth;
    _camStartMs = DateTime.now().millisecondsSinceEpoch;
    _camDurationMs = durationMs;
    _camCurve = curve;
  }

  void _showRound() {
    _setPhase(GamePhase.preview);
    correction = null;
    correctedFrom = null;
    _autoSent = false;
    _lastTickSecond = -1;
    answerStatus = null;
    isCorrectionStatus = false;
    isChecking = false;
    fx = null;

    final g = game!;
    final existingScore = g.results
        .where((r) => r.round == g.round)
        .fold<int>(0, (s, r) => s + r.score);
    final base = (currentScore - existingScore) * 10.0;
    depth = base;
    targetDepth = base;
    roundBase = base;
    draftText = storage.loadDraft(g.runId, g.round);
    _moveCamera(base + 120, durationMs: 2200);
    notifyListeners();
  }

  void onAnswerChanged(String text) {
    draftText = text;
    if (game != null) {
      unawaited(storage.saveDraft(game!.runId, game!.round, text));
    }
    if (correction != text) {
      correction = null;
      if (isCorrectionStatus) {
        answerStatus = null;
        isCorrectionStatus = false;
      }
    }
    _hapticType();
    notifyListeners();
  }

  Future<void> submitAnswer({bool timeout = false}) async {
    final g = game;
    if (g == null ||
        busy ||
        paused ||
        (phase != GamePhase.preview && phase != GamePhase.answering)) {
      return;
    }
    final raw = draftText.trim();
    if (raw.isEmpty && !timeout) return;

    busy = true;
    if (!timeout) {
      isChecking = true;
      answerStatus = 'checking…';
      isCorrectionStatus = false;
    }
    notifyListeners();

    try {
      Map<String, dynamic> response;
      if (g.offline) {
        final offRes = _offlineEngine.submitAnswer(
          runId: g.runId,
          round: g.round,
          answer: raw,
          timeout: timeout,
          confirm: correction == raw,
          literal: raw == correctedFrom,
          previewCorrection: settings.corrections,
        );
        response = {
          if (offRes['rejected'] == true) 'rejected': true,
          if (offRes['message'] != null) 'message': offRes['message'],
          if (offRes['correction'] != null) 'correction': offRes['correction'],
          if (offRes['alreadyScored'] == true) 'alreadyScored': true,
          if (offRes['result'] != null) 'result': offRes['result'],
          if (offRes['state'] != null) 'state': offRes['state'],
        };
      } else {
        response = await api.post('answer', {
          'runId': g.runId,
          'round': g.round,
          'answer': raw,
          'timeout': timeout,
          'confirm': correction == raw,
          'literal': raw == correctedFrom,
          'previewCorrection': settings.corrections,
        });
      }

      if (response['roundStart'] is num && response['serverNow'] is num) {
        final newStart = (response['roundStart'] as num).toInt();
        final newNow = (response['serverNow'] as num).toInt();
        final gained = g.roundStart != null ? newStart - g.roundStart! : 0;
        game = GameState(
          date: g.date,
          dayNumber: g.dayNumber,
          gameId: g.gameId,
          topic: g.topic,
          sample: g.sample,
          source: g.source,
          resetsAt: g.resetsAt,
          prompts: g.prompts,
          runId: g.runId,
          mode: g.mode,
          offline: g.offline,
          round: g.round,
          roundStart: newStart,
          pausedAt: g.pausedAt,
          serverNow: newNow,
          completed: g.completed,
          results: g.results,
          score: g.score,
        );
        _clockAtServer = newNow - DateTime.now().millisecondsSinceEpoch;
        if (response['rejected'] == true && gained >= 1000) {
          response['message'] =
              '${response['message']} · +${(gained / 1000).round()}s back';
        }
      }

      if (response['rejected'] == true) {
        answerStatus = response['message']?.toString() ?? 'no echo. try again';
        isCorrectionStatus = false;
        isChecking = false;
        unawaited(sound.playEvent('reject'));
        _hapticReject();
        shakeNonce++;
        if (settings.clearRejected) {
          draftText = '';
        }
        correction = null;
      } else if (response['correction'] is String) {
        correction = response['correction'] as String;
        correctedFrom = raw;
        answerStatus =
            '“$raw” → corrects to “$correction”\nsubmit again to confirm · or edit';
        isCorrectionStatus = true;
        isChecking = false;
        draftText = correction!;
        await storage.saveDraft(g.runId, g.round, correction!);
      } else if (response['alreadyScored'] == true) {
        final nextState = response['state'] is GameState
            ? response['state'] as GameState
            : GameState.fromJson(response['state'] as Map<String, dynamic>);
        _setGame(nextState);
        if (game!.completed) {
          await _showResults();
        } else if (game!.roundStart == null) {
          _showLanding(game!.results.last);
        } else {
          _showRound();
        }
      } else {
        final result = response['result'] is RoundResult
            ? response['result'] as RoundResult
            : RoundResult.fromJson(response['result'] as Map<String, dynamic>);
        final nextState = response['state'] is GameState
            ? response['state'] as GameState
            : GameState.fromJson(response['state'] as Map<String, dynamic>);
        final oldScore = currentScore -
            (g.results
                .where((r) => r.round == result.round)
                .fold<int>(0, (s, r) => s + r.score));
        _setGame(nextState);
        unawaited(sound.playEvent('submit'));
        await _plunge(result, oldScore);
      }
    } catch (e) {
      answerStatus = e.toString();
      isCorrectionStatus = false;
    } finally {
      isChecking = false;
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _plunge(RoundResult result, int oldScore) async {
    _setPhase(GamePhase.plunge);
    visualScore = oldScore.toDouble();
    final tier = result.tier;
    final durationMs = tier != null ? kTiers[tier]!.dropDurationMs : 900;

    if (tier != null) {
      unawaited(sound.playEvent('sink'));
    } else {
      unawaited(sound.playEvent('miss'));
      _hapticMiss();
      shakeNonce++;
    }

    final oldDepth = oldScore * 10.0;
    final targetScoreDepth = oldDepth + result.score * 10.0;
    final started = DateTime.now().millisecondsSinceEpoch;
    final completer = Completer<void>();

    Timer.periodic(const Duration(milliseconds: 16), (timer) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - started;
      final p = (elapsed / durationMs).clamp(0.0, 1.0);
      final eased = tier == TierId.plankton
          ? (1 - cos(pi * p)) / 2
          : Curves.easeInOutCubic.transform(p);

      fx = OceanDropFx(
        tier: tier,
        progress: p,
        startDepth: oldDepth,
        resultDepth: targetScoreDepth,
      );
      cameraDepth =
          oldDepth + 120 + (targetScoreDepth + 30 - (oldDepth + 120)) * eased;
      cameraTarget = targetScoreDepth + 30;
      depth = tier == TierId.krillion
          ? oldDepth
          : oldDepth + (targetScoreDepth - oldDepth) * eased;
      targetDepth = targetScoreDepth;
      notifyListeners();

      if (p >= 1.0) {
        timer.cancel();
        cameraDepth = cameraTarget;
        completer.complete();
      }
    });

    await completer.future;
    _hapticLand(tier);
    _showLanding(result, oldScore: oldScore);
  }

  void _showLanding(RoundResult result, {int? oldScore}) {
    final prevScore = oldScore ?? (currentScore - result.score);
    _setPhase(GamePhase.landed);
    final tier = result.tier;
    if (tier != null) {
      unawaited(sound.playEvent(tier.name));
    }
    targetDepth = currentScore * 10.0;
    fx ??= OceanDropFx(
      tier: tier,
      progress: 1.0,
      startDepth: prevScore * 10.0,
      resultDepth: targetDepth,
    );
    _moveCamera(targetDepth + 30, durationMs: 500);
    visualScore = prevScore.toDouble();

    if (result.score >= 60 && tier != null) {
      _burst(kTiers[tier]!.color, result.score == 100 ? 36 : 22);
      flashColor = kTiers[tier]!.color;
      flashNonce++;
    }
    if (tier == TierId.rare || tier == TierId.tooclever) {
      shakeNonce++;
    }

    _animateScore(prevScore.toDouble(), currentScore.toDouble(),
        gold: tier == TierId.krillion);
    notifyListeners();
  }

  void _animateScore(double from, double to, {bool gold = false}) {
    final durationMs = gold ? 1100 : 700;
    final delayMs = gold ? 900 : 0;
    Future.delayed(Duration(milliseconds: delayMs), () {
      if (phase != GamePhase.landed) return;
      if (gold) {
        _burst(const Color(0xFFFFD166), 42);
      }
      final started = DateTime.now().millisecondsSinceEpoch;
      Timer.periodic(const Duration(milliseconds: 16), (timer) {
        if (phase != GamePhase.landed) {
          timer.cancel();
          return;
        }
        final p = ((DateTime.now().millisecondsSinceEpoch - started) / durationMs)
            .clamp(0.0, 1.0);
        final eased = 1 - pow(1 - p, 4).toDouble();
        visualScore = from + (to - from) * eased;
        depth = visualScore * 10;
        notifyListeners();
        if (p >= 1.0) {
          visualScore = to;
          timer.cancel();
          notifyListeners();
        }
      });
    });
  }

  Future<void> nextRound() async {
    if (busy || game == null) return;
    busy = true;
    notifyListeners();
    try {
      if (game!.completed) {
        unawaited(sound.playEvent('surface'));
        final dur = (currentScore * 10 + 30) * 3;
        _moveCamera(
          -45,
          durationMs: dur.clamp(2500, 9000),
          curve: Curves.easeOutCubic,
        );
        await _showResults();
        return;
      }
      unawaited(sound.playEvent('begin'));
      GameState nextState;
      if (game!.offline) {
        nextState = _offlineEngine.next(game!.runId);
      } else {
        final res = await api.post('next', {'runId': game!.runId});
        nextState = GameState.fromJson(res);
      }
      _setGame(nextState);
      _showRound();
    } catch (e) {
      answerStatus = e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Returns `'extend'` (+15s on Daily 0-pt round), `'retry'` (Second Chance on
  /// Unlimited/Pack <100 pts), or `null` if unavailable.
  String? bonusKindFor(RoundResult r) {
    final g = game;
    if (g == null) return null;
    if (g.mode == 'daily') {
      return r.score == 0 ? 'extend' : null;
    }
    return r.score < 100 ? 'retry' : null;
  }

  Future<String?> claimRoundBonus(RoundResult r) async {
    final kind = bonusKindFor(r);
    final g = game;
    if (kind == null || g == null || busy) return null;
    busy = true;
    notifyListeners();

    try {
      final earned = await adService.showRewardedAd();
      if (!earned) {
        return kind == 'extend'
            ? 'Watch the ad to the end to get 15 more seconds.'
            : 'Watch the ad to the end to replay this prompt.';
      }
      if (g.offline) {
        _setGame(_offlineEngine.replayRound(r.round));
      } else {
        final res = await api.post(kind, {'runId': g.runId, 'round': r.round});
        _setGame(GameState.fromJson(res));
      }
      if (kind == 'retry') {
        await storage.saveDraft(g.runId, r.round, '');
      }
      unawaited(sound.playEvent('begin'));
      _showRound();
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  bool hasAccessToMode(String gateKey) {
    if (iapService.isPro) return true;
    return storage.getRewardGateCount(gateKey) >= 3;
  }

  int rewardGateProgress(String gateKey) =>
      storage.getRewardGateCount(gateKey).clamp(0, 3);

  Future<bool> watchRewardForMode(String gateKey) async {
    if (iapService.isPro) return true;
    final earned = await adService.showRewardedAd();
    if (!earned) return false;
    final next = (storage.getRewardGateCount(gateKey) + 1).clamp(0, 3);
    await storage.setRewardGateCount(gateKey, next);
    notifyListeners();
    return true;
  }

  Future<void> consumeModeGate(String gateKey) async {
    if (iapService.isPro) return;
    // Reset gate after switching/entering so subsequent switches require 3 ads
    // unless Deep Pass is active.
    await storage.setRewardGateCount(gateKey, 0);
    notifyListeners();
  }

  Future<void> _showResults() async {
    _setPhase(GamePhase.done);
    visualScore = currentScore.toDouble();
    depth = 0;
    review = null;
    await storage.saveDiveToHistory(game!, currentScore);
    _recordAchievements();
    if (!game!.offline) {
      unawaited(adService.showInterstitialIfAllowed());
      final stats = storage.computeHistoryStats();
      unawaited(reviewService.maybeAskAfterDive(
        mode: game!.mode,
        score: currentScore,
        results: game!.results,
        stats: stats,
      ));
    }
    notifyListeners();

    try {
      if (game!.offline) {
        review = _offlineEngine.review(game!.runId);
      } else {
        final res = await api
            .get('review?run=${Uri.encodeComponent(game!.runId)}');
        review = ReviewData.fromJson(res);
      }
    } catch (_) {
      // Comparison unavailable; results remain visible.
    }
    notifyListeners();
  }

  void _recordAchievements() {
    final stats = storage.computeHistoryStats();
    final seen = storage.loadEarnedBadges();
    final achStats = computeAchievementStats(
      stats.all.values.toList(),
      stats.bestStreak,
    );
    final list = computeAchievementProgress(achStats, seen);
    final fresh = <AchievementDef>[];
    for (final item in list) {
      if (item.earned && !seen.containsKey(item.def.id)) {
        seen[item.def.id] = DateTime.now().millisecondsSinceEpoch;
        fresh.add(item.def);
      }
    }
    if (fresh.isNotEmpty) {
      unawaited(storage.saveEarnedBadges(seen));
      pendingBadgeToasts.addAll(fresh);
    }
  }

  void popBadgeToast() {
    if (pendingBadgeToasts.isNotEmpty) {
      pendingBadgeToasts.removeAt(0);
      notifyListeners();
    }
  }

  Future<void> pauseGame() async {
    if (game == null ||
        paused ||
        (phase != GamePhase.preview && phase != GamePhase.answering)) {
      return;
    }
    paused = true;
    notifyListeners();
    try {
      if (game!.offline) {
        _setGame(_offlineEngine.pause(game!.runId, true));
      } else {
        final res = await api.post('pause', {
          'runId': game!.runId,
          'paused': true,
        });
        _setGame(GameState.fromJson(res));
      }
    } catch (_) {
      paused = false;
    }
    notifyListeners();
  }

  Future<void> resumeGame() async {
    if (game == null || !paused) return;
    try {
      if (game!.offline) {
        _setGame(_offlineEngine.pause(game!.runId, false));
      } else {
        final res = await api.post('pause', {
          'runId': game!.runId,
          'paused': false,
        });
        _setGame(GameState.fromJson(res));
      }
      paused = false;
    } catch (_) {}
    notifyListeners();
  }

  void pokeMascot() {
    unawaited(sound.playEvent('blub'));
    _hapticType();
  }

  void toggleMute() {
    updateSettings(settings.copyWith(muted: !settings.muted));
    if (!settings.muted) {
      unawaited(sound.playEvent('blub'));
    }
  }

  void updateSettings(AppSettings next) {
    settings = next;
    sound.muted = next.muted;
    unawaited(storage.saveSettings(next));
    notifyListeners();
  }

  void _burst(Color color, int count) {
    final rng = Random();
    final actual = settings.lowPower ? (count / 3).round() : count;
    for (var i = 0; i < actual; i++) {
      particles.add(OceanParticle(
        x: 180,
        y: 260,
        vx: (rng.nextDouble() - 0.5) * 220,
        vy: (rng.nextDouble() - 0.5) * 240 - 40,
        life: 1.0,
        color: color,
      ));
    }
  }

  void _hapticType() {
    if (settings.haptics) HapticFeedback.selectionClick();
  }

  void _hapticTick() {
    if (settings.haptics) HapticFeedback.lightImpact();
  }

  void _hapticReject() {
    if (settings.haptics) HapticFeedback.heavyImpact();
  }

  void _hapticMiss() {
    if (settings.haptics) HapticFeedback.heavyImpact();
  }

  void _hapticLand(TierId? tier) {
    if (!settings.haptics) return;
    if (tier == TierId.krillion || tier == TierId.deepcut) {
      HapticFeedback.heavyImpact();
    } else if (tier != null) {
      HapticFeedback.mediumImpact();
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }
}
