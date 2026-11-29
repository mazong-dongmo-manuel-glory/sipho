import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/l10n/app_localizations.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../../../core/theme/sipho_colors.dart';
import '../../../core/theme/sipho_palette.dart';
import '../../../core/theme/sipho_typography.dart';
import '../../../core/widgets/sipho_button_3d.dart';
import '../../../core/widgets/sipho_page_header.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/ai_lesson.dart';

/// Joue une leçon IA (`gen_00N` ou slot pays) au lieu du contenu du fonds d’urgence.
class AiLessonPlayerScreen extends ConsumerStatefulWidget {
  final String lessonId;
  final String title;
  final Map<String, dynamic>? lesson;

  const AiLessonPlayerScreen({
    super.key,
    required this.lessonId,
    this.title = '',
    this.lesson,
  });

  @override
  ConsumerState<AiLessonPlayerScreen> createState() =>
      _AiLessonPlayerScreenState();
}

class _AiLessonPlayerScreenState extends ConsumerState<AiLessonPlayerScreen> {
  AiLesson? _lesson;
  bool _loading = true;
  int _index = 0;
  int? _picked;
  bool _checked = false;
  bool _everWrong = false;
  final _startedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    final parsed = AiLesson.tryParse(widget.lessonId, widget.lesson);
    if (parsed != null) {
      _lesson = parsed;
      _loading = false;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    final uid = ref.read(authUidProvider);
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final snap = await ref
          .read(firestoreProvider)
          .doc('users/$uid/aiLessons/${widget.lessonId}')
          .get();
      final lesson = AiLesson.tryParse(widget.lessonId, snap.data());
      if (!mounted) return;
      setState(() {
        _lesson = lesson;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _advance() {
    final lesson = _lesson;
    if (lesson == null) return;
    final step = lesson.steps[_index];
    if (step.type != AiLessonStepType.info) {
      if (_picked == null) return;
      if (!_checked) {
        final wrong = step.type == AiLessonStepType.quiz
            ? _picked != step.correctIndex
            : (_picked == 1) != step.answer;
        setState(() {
          _checked = true;
          if (wrong) _everWrong = true;
        });
        return;
      }
      final correct = step.type == AiLessonStepType.quiz
          ? _picked == step.correctIndex
          : (_picked == 1) == step.answer;
      if (!correct) {
        setState(() {
          _checked = false;
          _picked = null;
        });
        return;
      }
    }
    if (_index >= lesson.steps.length - 1) {
      final seconds = DateTime.now().difference(_startedAt).inSeconds;
      context.push('/lesson-done', extra: {
        'lessonId': lesson.id,
        'xp': _everWrong ? 20 : 30,
        'perfect': !_everWrong,
        'durationSeconds': seconds < 2 ? 2 : seconds,
      });
      return;
    }
    setState(() {
      _index += 1;
      _picked = null;
      _checked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lesson = _lesson;

    return Scaffold(
      backgroundColor: SiphoPalette.background(context),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : lesson == null
                ? _Missing(message: l10n.authErrorGeneric, onClose: () => context.pop())
                : Column(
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
                                  value: (_index + 1) / lesson.steps.length,
                                  minHeight: 8,
                                  backgroundColor: SiphoColors.separator,
                                  valueColor: const AlwaysStoppedAnimation(
                                    SiphoColors.primary,
                                  ),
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
                            _StepBody(
                              lesson: lesson,
                              step: lesson.steps[_index],
                              picked: _picked,
                              checked: _checked,
                              trueLabel: l10n.lessonTfTrue,
                              falseLabel: l10n.lessonTfFalse,
                              onPick: (i) => setState(() => _picked = i),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: SiphoButton3D(
                          label: lesson.steps[_index].type !=
                                      AiLessonStepType.info &&
                                  !_checked
                              ? l10n.quizCheck
                              : l10n.continueBtn,
                          variant: SiphoButtonVariant.dark,
                          onPressed: lesson.steps[_index].type !=
                                      AiLessonStepType.info &&
                                  _picked == null
                              ? null
                              : _advance,
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _Missing extends StatelessWidget {
  final String message;
  final VoidCallback onClose;

  const _Missing({required this.message, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: SiphoTypography.body.copyWith(
              color: SiphoPalette.textPrimary(context),
            ),
          ),
          const Spacer(),
          SiphoButton3D(
            label: AppLocalizations.of(context).continueBtn,
            variant: SiphoButtonVariant.dark,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _StepBody extends StatelessWidget {
  final AiLesson lesson;
  final AiLessonStep step;
  final int? picked;
  final bool checked;
  final String trueLabel;
  final String falseLabel;
  final ValueChanged<int> onPick;

  const _StepBody({
    required this.lesson,
    required this.step,
    required this.picked,
    required this.checked,
    required this.trueLabel,
    required this.falseLabel,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    if (step.type == AiLessonStepType.info) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SiphoPageHeader(
            title: step.title.isEmpty ? lesson.title : step.title,
            lead: lesson.objective.isEmpty ? null : lesson.objective,
          ),
          const SizedBox(height: 16),
          Text(
            step.body,
            style: SiphoTypography.body.copyWith(
              fontSize: 16,
              color: SiphoPalette.textPrimary(context),
              height: 1.4,
            ),
          ),
        ],
      );
    }

    if (step.type == AiLessonStepType.trueFalse) {
      final correct = checked &&
          picked != null &&
          ((picked == 1) == step.answer);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SiphoPageHeader(title: step.statement, lead: lesson.title),
          const SizedBox(height: 20),
          SiphoButton3D(
            label: trueLabel,
            variant: SiphoButtonVariant.dark,
            onPressed: checked ? null : () => onPick(1),
          ),
          const SizedBox(height: 12),
          SiphoButton3D(
            label: falseLabel,
            variant: SiphoButtonVariant.outline,
            onPressed: checked ? null : () => onPick(0),
          ),
          if (checked && step.explanation.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              step.explanation,
              style: SiphoTypography.bodyBold.copyWith(
                color: correct ? SiphoColors.primary : SiphoColors.accentTerra,
              ),
            ),
          ],
        ],
      );
    }

    final correct = checked && picked == step.correctIndex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SiphoPageHeader(title: step.question, lead: lesson.title),
        const SizedBox(height: 20),
        for (var i = 0; i < step.choices.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SiphoButton3D(
              label: step.choices[i],
              textAlign: TextAlign.start,
              variant: picked == i
                  ? SiphoButtonVariant.dark
                  : SiphoButtonVariant.outline,
              onPressed: checked ? null : () => onPick(i),
            ),
          ),
        if (checked && step.explanation.isNotEmpty)
          Text(
            step.explanation,
            style: SiphoTypography.bodyBold.copyWith(
              color: correct ? SiphoColors.primary : SiphoColors.accentTerra,
            ),
          ),
      ],
    );
  }
}
