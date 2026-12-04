import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:krakion_flutter/controllers/game_controller.dart';
import 'package:krakion_flutter/models/achievements.dart';
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';
import 'package:krakion_flutter/theme/pack_themes.dart';
import 'package:krakion_flutter/widgets/paywall_dialog.dart';
import 'package:krakion_flutter/widgets/pixel_frame.dart';
import 'package:krakion_flutter/widgets/reward_gate_dialog.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> _withPause(
  BuildContext context,
  GameController ctrl,
  Widget Function(BuildContext) builder,
) async {
  await ctrl.pauseGame();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierColor: const Color(0xBB02060E),
    builder: builder,
  );
  await ctrl.resumeGame();
}

Future<void> showMenuDialog(BuildContext context, GameController ctrl) {
  return _withPause(
    context,
    ctrl,
    (ctx) => _PanelDialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'KRAKION',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: 16,
              letterSpacing: 3,
              color: Color(0xFF4DE3FF),
            ),
          ),
          const Text(
            'MENU',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: 34,
              letterSpacing: 2,
              color: Color(0xFFE8F1FF),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MenuTile(
                icon: Icons.arrow_downward,
                label: 'Daily dive',
                selected: ctrl.mode == GameMode.daily,
                onTap: () {
                  Navigator.pop(ctx);
                  ctrl.setMode(GameMode.daily);
                },
              ),
              _MenuTile(
                icon: Icons.all_inclusive,
                label: 'Unlimited',
                selected: ctrl.mode == GameMode.unlimited,
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await ensureModeAccess(
                    context,
                    ctrl,
                    gateKey: 'unlimited',
                    title: 'UNLOCK UNLIMITED',
                    subtitle:
                        'Watch 3 rewarded ads to dive Unlimited, or get Deep Pass.',
                  );
                  if (ok) ctrl.setMode(GameMode.unlimited);
                },
              ),
              _MenuTile(
                icon: Icons.inventory_2_outlined,
                label: 'Themed packs',
                selected: ctrl.mode == GameMode.pack,
                onTap: () {
                  Navigator.pop(ctx);
                  showPacksDialog(context, ctrl);
                },
              ),
              _MenuTile(
                icon: Icons.bar_chart,
                label: 'Statistics',
                onTap: () {
                  Navigator.pop(ctx);
                  showLogbookDialog(context, ctrl);
                },
              ),
              _MenuTile(
                icon: Icons.pets,
                label: 'Dive buddy',
                onTap: () {
                  Navigator.pop(ctx);
                  showWardrobeDialog(context, ctrl);
                },
              ),
              _MenuTile(
                icon: Icons.emoji_events_outlined,
                label: 'Achievements',
                onTap: () {
                  Navigator.pop(ctx);
                  showAchievementsDialog(context, ctrl);
                },
              ),
              _MenuTile(
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: () {
                  Navigator.pop(ctx);
                  showSettingsDialog(context, ctrl);
                },
              ),
              _MenuTile(
                icon: Icons.menu_book_outlined,
                label: 'Guide',
                onTap: () {
                  Navigator.pop(ctx);
                  showGuideDialog(context, ctrl);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          _MenuLinkCard(
            title: ctrl.iapService.isPro
                ? 'DEEP PASS · ACTIVE ★'
                : 'DEEP PASS · ${ctrl.iapService.displayPrice}/WK',
            subtitle: ctrl.iapService.isPro
                ? 'All themed packs, unlimited dives & no ads'
                : 'Remove ads & unlock unlimited themed dives',
            onTap: () {
              Navigator.pop(ctx);
              showPaywallDialog(context, ctrl);
            },
          ),
          const SizedBox(height: 8),
          _MenuLinkCard(
            title: 'RATE KRAKION',
            subtitle: 'Leave a review on the App Store',
            onTap: () {
              Navigator.pop(ctx);
              ctrl.reviewService.openStoreListing();
            },
          ),
          const SizedBox(height: 8),
          _MenuLinkCard(
            title: 'PRIVACY',
            subtitle: 'What data the game keeps and why',
            onTap: () => launchUrl(
              Uri.parse('https://krakion.apppage.net/privacy-policy'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          const SizedBox(height: 8),
          _MenuLinkCard(
            title: 'FEEDBACK',
            subtitle: 'zenith.llcg@outlook.com',
            onTap: () => launchUrl(Uri.parse('mailto:zenith.llcg@outlook.com')),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your timer pauses while the menu is open.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: 16,
              color: Color(0xFF8FA3C4),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> showSettingsDialog(BuildContext context, GameController ctrl) {
  return _withPause(
    context,
    ctrl,
    (ctx) => _PanelDialog(
      child: AnimatedBuilder(
        animation: ctrl,
        builder: (_, _) {
          final s = ctrl.settings;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Settings',
                style: TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 32,
                  color: Color(0xFFE8F1FF),
                ),
              ),
              const SizedBox(height: 8),
              _SettingToggle(
                title: 'Sound effects',
                subtitle: 'Synthesized blips, sinks and splashes.',
                value: !s.muted,
                onChanged: (v) {
                  ctrl.updateSettings(s.copyWith(muted: !v));
                  if (v) ctrl.sound.playEvent('blub');
                },
              ),
              _SettingToggle(
                title: 'Haptics',
                subtitle:
                    'Vibration while typing, on countdown and when answers land.',
                value: s.haptics,
                onChanged: (v) => ctrl.updateSettings(s.copyWith(haptics: v)),
              ),
              _SettingToggle(
                title: 'Low-power mode',
                subtitle: 'Lighter graphics and fewer background animations.',
                value: s.lowPower,
                onChanged: (v) => ctrl.updateSettings(s.copyWith(lowPower: v)),
              ),
              _SettingToggle(
                title: 'Colorblind mode',
                subtitle: 'Brighter text and more separated tier colors.',
                value: s.colorblind,
                onChanged: (v) =>
                    ctrl.updateSettings(s.copyWith(colorblind: v)),
              ),
              _SettingToggle(
                title: 'Answer corrections',
                subtitle: 'Preview corrected answers before scoring.',
                value: s.corrections,
                onChanged: (v) =>
                    ctrl.updateSettings(s.copyWith(corrections: v)),
              ),
              _SettingToggle(
                title: 'Clear rejected entries',
                subtitle: 'Empty the answer box after a failed attempt.',
                value: s.clearRejected,
                onChanged: (v) =>
                    ctrl.updateSettings(s.copyWith(clearRejected: v)),
              ),
              _SettingToggle(
                title: 'Share link',
                subtitle: 'Add a link to the game in shared results.',
                value: s.shareLink,
                onChanged: (v) => ctrl.updateSettings(s.copyWith(shareLink: v)),
              ),
            ],
          );
        },
      ),
    ),
  );
}

Future<void> showLogbookDialog(BuildContext context, GameController ctrl) {
  var showDaily = ctrl.mode == GameMode.daily;
  return _withPause(
    context,
    ctrl,
    (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final stats = ctrl.storage.computeHistoryStats();
        final entries = (showDaily ? stats.daily : stats.unlimited).toList()
          ..sort((a, b) => b.at.compareTo(a.at));
        final tiles = showDaily
            ? [
                ('${stats.currentStreak}', 'Current streak'),
                ('${stats.bestStreak}', 'Best streak'),
                ('${stats.daily.length}', 'Daily dives'),
                ('${stats.bestDailyScore}', 'Best daily score'),
              ]
            : [
                ('${stats.unlimited.length}', 'Games played'),
                ('${stats.bestUnlimitedScore}', 'Best score'),
                ('${stats.averageUnlimitedScore}', 'Average score'),
                ('${stats.unlimitedKrakens}', 'Krakens found'),
              ];

        return _PanelDialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'YOUR DIVER’S STATISTICS',
                style: TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 15,
                  letterSpacing: 2,
                  color: Color(0xFF4DE3FF),
                ),
              ),
              const Text(
                'Statistics',
                style: TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 32,
                  color: Color(0xFFE8F1FF),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: showDaily
                            ? const Color(0x284DE3FF)
                            : Colors.transparent,
                      ),
                      onPressed: () => setState(() => showDaily = true),
                      child: const Text('Daily'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: !showDaily
                            ? const Color(0x284DE3FF)
                            : Colors.transparent,
                      ),
                      onPressed: () => setState(() => showDaily = false),
                      child: const Text('Unlimited ∞'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 2.3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                children: tiles
                    .map(
                      (t) => Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0x404DE3FF)),
                          color: const Color(0x88081224),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              t.$1,
                              style: const TextStyle(
                                fontFamily: 'VT323',
                                fontSize: 26,
                                height: 1,
                                color: Color(0xFF4DE3FF),
                              ),
                            ),
                            Text(
                              t.$2,
                              style: const TextStyle(
                                fontFamily: 'VT323',
                                fontSize: 15,
                                color: Color(0xFF8FA3C4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: entries.isEmpty
                    ? Text(
                        showDaily
                            ? 'Your next daily dive starts these statistics.'
                            : 'No unlimited games yet. Keep diving ∞',
                        style: const TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 17,
                          color: Color(0xFF8FA3C4),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: entries.take(30).length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: Color(0x224DE3FF)),
                        itemBuilder: (_, i) {
                          final r = entries[i];
                          final lbl = showDaily
                              ? '#${r.dayNumber}'
                              : r.gameId != null
                                  ? 'game #${r.gameId}'
                                  : 'unlimited';
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${r.date}  $lbl',
                                  style: const TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 17,
                                    color: Color(0xFFE8F1FF),
                                  ),
                                ),
                                Text(
                                  '${r.score} pts · ${r.score * 10}m',
                                  style: const TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 17,
                                    color: Color(0xFF9FD0FF),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  final json = ctrl.storage.exportHistoryJson();
                  SharePlus.instance.share(
                    ShareParams(
                      text: json,
                      subject: 'krakion-game-history.json',
                    ),
                  );
                },
                child: const Text('Export my history ↓'),
              ),
              const SizedBox(height: 6),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  showAchievementsDialog(context, ctrl);
                },
                child: const Text('Achievements →'),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showWardrobeDialog(BuildContext context, GameController ctrl) {
  return _withPause(
    context,
    ctrl,
    (ctx) => AnimatedBuilder(
      animation: ctrl,
      builder: (_, _) {
        final bestStreak = ctrl.storage.computeHistoryStats().bestStreak;
        return _PanelDialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Dive buddy',
                style: TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 32,
                  color: Color(0xFFE8F1FF),
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.85,
                children: kBuddyOptions.map((b) {
                  final unlocked = bestStreak >= b.streak;
                  final selected = ctrl.settings.buddy == b.id;
                  return InkWell(
                    onTap: unlocked
                        ? () {
                            ctrl.updateSettings(
                              ctrl.settings.copyWith(buddy: b.id),
                            );
                            ctrl.pokeMascot();
                          }
                        : null,
                    child: Opacity(
                      opacity: unlocked ? 1.0 : 0.4,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF4DE3FF)
                                : const Color(0x407D93B8),
                            width: selected ? 2 : 1,
                          ),
                          color: selected
                              ? const Color(0x284DE3FF)
                              : const Color(0x88081224),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              b.assetPath,
                              width: 38,
                              height: 38,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              b.name,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'VT323',
                                fontSize: 15,
                                color: Color(0xFFE8F1FF),
                              ),
                            ),
                            Text(
                              unlocked ? 'Earned' : '${b.streak}d streak',
                              style: const TextStyle(
                                fontFamily: 'VT323',
                                fontSize: 13,
                                color: Color(0xFF8FA3C4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              const Text(
                'Earn buddies with your best daily streak.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 16,
                  color: Color(0xFF8FA3C4),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showAchievementsDialog(BuildContext context, GameController ctrl) {
  return _withPause(
    context,
    ctrl,
    (ctx) {
      final history = ctrl.storage.computeHistoryStats();
      final seen = ctrl.storage.loadEarnedBadges();
      final list = computeAchievementProgress(
        computeAchievementStats(
          history.all.values.toList(),
          history.bestStreak,
        ),
        seen,
      );
      final unlockedCount = list.where((a) => a.earned).length;

      return _PanelDialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'DIVER’S HONOURS',
              style: TextStyle(
                fontFamily: 'VT323',
                fontSize: 15,
                letterSpacing: 2,
                color: Color(0xFF4DE3FF),
              ),
            ),
            const Text(
              'Achievements',
              style: TextStyle(
                fontFamily: 'VT323',
                fontSize: 32,
                color: Color(0xFFE8F1FF),
              ),
            ),
            Text(
              '$unlockedCount of ${list.length} unlocked',
              style: const TextStyle(
                fontFamily: 'VT323',
                fontSize: 17,
                color: Color(0xFF8FA3C4),
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final item = list[i];
                  return Opacity(
                    opacity: item.earned ? 1.0 : 0.55,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: item.earned
                              ? const Color(0xFFFFD166)
                              : const Color(0x337D93B8),
                        ),
                        color: const Color(0x88081224),
                      ),
                      child: Row(
                        children: [
                          SvgPicture.asset(
                            item.def.assetPath,
                            width: 44,
                            height: 44,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.def.name,
                                  style: const TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 20,
                                    color: Color(0xFFE8F1FF),
                                  ),
                                ),
                                Text(
                                  item.def.text,
                                  style: const TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 16,
                                    color: Color(0xFF9FD0FF),
                                  ),
                                ),
                                if (!item.earned && item.def.goal > 1) ...[
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value: item.value / item.def.goal,
                                    backgroundColor: const Color(0xFF1A2940),
                                    color: const Color(0xFF4DE3FF),
                                  ),
                                  Text(
                                    '${item.value} / ${item.def.goal}',
                                    style: const TextStyle(
                                      fontFamily: 'VT323',
                                      fontSize: 14,
                                      color: Color(0xFF8FA3C4),
                                    ),
                                  ),
                                ] else
                                  Text(
                                    item.earned ? 'Earned' : 'Locked',
                                    style: TextStyle(
                                      fontFamily: 'VT323',
                                      fontSize: 14,
                                      color: item.earned
                                          ? const Color(0xFFFFD166)
                                          : const Color(0xFF8FA3C4),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> showPacksDialog(BuildContext context, GameController ctrl) {
  const defaultPackNames = {
    'geography': 'Geography',
    'movies_tv': 'Movies & TV',
    'gaming_pop': 'Gaming & Pop',
    'food_drink': 'Food & Drink',
    'science_nature': 'Science & Nature',
    'music_arts': 'Music & Arts',
    'sports': 'Sports',
    'words': 'Words',
  };

  return _withPause(
    context,
    ctrl,
    (ctx) => FutureBuilder<List<TopicPack>?>(
      future: ctrl.loadTopics(),
      builder: (_, snap) {
        final list = snap.data ??
            ctrl.cachedTopics ??
            defaultPackNames.entries
                .map((e) => TopicPack(
                      id: e.key,
                      name: e.value,
                      subtitle: 'Themed trivia dive',
                      total: 0,
                      completed: 0,
                    ))
                .toList();

        return _PanelDialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'THEMED DIVES · 8 PACKS',
                style: TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 15,
                  letterSpacing: 2,
                  color: Color(0xFF4DE3FF),
                ),
              ),
              const Text(
                'Themed packs',
                style: TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 32,
                  color: Color(0xFFE8F1FF),
                ),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final t = list[i];
                    final accent = lookForPack(t.id).accent;
                    final current =
                        ctrl.mode == GameMode.pack && ctrl.selectedPack == t.id;
                    return InkWell(
                      onTap: () async {
                        Navigator.pop(ctx);
                        final ok = await ensureModeAccess(
                          context,
                          ctrl,
                          gateKey: 'pack_${t.id}',
                          title: 'UNLOCK ${t.name.toUpperCase()}',
                          subtitle:
                              'Watch 3 rewarded ads to choose this pack, or get Deep Pass.',
                        );
                        if (ok) ctrl.setMode(GameMode.pack, packId: t.id);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: current ? accent : accent.withValues(alpha: 0.45),
                            width: current ? 2 : 1,
                          ),
                          color: const Color(0x88081224),
                        ),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              t.assetPath,
                              width: 48,
                              height: 48,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.name,
                                    style: TextStyle(
                                      fontFamily: 'VT323',
                                      fontSize: 22,
                                      color: accent,
                                    ),
                                  ),
                                  if (t.subtitle.isNotEmpty)
                                    Text(
                                      t.subtitle,
                                      style: const TextStyle(
                                        fontFamily: 'VT323',
                                        fontSize: 16,
                                        color: Color(0xFF9FD0FF),
                                      ),
                                    ),
                                  if (t.total > 0)
                                    Text(
                                      '${t.completed} / ${t.total} DIVES',
                                      style: const TextStyle(
                                        fontFamily: 'VT323',
                                        fontSize: 14,
                                        color: Color(0xFF8FA3C4),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (!ctrl.iapService.isPro) ...[
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showPaywallDialog(context, ctrl);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD166),
                    foregroundColor: const Color(0xFF050A14),
                    shape: const RoundedRectangleBorder(),
                  ),
                  child: Text(
                    'UNLOCK ALL PACKS · ${ctrl.iapService.displayPrice}/WK',
                    style: const TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showTutorialDialog(BuildContext context, GameController ctrl) {
  var step = 0;
  final steps = [
    (
      title: '7 prompts · 25 seconds',
      text:
          'Every dive is seven prompts. Read the category, then type one answer that fits before the clock runs out.',
    ),
    (
      title: 'Rare answers sink deeper',
      text:
          'Obvious answers float near the surface. The fewer people who think of yours, the more points it scores and the deeper you dive.',
    ),
    (
      title: 'Hunt the Kraken',
      text:
          'Each prompt hides one Kraken answer worth 100. Beware Clownfish: the obscure pick every trivia buff reaches for scores just 15.',
    ),
    (
      title: 'Daily, Unlimited & Packs',
      text:
          'One Daily Dive for everyone, new at midnight New York time. Play it every day to grow your streak, dive Unlimited whenever you want more, or pick a Themed Pack.',
    ),
  ];

  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xBB02060E),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final s = steps[step];
        final isLast = step == steps.length - 1;
        return _PanelDialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'HOW TO PLAY · ${step + 1}/${steps.length}',
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 15,
                  letterSpacing: 2,
                  color: Color(0xFF4DE3FF),
                ),
              ),
              const SizedBox(height: 12),
              if (step == 1)
                Column(
                  children: [
                    TierId.plankton,
                    TierId.schooler,
                    TierId.rare,
                    TierId.deepcut,
                    TierId.krillion,
                  ].map((id) {
                    final t = kTiers[id]!;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          SvgPicture.asset(t.assetPath, width: 22, height: 22),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 96,
                            child: Text(
                              t.name,
                              style: TextStyle(
                                fontFamily: 'VT323',
                                fontSize: 18,
                                color: t.color,
                              ),
                            ),
                          ),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: t.score / 100,
                              backgroundColor: const Color(0xFF142238),
                              color: t.color,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${t.score}',
                            style: TextStyle(
                              fontFamily: 'VT323',
                              fontSize: 18,
                              color: t.color,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                )
              else if (step == 2)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        SvgPicture.asset('assets/images/kraken.svg',
                            width: 58, height: 58),
                        const Text(
                          '+100',
                          style: TextStyle(
                            fontFamily: 'VT323',
                            fontSize: 22,
                            color: Color(0xFFFFD166),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        SvgPicture.asset('assets/images/tooclever.svg',
                            width: 58, height: 58),
                        const Text(
                          '+15',
                          style: TextStyle(
                            fontFamily: 'VT323',
                            fontSize: 22,
                            color: Color(0xFFFF9F43),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              Text(
                s.title,
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 28,
                  color: Color(0xFFE8F1FF),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.text,
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 19,
                  color: Color(0xFF9FD0FF),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      if (step > 0) {
                        setState(() => step--);
                      } else {
                        ctrl.storage.markTutorialSeen();
                        Navigator.pop(ctx);
                      }
                    },
                    child: Text(step > 0 ? '◀ BACK' : 'SKIP'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (isLast) {
                        ctrl.storage.markTutorialSeen();
                        Navigator.pop(ctx);
                      } else {
                        setState(() => step++);
                      }
                    },
                    child: Text(isLast ? 'LET’S DIVE ▼' : 'NEXT ▶'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showGuideDialog(BuildContext context, GameController ctrl) {
  const sections = [
    (
      'What Krakion is',
      'Krakion is a word-recall trivia game where being right is only half of the job. Each prompt names a category, and the rarer your correct answer is, the further your diver sinks into the ocean.'
    ),
    (
      'How time works',
      'Every round opens with a 3-second reading window during which typing is locked. Then a 25-second clock starts. Opening the menu, settings, or guide pauses the clock.'
    ),
    (
      'The six tiers & points',
      'Plankton (10) · Clownfish (15) · Fish School (30) · Squid (60) · Anglerfish (85) · Kraken (100). Every point equals 10 metres of depth, up to 7,000m.'
    ),
    (
      'The Clownfish trap',
      'Clownfish exists for answers that feel obscure but are exactly what trivia lovers reach for. It scores just 15 points — look for a quieter correct answer instead!'
    ),
    (
      'Daily & Unlimited',
      'One Daily Dive for everyone, resetting at midnight New York time. Daily dives extend your streak; Unlimited and Themed Packs let you dive anytime.'
    ),
  ];

  return _withPause(
    context,
    ctrl,
    (ctx) => _PanelDialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'KRAKION · PLAYER’S MANUAL',
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: 15,
              letterSpacing: 2,
              color: Color(0xFF4DE3FF),
            ),
          ),
          const Text(
            'How to Play Krakion',
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: 30,
              color: Color(0xFFE8F1FF),
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: sections.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sections[i].$1,
                    style: const TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 22,
                      color: Color(0xFFFFD166),
                    ),
                  ),
                  Text(
                    sections[i].$2,
                    style: const TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 18,
                      color: Color(0xFF9FD0FF),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PanelDialog extends StatelessWidget {
  const _PanelDialog({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: PixelFrame(
          backgroundColor: const Color(0xF5071020),
          borderColor: const Color(0xFF4DE3FF),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF8FA3C4)),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          backgroundColor:
              selected ? const Color(0x284DE3FF) : const Color(0x88081224),
          side: BorderSide(
            color: selected ? const Color(0xFF4DE3FF) : const Color(0x407D93B8),
          ),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: const Color(0xFF4DE3FF)),
        label: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'VT323',
            fontSize: 18,
            color: Color(0xFFE8F1FF),
          ),
        ),
      ),
    );
  }
}

class _MenuLinkCard extends StatelessWidget {
  const _MenuLinkCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0x554DE3FF)),
          color: const Color(0x88081224),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 18,
                      color: Color(0xFF4DE3FF),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 15,
                      color: Color(0xFF8FA3C4),
                    ),
                  ),
                ],
              ),
            ),
            const Text(
              '→',
              style: TextStyle(
                fontFamily: 'VT323',
                fontSize: 22,
                color: Color(0xFF4DE3FF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingToggle extends StatelessWidget {
  const _SettingToggle({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'VT323',
          fontSize: 20,
          color: Color(0xFFE8F1FF),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontFamily: 'VT323',
          fontSize: 15,
          color: Color(0xFF8FA3C4),
        ),
      ),
      value: value,
      activeThumbColor: const Color(0xFF4DE3FF),
      onChanged: onChanged,
    );
  }
}
