import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.name,
    required this.text,
    required this.goal,
    required this.stat,
    required this.points,
  });

  final String id;
  final String name;
  final String text;
  final int goal;
  final String stat;
  final int points;

  String get assetPath => 'assets/images/badges/$id.svg';
}

const List<AchievementDef> kAchievements = [
  AchievementDef(
    id: 'first_dive',
    name: 'First Splash',
    text: 'Finish your first dive.',
    goal: 1,
    stat: 'dives',
    points: 10,
  ),
  AchievementDef(
    id: 'dives_10',
    name: 'Regular Diver',
    text: 'Finish 10 dives.',
    goal: 10,
    stat: 'dives',
    points: 25,
  ),
  AchievementDef(
    id: 'dives_50',
    name: 'Old Salt',
    text: 'Finish 50 dives.',
    goal: 50,
    stat: 'dives',
    points: 75,
  ),
  AchievementDef(
    id: 'unlimited_10',
    name: 'Endless Blue',
    text: 'Finish 10 Unlimited dives.',
    goal: 10,
    stat: 'unlimited',
    points: 40,
  ),
  AchievementDef(
    id: 'streak_3',
    name: 'Warming Up',
    text: 'Play the daily dive 3 days in a row.',
    goal: 3,
    stat: 'streak',
    points: 20,
  ),
  AchievementDef(
    id: 'streak_7',
    name: 'Week Underwater',
    text: 'Reach a 7-day daily streak.',
    goal: 7,
    stat: 'streak',
    points: 50,
  ),
  AchievementDef(
    id: 'streak_30',
    name: 'Tidekeeper',
    text: 'Reach a 30-day daily streak.',
    goal: 30,
    stat: 'streak',
    points: 100,
  ),
  AchievementDef(
    id: 'streak_100',
    name: 'Kraken’s Chosen',
    text: 'Reach a 100-day daily streak.',
    goal: 100,
    stat: 'streak',
    points: 100,
  ),
  AchievementDef(
    id: 'deep_cut',
    name: 'Anglerfish',
    text: 'Land an Anglerfish answer.',
    goal: 1,
    stat: 'deepcuts',
    points: 25,
  ),
  AchievementDef(
    id: 'too_clever',
    name: 'Clowning Around',
    text: 'Fall for the Clownfish trap.',
    goal: 1,
    stat: 'tooclever',
    points: 15,
  ),
  AchievementDef(
    id: 'one_in_a_krillion',
    name: 'Kraken Hunter',
    text: 'Wake the Kraken with a top-tier answer.',
    goal: 1,
    stat: 'gems',
    points: 50,
  ),
  AchievementDef(
    id: 'double_gem',
    name: 'Double Kraken',
    text: 'Find two Krakens in a single dive.',
    goal: 2,
    stat: 'gemsInDive',
    points: 100,
  ),
  AchievementDef(
    id: 'rare_trio',
    name: 'Squid Trio',
    text: 'Score three Squid-or-deeper answers in one dive.',
    goal: 3,
    stat: 'rareInDive',
    points: 40,
  ),
  AchievementDef(
    id: 'plankton_free',
    name: 'Plankton-Free',
    text: 'Get all 7 answers accepted with no Plankton.',
    goal: 1,
    stat: 'planktonFree',
    points: 60,
  ),
  AchievementDef(
    id: 'trench_dweller',
    name: 'Trench Dweller',
    text: 'Score 450 or more in one dive.',
    goal: 450,
    stat: 'bestScore',
    points: 80,
  ),
  AchievementDef(
    id: 'abyss_walker',
    name: 'Abyss Walker',
    text: 'Score 600 or more in one dive.',
    goal: 600,
    stat: 'bestScore',
    points: 100,
  ),
];

class AchievementProgressItem {
  const AchievementProgressItem({
    required this.def,
    required this.value,
    required this.earned,
    this.earnedAtMs,
  });

  final AchievementDef def;
  final int value;
  final bool earned;
  final int? earnedAtMs;
}

Map<String, int> computeAchievementStats(
  List<DiveHistoryEntry> dives,
  int bestStreak,
) {
  final s = <String, int>{
    'dives': dives.length,
    'unlimited': 0,
    'streak': bestStreak,
    'deepcuts': 0,
    'tooclever': 0,
    'gems': 0,
    'gemsInDive': 0,
    'rareInDive': 0,
    'planktonFree': 0,
    'bestScore': 0,
  };
  const deepTiers = {TierId.rare, TierId.deepcut, TierId.krillion};
  for (final dive in dives) {
    final results = dive.results;
    if (dive.mode != 'daily') {
      s['unlimited'] = s['unlimited']! + 1;
    }
    int countTier(TierId t) => results.where((r) => r.tier == t).length;
    s['deepcuts'] = s['deepcuts']! + countTier(TierId.deepcut);
    s['tooclever'] = s['tooclever']! + countTier(TierId.tooclever);
    final gems = countTier(TierId.krillion);
    s['gems'] = s['gems']! + gems;
    if (gems > s['gemsInDive']!) s['gemsInDive'] = gems;
    final deepCount = results.where((r) => deepTiers.contains(r.tier)).length;
    if (deepCount > s['rareInDive']!) s['rareInDive'] = deepCount;
    if (results.length == 7 &&
        results.every((r) => r.tier != null && r.tier != TierId.plankton)) {
      s['planktonFree'] = 1;
    }
    if (dive.score > s['bestScore']!) s['bestScore'] = dive.score;
  }
  return s;
}

List<AchievementProgressItem> computeAchievementProgress(
  Map<String, int> stats,
  Map<String, int> seenTimestamps,
) {
  return kAchievements.map((def) {
    final raw = stats[def.stat] ?? 0;
    final earnedByStats = raw >= def.goal;
    final seenAt = seenTimestamps[def.id];
    final earned = earnedByStats || seenAt != null;
    final value = earned ? def.goal : raw.clamp(0, def.goal);
    return AchievementProgressItem(
      def: def,
      value: value,
      earned: earned,
      earnedAtMs: seenAt,
    );
  }).toList();
}
