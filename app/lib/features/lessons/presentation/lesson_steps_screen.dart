import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../app/l10n/app_localizations.dart';
import '../../../core/theme/sipho_colors.dart';
import '../../../core/theme/sipho_palette.dart';
import '../../../core/theme/sipho_typography.dart';
import '../../../core/widgets/sipho_button_3d.dart';
import '../../../core/widgets/sipho_page_header.dart';
import '../domain/lesson_content.dart';

enum LessonStepKind { card, trueFalse, simulation }

/// Frames 37 / 38 / 39 · Étapes de leçon (carte, vrai/faux, mini-simulation).
class LessonStepsScreen extends StatefulWidget {
  final LessonStepKind kind;
  final String lessonId;
  final String title;

  const LessonStepsScreen({
    super.key,
    required this.kind,
    this.lessonId = 'emergency_fund',
    this.title = 'Un coussin pour les imprévus',
  });

  @override
  State<LessonStepsScreen> createState() => _LessonStepsScreenState();
}

class _LessonStepsScreenState extends State<LessonStepsScreen> {
  bool? _trueFalseAnswer;
  bool _checked = false;
  int? _simChoice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    final content = lessonContentFor(widget.lessonId);

    return Scaffold(
      backgroundColor: SiphoPalette.background(context),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(Icons.close_rounded,
                        color: SiphoPalette.textPrimary(context)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: switch (widget.kind) {
                          LessonStepKind.card => 0.25,
                          LessonStepKind.trueFalse => 0.75,
                          LessonStepKind.simulation => 0.9,
                        },
                        minHeight: 8,
                        backgroundColor: SiphoColors.separator,
                        valueColor:
                            const AlwaysStoppedAnimation(SiphoColors.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  if (widget.kind == LessonStepKind.card) ...[
                    SiphoPageHeader(
                      title: widget.title,
                      lead: content.cardBody(fr),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 92,
                        height: 92,
                        child: SvgPicture.asset(
                          'assets/images/sipho_happy.svg',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ] else if (widget.kind == LessonStepKind.trueFalse) ...[
                    SiphoPageHeader(
                      title: content.statement(fr),
                      lead: widget.title,
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 92,
                        height: 92,
                        child: SvgPicture.asset(
                          'assets/images/sipho_happy.svg',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SiphoButton3D(
                      label: l10n.lessonTfTrue,
                      variant: SiphoButtonVariant.dark,
                      onPressed: () => setState(() {
                        _trueFalseAnswer = true;
                        _checked = true;
                      }),
                    ),
                    const SizedBox(height: 12),
                    SiphoButton3D(
                      label: l10n.lessonTfFalse,
                      variant: SiphoButtonVariant.outline,
                      onPressed: () => setState(() {
                        _trueFalseAnswer = false;
                        _checked = true;
                      }),
                    ),
                    if (_checked && _trueFalseAnswer != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        content.statementFeedback(fr, _trueFalseAnswer!),
                        style: SiphoTypography.bodyBold.copyWith(
                          color: _trueFalseAnswer == content.statementIsTrue
                              ? SiphoColors.primary
                              : SiphoColors.accentTerra,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      l10n.lessonTfHint,
                      style: SiphoTypography.body.copyWith(
                        fontSize: 16,
                        color: SiphoPalette.textSecondary(context),
                      ),
                    ),
                  ] else ...[
                    SiphoPageHeader(
                      title: content.question(fr),
                      lead: widget.title,
                    ),
                    const SizedBox(height: 20),
                    for (var i = 0; i < content.options(fr).length; i++) ...[
                      _SimOption(
                        label: content.options(fr)[i],
                        selected: _simChoice == i,
                        onTap: () => setState(() => _simChoice = i),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (_simChoice != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _simChoice == content.correctIndex
                            ? content.explain(fr)
                            : l10n.lessonSimFeedbackOther,
                        style: SiphoTypography.bodyBold.copyWith(
                          color: SiphoPalette.textPrimary(context),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SiphoButton3D(
                label: l10n.continueBtn,
                variant: SiphoButtonVariant.dark,
                onPressed: switch (widget.kind) {
                  LessonStepKind.card => () {
                      context.pushReplacement('/lesson/true-false', extra: {
                        'id': widget.lessonId,
                        'title': widget.title,
                      });
                    },
                  LessonStepKind.trueFalse => !_checked
                      ? null
                      : () {
                          context.pushReplacement('/quiz', extra: {
                            'id': widget.lessonId,
                            'title': widget.title,
                          });
                        },
                  LessonStepKind.simulation => _simChoice == null
                      ? null
                      : () {
                          context.pushReplacement('/quiz', extra: {
                            'id': widget.lessonId,
                            'title': widget.title,
                          });
                        },
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SimOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected
              ? SiphoPalette.selectedChip(context)
              : SiphoPalette.softSurface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? SiphoColors.primary : SiphoPalette.separator(context),
          ),
        ),
        child: Text(
          label,
          style: SiphoTypography.bodyBold.copyWith(
            fontSize: 16,
            color: SiphoPalette.textPrimary(context),
          ),
        ),
      ),
    );
  }
}
