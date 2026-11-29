import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../app/l10n/app_localizations.dart';
import '../../../core/feedback/feedback_cue.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/firebase/cloud_functions_service.dart';
import '../../../core/theme/sipho_colors.dart';
import '../../../core/theme/sipho_palette.dart';
import '../../../core/theme/sipho_typography.dart';
import '../../../core/widgets/sipho_button_3d.dart';
import '../../../core/widgets/sipho_list_row.dart';
import '../../../core/widgets/sipho_lottie.dart';

/// Frame 17 · Leçon terminée · `completeLesson` avec le vrai lessonId.
class LessonDoneScreen extends ConsumerStatefulWidget {
  final String lessonId;
  final int xp;
  final bool perfect;
  final int durationSeconds;

  const LessonDoneScreen({
    super.key,
    this.lessonId = 'emergency_fund',
    this.xp = 30,
    this.perfect = true,
    this.durationSeconds = 134,
  });

  @override
  ConsumerState<LessonDoneScreen> createState() => _LessonDoneScreenState();
}

class _LessonDoneScreenState extends ConsumerState<LessonDoneScreen> {
  bool _sent = false;
  bool _sending = false;
  String? _error;
  int _awardedXp = 0;

  @override
  void initState() {
    super.initState();
    _awardedXp = widget.xp;
    WidgetsBinding.instance.addPostFrameCallback((_) => _submit());
  }

  Future<void> _submit() async {
    if (_sent || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await ref.read(cloudFunctionsServiceProvider).completeLesson(
          lessonId: widget.lessonId,
          score: widget.perfect ? 100 : 70,
          durationSeconds: widget.durationSeconds < 2 ? 2 : widget.durationSeconds,
        );
    if (!mounted) return;
    if (result['status'] == 'error') {
      setState(() {
        _sending = false;
        _error = result['message']?.toString();
      });
      return;
    }
    _sent = true;
    final serverXp = (result['xpGained'] as num?)?.toInt() ??
        (result['xp'] as num?)?.toInt();
    unawaited(
      ref.read(cloudFunctionsServiceProvider).generateNextLesson(count: 3),
    );
    setState(() {
      _sending = false;
      if (serverXp != null) _awardedXp = serverXp;
    });
    ref.read(feedbackServiceProvider).play(
          result['status'] == 'error' ? SiphoCue.softError : SiphoCue.lessonDone,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final minutes = widget.durationSeconds ~/ 60;
    final seconds = (widget.durationSeconds % 60).toString().padLeft(2, '0');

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
                      l10n.lessonDoneTitle,
                      style: SiphoTypography.title.copyWith(
                        fontSize: 28,
                        color: SiphoPalette.textPrimary(context),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: SiphoTypography.body.copyWith(
                          color: SiphoColors.accentTerra,
                          height: 1.3,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 180,
                      height: 160,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const SiphoLottie(
                            asset: 'assets/animations/confetti_celebration.json',
                            width: 180,
                            height: 160,
                          ),
                          SvgPicture.asset(
                            'assets/images/sipho_celebrating.svg',
                            width: 120,
                            height: 120,
                            fit: BoxFit.contain,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SiphoListRow(title: 'XP gagnés', trailing: '$_awardedXp'),
                    const SiphoSeparator(),
                    SiphoListRow(
                      title: 'Précision',
                      trailing: widget.perfect ? '100 %' : '70 %',
                    ),
                    const SiphoSeparator(),
                    SiphoListRow(title: 'Temps', trailing: '$minutes:$seconds'),
                  ],
                ),
              ),
              SiphoButton3D(
                label: l10n.continueBtn,
                variant: SiphoButtonVariant.dark,
                onPressed: _sending
                    ? null
                    : () {
                        if (!_sent) {
                          _submit();
                          return;
                        }
                        context.go('/learn');
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
