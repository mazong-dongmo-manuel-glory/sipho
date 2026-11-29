import 'package:flutter_test/flutter_test.dart';
import 'package:sipho/features/lessons/data/lesson_ai_tutor_service.dart';

void main() {
  test('builds tutor prompt with real cents, guardrails, and lesson context',
      () {
    final prompt = buildLessonTutorPrompt(
      lessonTitle: "Le fonds d'urgence",
      question: 'Où placer un coussin ?',
      explanation: 'Sur un compte liquide accessible.',
      selectedAnswer: 'Sous le matelas',
      answeredCorrectly: false,
      snapshot: const TutorSpendSnapshot(
        locale: 'fr',
        currency: 'CAD',
        countryCode: 'CA',
        incomeCents: 250000,
        fixedCents: 95000,
        totalCents: 15000,
        categoryCents: {'groceries': 15000},
      ),
    );

    expect(prompt, contains("Le fonds d'urgence"));
    expect(prompt, contains('Sous le matelas (incorrect)'));
    expect(prompt, contains('2'));
    expect(prompt, isNot(contains('250000 cents')));
    expect(prompt, isNot(contains('95000 cents')));
    expect(prompt, contains('NEVER invent interest rates'));
  });

  test('CFA prompts speak in FCFA, never in cents', () {
    final prompt = buildLessonTutorPrompt(
      lessonTitle: 'Le coussin',
      question: 'Où le placer ?',
      explanation: 'Sur un compte liquide.',
      selectedAnswer: 'Compte accessible',
      answeredCorrectly: true,
      snapshot: const TutorSpendSnapshot(
        locale: 'fr',
        currency: 'XAF',
        countryCode: 'CM',
        incomeCents: 25000000,
        fixedCents: 8000000,
        totalCents: 1500000,
      ),
    );
    expect(prompt, contains('FCFA'));
    expect(prompt, contains('250'));
    expect(prompt, isNot(contains('25000000')));
    expect(prompt, isNot(contains(' cents')));
  });

  test('parses valid tutor JSON and rejects empty example', () {
    final ok = parseLessonTutorReply(
      '{"example":"Avec 950 CAD de charges fixes, vise un premier coussin.","tip":"Mets de côté dès le jour de paie."}',
    );
    expect(ok?.example, contains('950 CAD'));
    expect(ok?.tip, contains('jour de paie'));
    expect(parseLessonTutorReply('{"example":"   ","tip":"x"}'), isNull);
  });
}
