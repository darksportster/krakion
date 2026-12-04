import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';
import 'package:krakion_flutter/services/rules.dart';

class DemoPrompt {
  const DemoPrompt({
    required this.id,
    required this.text,
    required this.answers,
  });

  final String id;
  final String text;
  final List<DemoAnswerEntry> answers;

  factory DemoPrompt.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['answers'] as List<dynamic>? ?? const [];
    return DemoPrompt(
      id: json['id']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      answers: rawAnswers.whereType<Map<String, dynamic>>().map((a) {
        final t = tierFromString(a['tier']?.toString()) ?? TierId.plankton;
        return DemoAnswerEntry(
          answer: a['answer']?.toString() ?? '',
          tier: t,
          quip: a['quip']?.toString(),
        );
      }).toList(),
    );
  }
}

class BundledGame {
  const BundledGame({
    required this.kind,
    this.date,
    this.dayNumber,
    this.gameId,
    this.topic,
    required this.prompts,
  });

  final String kind;
  final String? date;
  final int? dayNumber;
  final int? gameId;
  final String? topic;
  final List<DemoPrompt> prompts;

  factory BundledGame.fromJson(Map<String, dynamic> json) {
    final rawPrompts = json['prompts'] as List<dynamic>? ?? const [];
    return BundledGame(
      kind: json['kind']?.toString() ?? 'unlimited',
      date: json['date']?.toString(),
      dayNumber: (json['dayNumber'] as num?)?.toInt(),
      gameId: (json['gameId'] as num?)?.toInt(),
      topic: json['topic']?.toString(),
      prompts: rawPrompts
          .whereType<Map<String, dynamic>>()
          .map(DemoPrompt.fromJson)
          .toList(),
    );
  }
}

const List<DemoPrompt> kDemoPrompts = [
  DemoPrompt(
    id: 'p1',
    text: 'Name a way to prepare potatoes',
    answers: [
      DemoAnswerEntry(
          answer: 'Mashed potatoes',
          tier: TierId.plankton,
          aliases: ['mashed', 'mash']),
      DemoAnswerEntry(
          answer: 'French fries',
          tier: TierId.plankton,
          aliases: ['fries', 'chips']),
      DemoAnswerEntry(
          answer: 'Baked potato', tier: TierId.schooler, aliases: ['baked']),
      DemoAnswerEntry(answer: 'Gnocchi', tier: TierId.rare),
      DemoAnswerEntry(answer: 'Aligot', tier: TierId.deepcut),
      DemoAnswerEntry(
          answer: 'Pommes soufflées',
          tier: TierId.krillion,
          aliases: ['pommes souffle']),
    ],
  ),
  DemoPrompt(
    id: 'p2',
    text: 'Name an animal whose name is exactly four letters long',
    answers: [
      DemoAnswerEntry(answer: 'Lion', tier: TierId.plankton),
      DemoAnswerEntry(answer: 'Bear', tier: TierId.plankton),
      DemoAnswerEntry(answer: 'Wolf', tier: TierId.schooler),
      DemoAnswerEntry(answer: 'Ibex', tier: TierId.rare),
      DemoAnswerEntry(answer: 'Tahr', tier: TierId.deepcut),
      DemoAnswerEntry(answer: 'Mara', tier: TierId.krillion),
    ],
  ),
  DemoPrompt(
    id: 'p3',
    text: 'Name someone who has won an NBA Most Valuable Player award',
    answers: [
      DemoAnswerEntry(
          answer: 'Michael Jordan',
          tier: TierId.plankton,
          aliases: ['jordan']),
      DemoAnswerEntry(
          answer: 'LeBron James',
          tier: TierId.plankton,
          aliases: ['lebron']),
      DemoAnswerEntry(
          answer: 'Stephen Curry',
          tier: TierId.schooler,
          aliases: ['steph curry']),
      DemoAnswerEntry(answer: 'Dirk Nowitzki', tier: TierId.rare),
      DemoAnswerEntry(answer: 'Dave Cowens', tier: TierId.deepcut),
      DemoAnswerEntry(answer: 'Bob Pettit', tier: TierId.krillion),
    ],
  ),
  DemoPrompt(
    id: 'p4',
    text: 'Name a chemical element whose symbol is one letter',
    answers: [
      DemoAnswerEntry(
          answer: 'Hydrogen', tier: TierId.plankton, aliases: ['H']),
      DemoAnswerEntry(answer: 'Carbon', tier: TierId.plankton, aliases: ['C']),
      DemoAnswerEntry(answer: 'Oxygen', tier: TierId.plankton, aliases: ['O']),
      DemoAnswerEntry(
          answer: 'Sulfur', tier: TierId.schooler, aliases: ['S', 'sulphur']),
      DemoAnswerEntry(answer: 'Boron', tier: TierId.rare, aliases: ['B']),
      DemoAnswerEntry(
          answer: 'Tungsten', tier: TierId.deepcut, aliases: ['W']),
      DemoAnswerEntry(answer: 'Yttrium', tier: TierId.krillion, aliases: ['Y']),
    ],
  ),
  DemoPrompt(
    id: 'p5',
    text: 'Name a type of station',
    answers: [
      DemoAnswerEntry(
          answer: 'Train station',
          tier: TierId.plankton,
          aliases: ['railway station']),
      DemoAnswerEntry(answer: 'Police station', tier: TierId.schooler),
      DemoAnswerEntry(answer: 'Weather station', tier: TierId.rare),
      DemoAnswerEntry(answer: 'Tracking station', tier: TierId.deepcut),
      DemoAnswerEntry(answer: 'Ghost station', tier: TierId.krillion),
    ],
  ),
  DemoPrompt(
    id: 'p6',
    text: 'Name a country whose English name ends in the letter E',
    answers: [
      DemoAnswerEntry(answer: 'France', tier: TierId.plankton),
      DemoAnswerEntry(answer: 'Greece', tier: TierId.plankton),
      DemoAnswerEntry(answer: 'Chile', tier: TierId.schooler),
      DemoAnswerEntry(answer: 'Singapore', tier: TierId.rare),
      DemoAnswerEntry(answer: 'Belize', tier: TierId.deepcut),
      DemoAnswerEntry(
          answer: 'São Tomé and Príncipe',
          tier: TierId.krillion,
          aliases: ['sao tome and principe']),
    ],
  ),
  DemoPrompt(
    id: 'p7',
    text: 'Name a superhero team',
    answers: [
      DemoAnswerEntry(
          answer: 'Avengers',
          tier: TierId.plankton,
          aliases: ['the avengers']),
      DemoAnswerEntry(answer: 'Justice League', tier: TierId.schooler),
      DemoAnswerEntry(answer: 'Teen Titans', tier: TierId.rare),
      DemoAnswerEntry(answer: 'Alpha Flight', tier: TierId.deepcut),
      DemoAnswerEntry(answer: 'Great Lakes Avengers', tier: TierId.krillion),
    ],
  ),
];

/// Mirrors the server's /api/start, /answer, /next, /pause, and /review
/// endpoints using the downloaded `assets/data/games.json` bank (with fallback
/// to `kDemoPrompts`).
class OfflineDiveEngine {
  List<BundledGame> _games = const [];
  List<TopicPack> _topics = const [];
  bool _loaded = false;
  int _unlimitedCursor = 0;

  String? _runId;
  BundledGame? _activeGame;
  int _round = 0;
  int? _roundStart;
  int? _pausedAt;
  bool _completed = false;
  final List<RoundResult> _results = [];

  bool get hasActiveRun => _runId != null;
  List<TopicPack> get bundledTopics => _topics;
  int get bundledGameCount => _games.length;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await rootBundle.loadString('assets/data/games.json');
      loadFromJsonString(raw);
    } catch (_) {
      // Fallback to kDemoPrompts when asset isn't present (e.g. unit tests).
    }
  }

  void loadFromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return;
    _topics = (decoded['topics'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TopicPack.fromJson)
        .toList();
    _games = (decoded['games'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(BundledGame.fromJson)
        .where((g) => g.prompts.length == kRounds)
        .toList();
    _loaded = true;
  }

  List<DemoPrompt> get _currentPrompts =>
      _activeGame?.prompts ?? kDemoPrompts;

  GameState start({
    GameMode mode = GameMode.daily,
    String? topic,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _runId = 'offline-$now';
    _round = 0;
    _roundStart = now + kPreviewMs;
    _pausedAt = null;
    _completed = false;
    _results.clear();

    _activeGame = _pickGame(mode: mode, topic: topic);
    return state();
  }

  BundledGame? _pickGame({required GameMode mode, String? topic}) {
    if (_games.isEmpty) return null;
    if (mode == GameMode.pack && topic != null) {
      final matches = _games.where((g) => g.topic == topic).toList();
      if (matches.isNotEmpty) return matches.first;
    }
    if (mode == GameMode.daily) {
      final daily = _games.where((g) => g.kind == 'daily').toList();
      if (daily.isNotEmpty) return daily.first;
    }
    final pool = _games.where((g) => g.kind == 'unlimited').toList();
    if (pool.isNotEmpty) {
      final picked = pool[_unlimitedCursor % pool.length];
      _unlimitedCursor++;
      return picked;
    }
    return _games[Random().nextInt(_games.length)];
  }

  GameState state() {
    final date = _activeGame?.date ?? etDate();
    final totalScore = _results.fold<int>(0, (s, r) => s + r.score);
    final prompts = _currentPrompts;
    return GameState(
      date: date,
      dayNumber: _activeGame?.dayNumber ?? 1,
      gameId: _activeGame?.gameId,
      topic: _activeGame?.topic,
      sample: _activeGame == null,
      source: _activeGame == null
          ? 'Krakion Trivia sample bank'
          : 'Local JSON bank',
      resetsAt: resetAtMs(date),
      prompts:
          prompts.map((p) => PromptItem(id: p.id, text: p.text)).toList(),
      runId: _runId ?? '',
      mode: _activeGame?.kind == 'daily' ? 'daily' : 'offline',
      offline: true,
      round: _round,
      roundStart: _roundStart,
      pausedAt: _pausedAt,
      serverNow: DateTime.now().millisecondsSinceEpoch,
      completed: _completed,
      results: List<RoundResult>.from(_results),
      score: totalScore,
    );
  }

  GameState pause(String runId, bool paused) {
    if (runId != _runId) throw Exception('Dive not found.');
    final now = DateTime.now().millisecondsSinceEpoch;
    if (paused &&
        !_completed &&
        _roundStart != null &&
        _pausedAt == null &&
        now <= _roundStart! + kRoundMs) {
      _pausedAt = now;
    } else if (!paused && _pausedAt != null) {
      _roundStart = _roundStart! + (now - _pausedAt!);
      _pausedAt = null;
    }
    return state();
  }

  GameState next(String runId) {
    if (runId != _runId) throw Exception('Dive not found.');
    if (!_completed && _roundStart == null) {
      _roundStart = DateTime.now().millisecondsSinceEpoch + kPreviewMs;
    }
    return state();
  }

  GameState replayRound(int roundIndex) {
    if (_runId == null) throw Exception('Dive not found.');
    _results.removeWhere((r) => r.round == roundIndex);
    _round = roundIndex;
    _roundStart = DateTime.now().millisecondsSinceEpoch + kPreviewMs;
    _completed = false;
    return state();
  }

  Map<String, dynamic> submitAnswer({
    required String runId,
    required int round,
    required String answer,
    required bool timeout,
    required bool confirm,
    required bool literal,
    required bool previewCorrection,
  }) {
    if (runId != _runId) throw Exception('Dive not found.');
    if (_pausedAt != null) throw Exception('Close the menu to resume your dive.');
    if (_completed || _roundStart == null || round != _round) {
      return {'alreadyScored': true, 'state': state()};
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < _roundStart!) {
      throw Exception('The answer window has not opened yet.');
    }

    final prompt = _currentPrompts[_round];
    final raw = answer.trim();
    final trimmed = raw.length > 256 ? raw.substring(0, 256) : raw;
    final late = now > _roundStart! + kRoundMs;
    final timely = !late || (timeout && now <= _roundStart! + kRoundMs + 1500);

    if (trimmed.isNotEmpty && hasNonLatinLetters(trimmed) && !late && !timeout) {
      return {
        'rejected': true,
        'message': '“$trimmed”: answer in English (latin letters)',
      };
    }

    var match = trimmed.isNotEmpty && timely
        ? matchAnswer(trimmed, prompt.answers)
        : null;
    if (match != null && match.fuzzy && literal) {
      match = null;
    }

    if (match == null && trimmed.isNotEmpty && !late && !timeout) {
      return {
        'rejected': true,
        'message': '“$trimmed”: no echo. try again',
      };
    }

    if (match != null &&
        match.correction &&
        !confirm &&
        !late &&
        !timeout &&
        previewCorrection) {
      return {
        'correction': match.entry.answer,
        'original': trimmed,
      };
    }

    final tier = match?.entry.tier;
    final score = tier != null ? kTiers[tier]!.score : 0;
    final result = RoundResult(
      round: _round,
      rawAnswer: trimmed.isEmpty ? null : trimmed,
      answer: match?.entry.answer,
      tier: tier,
      score: score,
      quip: match?.entry.quip,
      promptText: prompt.text,
    );
    _results.add(result);
    _round++;
    _roundStart = null;
    _completed = result.round == 6;

    return {
      'result': result,
      'state': state(),
    };
  }

  ReviewData review(String runId) {
    if (runId != _runId) throw Exception('Dive not found.');
    return ReviewData(
      prompts: _currentPrompts.map((p) {
        final sorted = p.answers
            .map((a) => ReviewAnswer(
                  answer: a.answer,
                  tier: a.tier,
                  score: kTiers[a.tier]!.score,
                  quip: a.quip,
                ))
            .toList()
          ..sort((a, b) {
            final cmp = b.score.compareTo(a.score);
            return cmp != 0 ? cmp : a.answer.compareTo(b.answer);
          });
        return ReviewPrompt(id: p.id, text: p.text, answers: sorted);
      }).toList(),
      population: 0,
      betterThan: null,
      dist: const [],
    );
  }
}
