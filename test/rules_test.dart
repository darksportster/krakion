import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:krakion_flutter/models/achievements.dart';
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';
import 'package:krakion_flutter/services/demo_bank.dart';
import 'package:krakion_flutter/services/rules.dart';

void main() {
  group('normalizeAnswer', () {
    test('strips diacritics, punctuation, and converts & to and', () {
      expect(normalizeAnswer('São Tomé & Príncipe!'), 'saotomeandprincipe');
      expect(normalizeAnswer('Pommes soufflées'), 'pommessoufflees');
      expect(normalizeAnswer('  French-Fries  '), 'frenchfries');
    });
  });

  group('matchAnswer', () {
    final answers = kDemoPrompts.first.answers;

    test('matches exact answer and aliases', () {
      final exact = matchAnswer('Gnocchi', answers);
      expect(exact, isNotNull);
      expect(exact!.entry.tier, TierId.rare);
      expect(exact.correction, isFalse);

      final alias = matchAnswer('fries', answers);
      expect(alias, isNotNull);
      expect(alias!.entry.answer, 'French fries');
      expect(alias.correction, isTrue);
    });

    test('matches fuzzy typos within allowance', () {
      final fuzzy = matchAnswer('Gnochi', answers);
      expect(fuzzy, isNotNull);
      expect(fuzzy!.entry.answer, 'Gnocchi');
      expect(fuzzy.fuzzy, isTrue);
      expect(fuzzy.correction, isTrue);
    });

    test('rejects unrelated answers', () {
      expect(matchAnswer('banana', answers), isNull);
    });
  });

  group('OfflineDiveEngine', () {
    test('starts, scores, advances, and reviews a dive', () {
      final engine = OfflineDiveEngine();
      final state = engine.start();
      expect(state.prompts.length, 7);
      expect(state.round, 0);

      final review = engine.review(state.runId);
      expect(review.prompts.length, 7);
      expect(review.prompts.first.answers.first.score, 100);
    });

    test('loads downloaded assets/data/games.json and selects modes', () {
      final raw = File('assets/data/games.json').readAsStringSync();
      final engine = OfflineDiveEngine()..loadFromJsonString(raw);
      expect(engine.bundledGameCount, 16);
      expect(engine.bundledTopics.length, 8);

      final daily = engine.start(mode: GameMode.daily);
      expect(daily.prompts.length, 7);
      expect(daily.dayNumber, 142);

      final pack = engine.start(mode: GameMode.pack, topic: 'movies_tv');
      expect(pack.topic, 'movies_tv');
      expect(pack.prompts.length, 7);
    });
  });

  group('computeAchievementStats', () {
    test('computes dive, gem, and plankton-free stats', () {
      final dives = [
        DiveHistoryEntry(
          date: '2026-12-04',
          dayNumber: 1,
          mode: 'daily',
          score: 500,
          at: 1000,
          results: List.generate(
            7,
            (i) => RoundResult(
              round: i,
              answer: 'X',
              tier: i < 2 ? TierId.krillion : TierId.rare,
              score: i < 2 ? 100 : 60,
            ),
          ),
        ),
      ];
      final stats = computeAchievementStats(dives, 1);
      expect(stats['dives'], 1);
      expect(stats['gems'], 2);
      expect(stats['gemsInDive'], 2);
      expect(stats['planktonFree'], 1);
      expect(stats['bestScore'], 500);
    });
  });
}
