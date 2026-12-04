import 'package:flutter/material.dart';

/// The six rarity tiers in Krakion, from surface-level Plankton to the Kraken.
enum TierId {
  plankton,
  tooclever,
  schooler,
  rare,
  deepcut,
  krillion,
}

class TierInfo {
  const TierInfo({
    required this.id,
    required this.name,
    required this.score,
    required this.emoji,
    required this.color,
    required this.colorblindColor,
    required this.blurb,
    required this.assetPath,
    required this.dropDurationMs,
    required this.chartDropPercent,
  });

  final TierId id;
  final String name;
  final int score;
  final String emoji;
  final Color color;
  final Color colorblindColor;
  final String blurb;
  final String assetPath;
  final int dropDurationMs;
  final double chartDropPercent;

  Color displayColor({bool colorblind = false}) =>
      colorblind ? colorblindColor : color;
}

const Map<TierId, TierInfo> kTiers = {
  TierId.plankton: TierInfo(
    id: TierId.plankton,
    name: 'Plankton',
    score: 10,
    emoji: '🫧',
    color: Color(0xFF8FA3C4),
    colorblindColor: Color(0xFFB5C7E3),
    blurb: 'The answer everyone blurts out.',
    assetPath: 'assets/images/plankton.svg',
    dropDurationMs: 3400,
    chartDropPercent: 0.08,
  ),
  TierId.tooclever: TierInfo(
    id: TierId.tooclever,
    name: 'Clownfish',
    score: 15,
    emoji: '🤡',
    color: Color(0xFFFF9F43),
    colorblindColor: Color(0xFFFFB463),
    blurb: 'The obscure answer the whole school thought of.',
    assetPath: 'assets/images/tooclever.svg',
    dropDurationMs: 3000,
    chartDropPercent: 0.18,
  ),
  TierId.schooler: TierInfo(
    id: TierId.schooler,
    name: 'Fish School',
    score: 30,
    emoji: '🐟',
    color: Color(0xFF4DE3FF),
    colorblindColor: Color(0xFF56E8FF),
    blurb: 'Solid — swims with the school.',
    assetPath: 'assets/images/schooler.svg',
    dropDurationMs: 3000,
    chartDropPercent: 0.36,
  ),
  TierId.rare: TierInfo(
    id: TierId.rare,
    name: 'Squid',
    score: 60,
    emoji: '🦑',
    color: Color(0xFFFF5252),
    colorblindColor: Color(0xFFFF7A9E),
    blurb: 'An uncommon answer. Nice pull.',
    assetPath: 'assets/images/rare.svg',
    dropDurationMs: 3400,
    chartDropPercent: 0.60,
  ),
  TierId.deepcut: TierInfo(
    id: TierId.deepcut,
    name: 'Anglerfish',
    score: 85,
    emoji: '🏮',
    color: Color(0xFF9D7BFF),
    colorblindColor: Color(0xFFB9A1FF),
    blurb: 'True obscurity. Few go this deep.',
    assetPath: 'assets/images/deepcut.svg',
    dropDurationMs: 4300,
    chartDropPercent: 0.82,
  ),
  TierId.krillion: TierInfo(
    id: TierId.krillion,
    name: 'Kraken',
    score: 100,
    emoji: '🐙',
    color: Color(0xFFFFD166),
    colorblindColor: Color(0xFFFFE082),
    blurb: 'The designated gem. Trench floor.',
    assetPath: 'assets/images/kraken.svg',
    dropDurationMs: 4600,
    chartDropPercent: 0.97,
  ),
};

TierId? tierFromString(String? raw) {
  if (raw == null) return null;
  for (final t in TierId.values) {
    if (t.name == raw) return t;
  }
  return null;
}

class RatingBand {
  const RatingBand({
    required this.min,
    required this.max,
    required this.tier,
    required this.name,
    required this.text,
  });

  final int min;
  final int max;
  final TierId tier;
  final String name;
  final String text;
}

const List<RatingBand> kBands = [
  RatingBand(
    min: 0,
    max: 150,
    tier: TierId.plankton,
    name: 'Plankton',
    text: 'Plenty of ocean left down there.',
  ),
  RatingBand(
    min: 151,
    max: 250,
    tier: TierId.schooler,
    name: 'Fish School',
    text: 'Swimming with the school.',
  ),
  RatingBand(
    min: 251,
    max: 350,
    tier: TierId.rare,
    name: 'Squid',
    text: 'Below the thermocline. Nice.',
  ),
  RatingBand(
    min: 351,
    max: 449,
    tier: TierId.deepcut,
    name: 'Anglerfish',
    text: 'Seriously deep dive.',
  ),
  RatingBand(
    min: 450,
    max: 700,
    tier: TierId.krillion,
    name: 'Kraken',
    text: 'Trench dweller. Absurd.',
  ),
];

RatingBand bandForScore(int score) {
  for (final band in kBands.reversed) {
    if (score >= band.min) return band;
  }
  return kBands.first;
}
