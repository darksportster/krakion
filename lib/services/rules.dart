import 'dart:math';

import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';

const int kRoundMs = 25000;
const int kPreviewMs = 3000;
const int kRounds = 7;

class DemoAnswerEntry {
  const DemoAnswerEntry({
    required this.answer,
    required this.tier,
    this.aliases = const [],
    this.quip,
  });

  final String answer;
  final TierId tier;
  final List<String> aliases;
  final String? quip;
}

class MatchResult {
  const MatchResult({
    required this.entry,
    required this.correction,
    required this.fuzzy,
  });

  final DemoAnswerEntry entry;
  final bool correction;
  final bool fuzzy;
}

/// Strips combining marks for common Latin accented characters and normalizes
/// to lowercase alphanumeric characters, replacing `&` with `and`.
String normalizeAnswer(String value) {
  const diacritics = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ñ': 'n', 'ç': 'c', 'ý': 'y', 'ÿ': 'y',
    'Á': 'a', 'À': 'a', 'Â': 'a', 'Ä': 'a', 'Ã': 'a', 'Å': 'a',
    'É': 'e', 'È': 'e', 'Ê': 'e', 'Ë': 'e',
    'Í': 'i', 'Ì': 'i', 'Î': 'i', 'Ï': 'i',
    'Ó': 'o', 'Ò': 'o', 'Ô': 'o', 'Ö': 'o', 'Õ': 'o',
    'Ú': 'u', 'Ù': 'u', 'Û': 'u', 'Ü': 'u',
    'Ñ': 'n', 'Ç': 'c', 'Ý': 'y',
  };
  final buf = StringBuffer();
  for (final rune in value.runes) {
    final ch = String.fromCharCode(rune);
    final mapped = diacritics[ch] ?? ch;
    if (mapped == '&') {
      buf.write('and');
    } else {
      final lower = mapped.toLowerCase();
      if (RegExp(r'^[a-z0-9]$').hasMatch(lower)) {
        buf.write(lower);
      }
    }
  }
  return buf.toString();
}

bool hasNonLatinLetters(String value) {
  // Reject non-ASCII letters (CJK, Cyrillic, Arabic, Greek, etc.) while allowing
  // Latin letters with common diacritics and punctuation.
  for (final rune in value.runes) {
    if (rune > 0x024F &&
        !RegExp(r'[\s\p{P}\p{S}\p{N}]', unicode: true)
            .hasMatch(String.fromCharCode(rune))) {
      return true;
    }
  }
  return false;
}

int levenshteinDistance(String a, String b, [int limit = 999999]) {
  if ((a.length - b.length).abs() > limit) return limit + 1;
  var row = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final next = <int>[i];
    var rowMin = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      final val = min(
        min(next[j - 1] + 1, row[j] + 1),
        row[j - 1] + cost,
      );
      next.add(val);
      if (val < rowMin) rowMin = val;
    }
    if (rowMin > limit) return limit + 1;
    row = next;
  }
  return row[b.length];
}

List<String> _words(String value) {
  final w = value
      .split(RegExp(r'[\s-]+'))
      .map(normalizeAnswer)
      .where((s) => s.isNotEmpty)
      .toList();
  if (w.length > 1 && (w[0] == 'a' || w[0] == 'an' || w[0] == 'the')) {
    return w.sublist(1);
  }
  return w;
}

bool _sameWords(String input, String word) {
  final a = _words(input);
  final b = _words(word);
  if (a.length < 2 && b.length < 2) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    final w = a[i];
    final allowance = w.length < 3 ? 0 : (w.length < 8 ? 1 : 2);
    if (levenshteinDistance(w, b[i], 2) > allowance) return false;
  }
  return true;
}

MatchResult? matchAnswer(String input, List<DemoAnswerEntry> answers) {
  final key = normalizeAnswer(input);
  if (key.isEmpty || key.length > 256) return null;

  const commonAliases = <String, List<String>>{
    'mashedpotatoes': ['mashed', 'mash'],
    'frenchfries': ['fries'],
    'bakedpotato': ['baked potato', 'jacket potato'],
  };

  final entries = <({String word, DemoAnswerEntry a, String key})>[];
  for (final a in answers) {
    final words = <String>[
      a.answer,
      ...a.aliases,
      ...(commonAliases[normalizeAnswer(a.answer)] ?? const []),
    ];
    for (final word in words) {
      entries.add((word: word, a: a, key: normalizeAnswer(word)));
    }
  }

  for (final e in entries) {
    if (e.key == key) {
      return MatchResult(
        entry: e.a,
        correction: key != normalizeAnswer(e.a.answer),
        fuzzy: false,
      );
    }
  }

  final allowance = key.length < 4 ? 0 : (key.length < 8 ? 1 : 2);
  if (allowance == 0) return null;

  final candidates = <({DemoAnswerEntry a, int d})>[];
  for (final e in entries) {
    final d = levenshteinDistance(key, e.key, allowance);
    if (d <= allowance && _sameWords(input, e.word)) {
      candidates.add((a: e.a, d: d));
    }
  }
  candidates.sort((x, y) => x.d.compareTo(y.d));

  if (candidates.isNotEmpty &&
      (candidates.length == 1 ||
          candidates[0].d < candidates[1].d ||
          candidates[0].a.answer == candidates[1].a.answer)) {
    return MatchResult(
      entry: candidates[0].a,
      correction: true,
      fuzzy: true,
    );
  }
  return null;
}

/// Returns current YYYY-MM-DD in America/New_York (approximated with EST/EDT
/// DST rules so we don't need a heavy timezone database).
String etDate([DateTime? now]) {
  final utc = (now ?? DateTime.now()).toUtc();
  final isDst = _isUsEasternDst(utc);
  final et = utc.subtract(Duration(hours: isDst ? 4 : 5));
  final y = et.year.toString().padLeft(4, '0');
  final m = et.month.toString().padLeft(2, '0');
  final d = et.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

bool _isUsEasternDst(DateTime utc) {
  final year = utc.year;
  // Second Sunday in March at 07:00 UTC (02:00 EST)
  final march1 = DateTime.utc(year, 3, 1);
  final dstStartDay = 1 + ((7 - march1.weekday) % 7) + 7;
  final dstStart = DateTime.utc(year, 3, dstStartDay, 7);
  // First Sunday in November at 06:00 UTC (02:00 EDT)
  final nov1 = DateTime.utc(year, 11, 1);
  final dstEndDay = 1 + ((7 - nov1.weekday) % 7);
  final dstEnd = DateTime.utc(year, 11, dstEndDay, 6);
  return !utc.isBefore(dstStart) && utc.isBefore(dstEnd);
}

int resetAtMs(String date) {
  final parsed = DateTime.parse('${date}T12:00:00Z');
  final next = parsed.add(const Duration(days: 1));
  final day = next.toIso8601String().substring(0, 10);
  final probe = DateTime.parse('${day}T04:00:00Z');
  return etDate(probe) == day
      ? probe.millisecondsSinceEpoch
      : DateTime.parse('${day}T05:00:00Z').millisecondsSinceEpoch;
}

String buildShareText({
  required GameState game,
  required bool includeLink,
  String? topicName,
}) {
  final score = game.results.fold<int>(0, (s, r) => s + r.score);
  final emojis = game.results
      .map((r) => r.tier != null ? kTiers[r.tier]!.emoji : '⬛')
      .join();
  final header = switch (game.mode) {
    'offline' => 'Krakion Trivia offline practice 🦐',
    'practice' => game.topic != null
        ? 'Krakion · ${topicName ?? game.topic} #${game.gameId ?? 1} 🦐'
        : 'Krakion Trivia unlimited #${game.gameId ?? 1} 🦐',
    _ => 'Krakion Trivia #${game.dayNumber} 🦐',
  };
  final link = !includeLink
      ? ''
      : game.mode == 'practice' && game.topic == null && game.gameId != null
          ? '\nhttps://krillion.game/unlimited?id=${game.gameId}'
          : '\nhttps://krillion.game';
  return '$header\n$score/700 · ${score * 10}m\n$emojis$link';
}
