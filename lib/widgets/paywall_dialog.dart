import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:krakion_flutter/controllers/game_controller.dart';
import 'package:krakion_flutter/widgets/pixel_frame.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showPaywallDialog(BuildContext context, GameController ctrl) async {
  await ctrl.pauseGame();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierColor: const Color(0xCC02060E),
    builder: (ctx) => _PaywallDialog(ctrl: ctrl),
  );
  await ctrl.resumeGame();
}

class _PaywallDialog extends StatefulWidget {
  const _PaywallDialog({required this.ctrl});

  final GameController ctrl;

  @override
  State<_PaywallDialog> createState() => _PaywallDialogState();
}

class _PaywallDialogState extends State<_PaywallDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    widget.ctrl.iapService.init();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final iap = widget.ctrl.iapService;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: AnimatedBuilder(
          animation: Listenable.merge([iap, _pulse]),
          builder: (context, _) {
            final glowAlpha = 0.25 + 0.2 * _pulse.value;
            final price = iap.displayPrice;

            return PixelFrame(
              backgroundColor: const Color(0xF7050B18),
              borderColor: const Color(0xFFFFD166),
              glowColor: const Color(0xFFFFD166).withValues(alpha: glowAlpha),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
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
                    // Art header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Transform.translate(
                          offset: Offset(0, -4 * _pulse.value),
                          child: SvgPicture.asset(
                            'assets/images/krill-gold.svg',
                            width: 44,
                            height: 44,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Transform.translate(
                          offset: Offset(0, 4 * _pulse.value),
                          child: SvgPicture.asset(
                            'assets/images/kraken.svg',
                            width: 64,
                            height: 64,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'KRAKION · DEEP PASS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 16,
                        letterSpacing: 3,
                        color: Color(0xFFFFD166),
                      ),
                    ),
                    Text(
                      iap.isPro ? 'DEEP PASS ACTIVE' : 'DIVE WITHOUT LIMITS',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'VT323',
                        fontSize: 36,
                        height: 1.0,
                        letterSpacing: 1.5,
                        color: Color(0xFFE8F1FF),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Perk list
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0x990A162B),
                        border: Border.all(color: const Color(0x444DE3FF)),
                      ),
                      child: const Column(
                        children: [
                          _PerkRow(
                            icon: Icons.block,
                            title: 'Remove all ads',
                            subtitle: 'Zero banners or interruptions',
                          ),
                          SizedBox(height: 8),
                          _PerkRow(
                            icon: Icons.all_inclusive,
                            title: 'Unlimited deep dives',
                            subtitle: 'Endless prompts & full AI validation',
                          ),
                          SizedBox(height: 8),
                          _PerkRow(
                            icon: Icons.inventory_2_outlined,
                            title: 'All 8 themed packs unlocked',
                            subtitle: '480+ hand-crafted trivia games',
                          ),
                          SizedBox(height: 8),
                          _PerkRow(
                            icon: Icons.cloud_done_outlined,
                            title: 'Server-side unlock',
                            subtitle: 'Verified & synced to your diver ID',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (iap.isPro) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0x224DE3FF),
                          border: Border.all(color: const Color(0xFF4DE3FF)),
                        ),
                        child: const Text(
                          '★ Your Deep Pass subscription is active. All themed packs, unlimited dives, and ad-free play are unlocked!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'VT323',
                            fontSize: 19,
                            color: Color(0xFF4DE3FF),
                          ),
                        ),
                      ),
                    ] else ...[
                      // Weekly Plan Card
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0x33FFD166), Color(0x22FF5D8F)],
                          ),
                          border: Border.all(
                            color: const Color(0xFFFFD166),
                            width: 2,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'WEEKLY DEEP PASS',
                                    style: TextStyle(
                                      fontFamily: 'VT323',
                                      fontSize: 22,
                                      color: Color(0xFFFFD166),
                                    ),
                                  ),
                                  Text(
                                    'Auto-renewing · Cancel anytime',
                                    style: TextStyle(
                                      fontFamily: 'VT323',
                                      fontSize: 15,
                                      color: Color(0xFF9FD0FF),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  price,
                                  style: const TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 30,
                                    height: 0.95,
                                    color: Color(0xFFE8F1FF),
                                  ),
                                ),
                                const Text(
                                  '/ week',
                                  style: TextStyle(
                                    fontFamily: 'VT323',
                                    fontSize: 16,
                                    color: Color(0xFF8FA3C4),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Subscribe CTA
                      ElevatedButton(
                        onPressed: iap.isBusy ? null : iap.subscribeWeekly,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD166),
                          foregroundColor: const Color(0xFF050A14),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: const RoundedRectangleBorder(),
                          elevation: 0,
                        ),
                        child: Text(
                          iap.isBusy
                              ? 'CONNECTING…'
                              : 'SUBSCRIBE · $price/WEEK',
                          style: const TextStyle(
                            fontFamily: 'VT323',
                            fontSize: 24,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),

                    // Restore purchases
                    OutlinedButton(
                      onPressed: iap.isBusy ? null : iap.restorePurchases,
                      child: const Text('Restore Purchases'),
                    ),

                    if (iap.statusMessage != null &&
                        iap.statusMessage!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        iap.statusMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 16,
                          color: Color(0xFF4DE3FF),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // Apple StoreKit required subscription disclosure
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          fontFamily: 'VT323',
                          fontSize: 14,
                          color: Color(0xFF7D93B8),
                        ),
                        children: [
                          TextSpan(
                            text:
                                'Auto-renewing subscription: $price per week. Payment is charged to your Apple ID account at confirmation and renews automatically unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in App Store Account Settings. ',
                          ),
                          TextSpan(
                            text: 'Terms of Use',
                            style: const TextStyle(
                              color: Color(0xFF4DE3FF),
                              decoration: TextDecoration.underline,
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () => launchUrl(
                                    Uri.parse(
                                      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
                                    ),
                                    mode: LaunchMode.externalApplication,
                                  ),
                          ),
                          const TextSpan(text: ' · '),
                          TextSpan(
                            text: 'Privacy Policy',
                            style: const TextStyle(
                              color: Color(0xFF4DE3FF),
                              decoration: TextDecoration.underline,
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () => launchUrl(
                                    Uri.parse(
                                        'https://krakion.apppage.net/privacy-policy'),
                                    mode: LaunchMode.externalApplication,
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
    );
  }
}

class _PerkRow extends StatelessWidget {
  const _PerkRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFFFD166)),
            color: const Color(0x22FFD166),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFFFFD166)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 20,
                  height: 1.0,
                  color: Color(0xFFE8F1FF),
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
      ],
    );
  }
}
