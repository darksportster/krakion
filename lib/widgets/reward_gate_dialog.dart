import 'package:flutter/material.dart';
import 'package:krakion_flutter/controllers/game_controller.dart';
import 'package:krakion_flutter/widgets/paywall_dialog.dart';
import 'package:krakion_flutter/widgets/pixel_frame.dart';

/// Prompts non-subscribers to watch 3 rewarded ads (or subscribe to Deep Pass)
/// before entering Unlimited mode or choosing/switching a Themed Pack.
/// Returns `true` if access is granted.
Future<bool> ensureModeAccess(
  BuildContext context,
  GameController ctrl, {
  required String gateKey,
  required String title,
  required String subtitle,
}) async {
  if (ctrl.hasAccessToMode(gateKey)) {
    await ctrl.consumeModeGate(gateKey);
    return true;
  }

  await ctrl.pauseGame();
  if (!context.mounted) return false;

  final granted = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0xCC02060E),
    builder: (ctx) => _RewardGateDialog(
      ctrl: ctrl,
      gateKey: gateKey,
      title: title,
      subtitle: subtitle,
    ),
  );

  await ctrl.resumeGame();
  if (granted == true) {
    await ctrl.consumeModeGate(gateKey);
    return true;
  }
  return false;
}

class _RewardGateDialog extends StatefulWidget {
  const _RewardGateDialog({
    required this.ctrl,
    required this.gateKey,
    required this.title,
    required this.subtitle,
  });

  final GameController ctrl;
  final String gateKey;
  final String title;
  final String subtitle;

  @override
  State<_RewardGateDialog> createState() => _RewardGateDialogState();
}

class _RewardGateDialogState extends State<_RewardGateDialog> {
  bool _loading = false;
  String? _status;

  Future<void> _watchAd() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _status = 'Loading rewarded ad…';
    });

    final earned = await widget.ctrl.watchRewardForMode(widget.gateKey);
    if (!mounted) return;

    if (!earned) {
      setState(() {
        _loading = false;
        _status = 'Ad not completed or unavailable. Please try again.';
      });
      return;
    }

    final count = widget.ctrl.rewardGateProgress(widget.gateKey);
    if (count >= 3) {
      Navigator.pop(context, true);
      return;
    }

    setState(() {
      _loading = false;
      _status = 'Reward $count of 3 earned! Watch ${3 - count} more to unlock.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final count = ctrl.rewardGateProgress(widget.gateKey);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: PixelFrame(
          backgroundColor: const Color(0xF7050B18),
          borderColor: const Color(0xFF4DE3FF),
          glowColor: const Color(0xFF4DE3FF),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF8FA3C4)),
                  onPressed: () => Navigator.pop(context, false),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
              const Text(
                'REWARDED ACCESS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 15,
                  letterSpacing: 3,
                  color: Color(0xFF4DE3FF),
                ),
              ),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 32,
                  color: Color(0xFFE8F1FF),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 18,
                  color: Color(0xFF9FD0FF),
                ),
              ),
              const SizedBox(height: 16),

              // 3-step progress bar
              Row(
                children: List.generate(3, (i) {
                  final filled = i < count;
                  return Expanded(
                    child: Container(
                      height: 14,
                      margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: filled
                            ? const Color(0xFF4DE3FF)
                            : const Color(0xFF10203A),
                        border: Border.all(
                          color: filled
                              ? const Color(0xFFE8F1FF)
                              : const Color(0xFF3E526E),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              Text(
                '$count / 3 REWARDED ADS WATCHED',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'VT323',
                  fontSize: 18,
                  letterSpacing: 1.5,
                  color: Color(0xFF4DE3FF),
                ),
              ),
              const SizedBox(height: 14),

              ElevatedButton(
                onPressed: _loading ? null : _watchAd,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4DE3FF),
                  foregroundColor: const Color(0xFF050A14),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: const RoundedRectangleBorder(),
                ),
                child: Text(
                  _loading
                      ? 'LOADING AD…'
                      : '▶ WATCH REWARDED AD (${count + 1}/3)',
                  style: const TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              OutlinedButton(
                onPressed: () {
                  Navigator.pop(context, false);
                  showPaywallDialog(context, ctrl);
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFFFD166)),
                  foregroundColor: const Color(0xFFFFD166),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  'OR UNLOCK ALL · ${ctrl.iapService.displayPrice}/WEEK ★',
                  style: const TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 20,
                  ),
                ),
              ),

              if (_status != null) ...[
                const SizedBox(height: 10),
                Text(
                  _status!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 16,
                    color: Color(0xFFFFD166),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
