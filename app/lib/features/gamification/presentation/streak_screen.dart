import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../app/l10n/app_localizations.dart';
import '../../../core/firebase/cloud_functions_service.dart';
import '../../../core/theme/sipho_colors.dart';
import '../../../core/theme/sipho_palette.dart';
import '../../../core/theme/sipho_typography.dart';
import '../../../core/widgets/sipho_button_3d.dart';
import '../../../core/widgets/sipho_lottie.dart';
import '../../gamification/data/game_state_provider.dart';

/// Frame 18 · Palier de série · Épuré (+ réparation via `repairStreak`).
class StreakScreen extends ConsumerWidget {
  const StreakScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final days = ref.watch(gameStateProvider).streakDays;

    return Scaffold(
      backgroundColor: SiphoPalette.background(context),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Text(
                      l10n.streakKicker,
                      style: SiphoTypography.label.copyWith(
                        fontWeight: FontWeight.w700,
                        color: SiphoPalette.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '$days',
                      textAlign: TextAlign.center,
                      style: SiphoTypography.amountHero.copyWith(
                        fontSize: 72,
                        color: SiphoPalette.textPrimary(context),
                      ),
                    ),
                    Text(
                      l10n.streakDays,
                      textAlign: TextAlign.center,
                      style: SiphoTypography.title.copyWith(
                        fontSize: 28,
                        color: SiphoPalette.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: SizedBox(
                        width: 140,
                        height: 140,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const SiphoLottie(
                              asset: 'assets/animations/streak_fire.json',
                              width: 140,
                              height: 140,
                            ),
                            SvgPicture.asset(
                              'assets/images/sipho_proud.svg',
                              width: 88,
                              height: 88,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.streakThanks,
                      textAlign: TextAlign.center,
                      style: SiphoTypography.body.copyWith(
                        fontSize: 16,
                        color: SiphoPalette.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SiphoButton3D(
                      label: l10n.streakHelpHeading,
                      variant: SiphoButtonVariant.outline,
                      onPressed: () => context.push('/streak/help'),
                    ),
                    const SizedBox(height: 12),
                    SiphoButton3D(
                      label: l10n.streakRepairCta,
                      variant: SiphoButtonVariant.outline,
                      onPressed: () async {
                        final result = await ref
                            .read(cloudFunctionsServiceProvider)
                            .repairStreak();
                        if (!context.mounted) return;
                        final raw = result['message']?.toString() ?? '';
                        final text = result['status'] == 'error'
                            ? (raw.contains('no-freeze')
                                ? l10n.streakRepairNoFreeze
                                : l10n.streakRepairError)
                            : l10n.streakRepairDone;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(text),
                            backgroundColor: SiphoColors.primaryDark,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              SiphoButton3D(
                label: l10n.continueBtn,
                variant: SiphoButtonVariant.dark,
                onPressed: () => context.go('/chest'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
