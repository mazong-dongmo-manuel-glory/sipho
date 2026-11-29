import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../app/l10n/app_localizations.dart';
import '../../../core/theme/sipho_palette.dart';
import '../../../core/theme/sipho_typography.dart';
import '../../../core/widgets/sipho_button_3d.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_repository.dart';

/// Where a cold start should go.
/// A signed-in person never stays on the marketing splash.
/// `onboardingDone == null` means the profile could not be read: home, not the splash.
String? destinationForSession({
  required bool signedIn,
  required bool? onboardingDone,
}) {
  if (!signedIn) return null;
  if (onboardingDone == false) return '/onboarding';
  return '/home';
}

/// Frame 01 · Démarrage · Épuré (Figma `2:28911`).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _showPitch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolve());
  }

  Future<void> _resolve() async {
    final next = await _destination();
    if (!mounted) return;
    if (next != null) {
      context.go(next);
      return;
    }
    setState(() => _showPitch = true);
  }

  Future<String?> _destination() async {
    final auth = ref.read(authRepositoryProvider);
    var user = auth.currentUser;
    if (user == null) {
      try {
        user = await auth
            .authStateChanges()
            .firstWhere((candidate) => candidate != null)
            .timeout(const Duration(seconds: 2));
      } on TimeoutException {
        user = auth.currentUser;
      } catch (_) {
        user = auth.currentUser;
      }
    }
    if (user == null) return null;
    bool? onboardingDone;
    try {
      final profile = await ref.read(userRepositoryProvider).getProfile(user.uid);
      onboardingDone = profile?.onboardingDone;
    } catch (_) {
      onboardingDone = null;
    }
    return destinationForSession(
      signedIn: true,
      onboardingDone: onboardingDone,
    );
  }

  Future<void> _enter() async {
    final next = await _destination();
    if (!mounted) return;
    context.go(next ?? '/login');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_showPitch) {
      return Scaffold(
        backgroundColor: SiphoPalette.background(context),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: SiphoPalette.background(context),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.welcomeWordmark,
                style: SiphoTypography.amountHero.copyWith(
                  color: SiphoPalette.textPrimary(context),
                  fontSize: 40,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 136,
                height: 136,
                child: SvgPicture.asset(
                  'assets/images/sipho_happy.svg',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.splashTagline,
                style: SiphoTypography.title.copyWith(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: SiphoPalette.textPrimary(context),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.splashLead,
                style: SiphoTypography.body.copyWith(
                  color: SiphoPalette.textSecondary(context),
                  fontSize: 16,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.splashKicker,
                style: SiphoTypography.label.copyWith(
                  fontWeight: FontWeight.w800,
                  color: SiphoPalette.textSecondary(context),
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              SiphoButton3D(
                label: l10n.splashCta,
                variant: SiphoButtonVariant.dark,
                onPressed: _enter,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
