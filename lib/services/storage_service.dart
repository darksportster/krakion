import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/services/rules.dart';

class SavedRunInfo {
  const SavedRunInfo({
    required this.runId,
    required this.date,
    required this.mode,
    this.gameId,
    this.topic,
  });

  final String runId;
  final String date;
  final String mode;
  final int? gameId;
  final String? topic;

  factory SavedRunInfo.fromJson(Map<String, dynamic> json) => SavedRunInfo(
        runId: json['runId']?.toString() ?? '',
        date: json['date']?.toString() ?? '',
        mode: json['mode']?.toString() ?? 'daily',
        gameId: (json['gameId'] as num?)?.toInt(),
        topic: json['topic']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'runId': runId,
        'date': date,
        'mode': mode,
        'gameId': gameId,
        'topic': topic,
      };
}

class HistoryStats {
  const HistoryStats({
    required this.all,
    required this.daily,
    required this.unlimited,
    required this.currentStreak,
    required this.bestStreak,
    required this.bestDailyScore,
    required this.averageDailyScore,
    required this.bestUnlimitedScore,
    required this.averageUnlimitedScore,
    required this.unlimitedKrakens,
  });

  final Map<String, DiveHistoryEntry> all;
  final List<DiveHistoryEntry> daily;
  final List<DiveHistoryEntry> unlimited;
  final int currentStreak;
  final int bestStreak;
  final int bestDailyScore;
  final int averageDailyScore;
  final int bestUnlimitedScore;
  final int averageUnlimitedScore;
  final int unlimitedKrakens;
}

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const _keyPlayerId = 'ok:player_id';
  static const _keySettings = 'ok:settings';
  static const _keyHistory = 'ok:history';
  static const _keyRun = 'ok:run';
  static const _keyBadges = 'ok:badges';
  static const _keyTutorial = 'ok:tutorial';
  static const _keyTopics = 'ok:topics';

  static final _uuidPattern = RegExp(r'^[a-f0-9-]{36}$', caseSensitive: false);

  String getPlayerId() {
    final stored = _prefs.getString(_keyPlayerId);
    if (stored != null && _uuidPattern.hasMatch(stored)) {
      return stored.toLowerCase();
    }
    final generated = _generateUuidV4();
    _prefs.setString(_keyPlayerId, generated);
    return generated;
  }

  Future<void> setPlayerId(String id) async {
    if (!_uuidPattern.hasMatch(id)) return;
    await _prefs.setString(_keyPlayerId, id.toLowerCase());
  }

  String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
        '${hex(bytes[4])}${hex(bytes[5])}-'
        '${hex(bytes[6])}${hex(bytes[7])}-'
        '${hex(bytes[8])}${hex(bytes[9])}-'
        '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
  }

  AppSettings loadSettings() {
    final raw = _prefs.getString(_keySettings);
    if (raw == null) return const AppSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
    } catch (_) {}
    return const AppSettings();
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_keySettings, jsonEncode(settings.toJson()));
  }

  Map<String, DiveHistoryEntry> loadHistory() {
    final raw = _prefs.getString(_keyHistory);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded.map(
          (k, v) => MapEntry(
            k,
            DiveHistoryEntry.fromJson(v as Map<String, dynamic>),
          ),
        );
      }
    } catch (_) {}
    return {};
  }

  Future<void> saveDiveToHistory(GameState game, int totalScore) async {
    if (game.offline) return;
    final history = loadHistory();
    final key = game.mode == 'daily' ? game.date : game.runId;
    final existing = history[key];
    history[key] = DiveHistoryEntry(
      date: game.date,
      dayNumber: game.dayNumber,
      mode: game.mode,
      gameId: game.gameId,
      topic: game.topic,
      score: totalScore,
      results: game.results,
      at: existing?.at ?? DateTime.now().millisecondsSinceEpoch,
    );
    await _prefs.setString(
      _keyHistory,
      jsonEncode(history.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  String exportHistoryJson() {
    final history = loadHistory();
    final encoder = const JsonEncoder.withIndent('  ');
    return encoder.convert(history.map((k, v) => MapEntry(k, v.toJson())));
  }

  HistoryStats computeHistoryStats() {
    final all = loadHistory();
    final daily = all.values.where((r) => r.mode == 'daily').toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    int bestStreak = 0;
    int streak = 0;
    String? lastDate;
    for (final r in daily) {
      if (lastDate != null) {
        final prev = DateTime.tryParse('${lastDate}T00:00:00Z');
        final curr = DateTime.tryParse('${r.date}T00:00:00Z');
        if (prev != null &&
            curr != null &&
            curr.difference(prev).inDays == 1) {
          streak += 1;
        } else {
          streak = 1;
        }
      } else {
        streak = 1;
      }
      if (streak > bestStreak) bestStreak = streak;
      lastDate = r.date;
    }

    int currentStreak = 0;
    if (lastDate != null) {
      final todayDt = DateTime.tryParse('${etDate()}T00:00:00Z');
      final lastDt = DateTime.tryParse('${lastDate}T00:00:00Z');
      if (todayDt != null &&
          lastDt != null &&
          todayDt.difference(lastDt).inDays <= 1) {
        currentStreak = streak;
      }
    }

    int avg(List<DiveHistoryEntry> list) => list.isEmpty
        ? 0
        : (list.fold<int>(0, (s, r) => s + r.score) / list.length).round();

    final unlimited = all.values.where((r) => r.mode != 'daily').toList();

    return HistoryStats(
      all: all,
      daily: daily,
      unlimited: unlimited,
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      bestDailyScore: daily.fold<int>(0, (m, r) => max(m, r.score)),
      averageDailyScore: avg(daily),
      bestUnlimitedScore: unlimited.fold<int>(0, (m, r) => max(m, r.score)),
      averageUnlimitedScore: avg(unlimited),
      unlimitedKrakens: unlimited.fold<int>(
        0,
        (n, r) =>
            n + r.results.where((x) => x.tier?.name == 'krillion').length,
      ),
    );
  }

  SavedRunInfo? loadSavedRun() {
    final raw = _prefs.getString(_keyRun);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return SavedRunInfo.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveRun(GameState? game) async {
    if (game == null) {
      await _prefs.remove(_keyRun);
      return;
    }
    if (game.offline) return;
    await _prefs.setString(
      _keyRun,
      jsonEncode(SavedRunInfo(
        runId: game.runId,
        date: game.date,
        mode: game.mode,
        gameId: game.gameId,
        topic: game.topic,
      ).toJson()),
    );
  }

  Map<String, int> loadEarnedBadges() {
    final raw = _prefs.getString(_keyBadges);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded.map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0));
      }
    } catch (_) {}
    return {};
  }

  Future<void> saveEarnedBadges(Map<String, int> badges) async {
    await _prefs.setString(_keyBadges, jsonEncode(badges));
  }

  bool isTutorialSeen() => _prefs.getBool(_keyTutorial) ?? false;

  Future<void> markTutorialSeen() async {
    await _prefs.setBool(_keyTutorial, true);
  }

  List<TopicPack>? loadCachedTopics() {
    final raw = _prefs.getString(_keyTopics);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(TopicPack.fromJson)
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveCachedTopics(List<TopicPack> topics) async {
    await _prefs.setString(
      _keyTopics,
      jsonEncode(topics.map((t) => t.toJson()).toList()),
    );
  }

  String loadDraft(String runId, int round) =>
      _prefs.getString('ok:draft:$runId:$round') ?? '';

  Future<void> saveDraft(String runId, int round, String value) async {
    await _prefs.setString('ok:draft:$runId:$round', value);
  }

  int getLastReviewAskedMs() => _prefs.getInt('ok:review-asked') ?? 0;

  Future<void> setLastReviewAskedMs(int ms) async {
    await _prefs.setInt('ok:review-asked', ms);
  }

  int getBestModeScore(String mode) => _prefs.getInt('ok:best-$mode') ?? 0;

  Future<void> setBestModeScore(String mode, int score) async {
    await _prefs.setInt('ok:best-$mode', score);
  }

  bool isProUnlocked() => _prefs.getBool('ok:pro_unlocked') ?? false;

  Future<void> setProUnlocked(bool value, {String? transactionId}) async {
    await _prefs.setBool('ok:pro_unlocked', value);
    if (transactionId != null) {
      await _prefs.setString('ok:pro_tx_id', transactionId);
    }
  }

  int getRewardGateCount(String key) => _prefs.getInt('ok:reward_gate_$key') ?? 0;

  Future<void> setRewardGateCount(String key, int count) async {
    await _prefs.setInt('ok:reward_gate_$key', count);
  }
}
