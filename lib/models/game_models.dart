import 'package:krakion_flutter/models/tier.dart';

enum GameMode { daily, unlimited, pack }

enum GamePhase { intro, preview, answering, plunge, landed, done }

class PromptItem {
  const PromptItem({
    required this.id,
    required this.text,
  });

  final String id;
  final String text;

  factory PromptItem.fromJson(Map<String, dynamic> json) => PromptItem(
        id: json['id']?.toString() ?? '',
        text: json['text']?.toString() ?? '',
      );
}

class KeptAnswer {
  const KeptAnswer({this.answer, required this.score});

  final String? answer;
  final int score;

  factory KeptAnswer.fromJson(Map<String, dynamic> json) => KeptAnswer(
        answer: json['answer']?.toString(),
        score: (json['score'] as num?)?.toInt() ?? 0,
      );
}

class RoundResult {
  const RoundResult({
    required this.round,
    this.rawAnswer,
    this.answer,
    this.tier,
    required this.score,
    this.quip,
    this.promptText,
    this.kept,
  });

  final int round;
  final String? rawAnswer;
  final String? answer;
  final TierId? tier;
  final int score;
  final String? quip;
  final String? promptText;
  final KeptAnswer? kept;

  factory RoundResult.fromJson(Map<String, dynamic> json) => RoundResult(
        round: (json['round'] as num?)?.toInt() ?? 0,
        rawAnswer: json['rawAnswer']?.toString(),
        answer: json['answer']?.toString(),
        tier: tierFromString(json['tier']?.toString()),
        score: (json['score'] as num?)?.toInt() ?? 0,
        quip: json['quip']?.toString(),
        promptText: json['promptText']?.toString(),
        kept: json['kept'] is Map<String, dynamic>
            ? KeptAnswer.fromJson(json['kept'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'round': round,
        'rawAnswer': rawAnswer,
        'answer': answer,
        'tier': tier?.name,
        'score': score,
        if (quip != null) 'quip': quip,
        if (promptText != null) 'promptText': promptText,
      };
}

class GameState {
  const GameState({
    required this.date,
    required this.dayNumber,
    this.gameId,
    this.topic,
    this.sample = false,
    this.source,
    required this.resetsAt,
    required this.prompts,
    required this.runId,
    required this.mode,
    this.offline = false,
    required this.round,
    this.roundStart,
    this.pausedAt,
    required this.serverNow,
    required this.completed,
    required this.results,
    required this.score,
    this.playerId,
  });

  final String date;
  final int dayNumber;
  final int? gameId;
  final String? topic;
  final bool sample;
  final String? source;
  final int resetsAt;
  final List<PromptItem> prompts;
  final String runId;
  final String mode;
  final bool offline;
  final int round;
  final int? roundStart;
  final int? pausedAt;
  final int serverNow;
  final bool completed;
  final List<RoundResult> results;
  final int score;
  final String? playerId;

  factory GameState.fromJson(Map<String, dynamic> json) {
    final promptsRaw = json['prompts'] as List<dynamic>? ?? const [];
    final resultsRaw = json['results'] as List<dynamic>? ?? const [];
    return GameState(
      date: json['date']?.toString() ?? '',
      dayNumber: (json['dayNumber'] as num?)?.toInt() ?? 1,
      gameId: (json['gameId'] as num?)?.toInt(),
      topic: json['topic']?.toString(),
      sample: json['sample'] == true,
      source: json['source']?.toString(),
      resetsAt: (json['resetsAt'] as num?)?.toInt() ?? 0,
      prompts: promptsRaw
          .whereType<Map<String, dynamic>>()
          .map(PromptItem.fromJson)
          .toList(),
      runId: json['runId']?.toString() ?? '',
      mode: json['mode']?.toString() ?? 'daily',
      offline: json['offline'] == true,
      round: (json['round'] as num?)?.toInt() ?? 0,
      roundStart: (json['roundStart'] as num?)?.toInt(),
      pausedAt: (json['pausedAt'] as num?)?.toInt(),
      serverNow: (json['serverNow'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      completed: json['completed'] == true,
      results: resultsRaw
          .whereType<Map<String, dynamic>>()
          .map(RoundResult.fromJson)
          .toList(),
      score: (json['score'] as num?)?.toInt() ?? 0,
      playerId: json['playerId']?.toString(),
    );
  }
}

class ReviewAnswer {
  const ReviewAnswer({
    required this.answer,
    required this.tier,
    required this.score,
    this.quip,
  });

  final String answer;
  final TierId tier;
  final int score;
  final String? quip;

  factory ReviewAnswer.fromJson(Map<String, dynamic> json) {
    final t = tierFromString(json['tier']?.toString()) ?? TierId.plankton;
    return ReviewAnswer(
      answer: json['answer']?.toString() ?? '',
      tier: t,
      score: (json['score'] as num?)?.toInt() ?? kTiers[t]!.score,
      quip: json['quip']?.toString(),
    );
  }
}

class ReviewPrompt {
  const ReviewPrompt({
    required this.id,
    required this.text,
    required this.answers,
  });

  final String id;
  final String text;
  final List<ReviewAnswer> answers;

  factory ReviewPrompt.fromJson(Map<String, dynamic> json) => ReviewPrompt(
        id: json['id']?.toString() ?? '',
        text: json['text']?.toString() ?? '',
        answers: (json['answers'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ReviewAnswer.fromJson)
            .toList(),
      );
}

class ReviewData {
  const ReviewData({
    required this.prompts,
    required this.population,
    this.betterThan,
    required this.dist,
  });

  final List<ReviewPrompt> prompts;
  final int population;
  final int? betterThan;
  final List<int> dist;

  factory ReviewData.fromJson(Map<String, dynamic> json) => ReviewData(
        prompts: (json['prompts'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ReviewPrompt.fromJson)
            .toList(),
        population: (json['population'] as num?)?.toInt() ?? 0,
        betterThan: (json['betterThan'] as num?)?.toInt(),
        dist: (json['dist'] as List<dynamic>? ?? const [])
            .map((e) => (e as num?)?.toInt() ?? 0)
            .toList(),
      );
}

class TopicPack {
  const TopicPack({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.total,
    required this.completed,
  });

  final String id;
  final String name;
  final String subtitle;
  final int total;
  final int completed;

  String get assetPath => 'assets/images/packs/$id.svg';

  factory TopicPack.fromJson(Map<String, dynamic> json) => TopicPack(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        subtitle: json['subtitle']?.toString() ?? '',
        total: (json['total'] as num?)?.toInt() ?? 0,
        completed: (json['completed'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'total': total,
        'completed': completed,
      };
}

class DiveHistoryEntry {
  const DiveHistoryEntry({
    required this.date,
    required this.dayNumber,
    required this.mode,
    this.gameId,
    this.topic,
    required this.score,
    required this.results,
    required this.at,
  });

  final String date;
  final int dayNumber;
  final String mode;
  final int? gameId;
  final String? topic;
  final int score;
  final List<RoundResult> results;
  final int at;

  factory DiveHistoryEntry.fromJson(Map<String, dynamic> json) =>
      DiveHistoryEntry(
        date: json['date']?.toString() ?? '',
        dayNumber: (json['dayNumber'] as num?)?.toInt() ?? 1,
        mode: json['mode']?.toString() ?? 'daily',
        gameId: (json['gameId'] as num?)?.toInt(),
        topic: json['topic']?.toString(),
        score: (json['score'] as num?)?.toInt() ?? 0,
        results: (json['results'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RoundResult.fromJson)
            .toList(),
        at: (json['at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'date': date,
        'dayNumber': dayNumber,
        'mode': mode,
        'gameId': gameId,
        'topic': topic,
        'score': score,
        'results': results.map((r) => r.toJson()).toList(),
        'at': at,
      };
}

class BuddyOption {
  const BuddyOption({
    required this.id,
    required this.name,
    required this.streak,
    required this.assetPath,
  });

  final String id;
  final String name;
  final int streak;
  final String assetPath;
}

const List<BuddyOption> kBuddyOptions = [
  BuddyOption(
      id: 'krill',
      name: 'The Krill',
      streak: 0,
      assetPath: 'assets/images/krill.svg'),
  BuddyOption(
      id: 'jelly',
      name: 'Moon Jelly',
      streak: 3,
      assetPath: 'assets/images/jelly.svg'),
  BuddyOption(
      id: 'schooler',
      name: 'Fish School',
      streak: 5,
      assetPath: 'assets/images/schooler.svg'),
  BuddyOption(
      id: 'manta',
      name: 'Midnight Manta',
      streak: 7,
      assetPath: 'assets/images/manta.svg'),
  BuddyOption(
      id: 'seahorse',
      name: 'Sea Pony',
      streak: 10,
      assetPath: 'assets/images/seahorse.svg'),
  BuddyOption(
      id: 'rare',
      name: 'Giant Squid',
      streak: 14,
      assetPath: 'assets/images/rare.svg'),
  BuddyOption(
      id: 'octopus',
      name: 'Ink Octopus',
      streak: 21,
      assetPath: 'assets/images/octopus.svg'),
  BuddyOption(
      id: 'deepcut',
      name: 'Anglerfish',
      streak: 30,
      assetPath: 'assets/images/deepcut.svg'),
  BuddyOption(
      id: 'evil',
      name: 'Evil Krill',
      streak: 45,
      assetPath: 'assets/images/evil.svg'),
  BuddyOption(
      id: 'turtle',
      name: 'Old Shellby',
      streak: 60,
      assetPath: 'assets/images/turtle.svg'),
  BuddyOption(
      id: 'whale',
      name: 'Krill Whale',
      streak: 75,
      assetPath: 'assets/images/whale.svg'),
  BuddyOption(
      id: 'kraken',
      name: 'The Kraken',
      streak: 100,
      assetPath: 'assets/images/kraken.svg'),
];

class AppSettings {
  const AppSettings({
    this.muted = false,
    this.haptics = true,
    this.lowPower = false,
    this.colorblind = false,
    this.corrections = true,
    this.clearRejected = false,
    this.shareLink = true,
    this.buddy = 'krill',
  });

  final bool muted;
  final bool haptics;
  final bool lowPower;
  final bool colorblind;
  final bool corrections;
  final bool clearRejected;
  final bool shareLink;
  final String buddy;

  AppSettings copyWith({
    bool? muted,
    bool? haptics,
    bool? lowPower,
    bool? colorblind,
    bool? corrections,
    bool? clearRejected,
    bool? shareLink,
    String? buddy,
  }) =>
      AppSettings(
        muted: muted ?? this.muted,
        haptics: haptics ?? this.haptics,
        lowPower: lowPower ?? this.lowPower,
        colorblind: colorblind ?? this.colorblind,
        corrections: corrections ?? this.corrections,
        clearRejected: clearRejected ?? this.clearRejected,
        shareLink: shareLink ?? this.shareLink,
        buddy: buddy ?? this.buddy,
      );

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        muted: json['muted'] == true,
        haptics: json['haptics'] != false,
        lowPower: json['lowPower'] == true,
        colorblind: json['colorblind'] == true,
        corrections: json['corrections'] != false,
        clearRejected: json['clearRejected'] == true,
        shareLink: json['shareLink'] != false,
        buddy: json['buddy']?.toString() ?? 'krill',
      );

  Map<String, dynamic> toJson() => {
        'muted': muted,
        'haptics': haptics,
        'lowPower': lowPower,
        'colorblind': colorblind,
        'corrections': corrections,
        'clearRejected': clearRejected,
        'shareLink': shareLink,
        'buddy': buddy,
      };
}
