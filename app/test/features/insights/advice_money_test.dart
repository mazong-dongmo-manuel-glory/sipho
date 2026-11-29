import 'package:flutter_test/flutter_test.dart';
import 'package:sipho/features/insights/domain/advice_money.dart';
import 'package:sipho/features/lessons/domain/lesson_catalog.dart';

void main() {
  test('centime phrases become FCFA', () {
    final text = rewriteAdviceMoney(
      'Garde 999 000 centimes, soit un million de centimes.',
      'XAF',
      'fr_FR',
    );
    expect(text.toLowerCase(), isNot(contains('centime')));
    expect(text, contains('FCFA'));
  });

  test('saving goal maps to the real savings lesson', () {
    final lesson = lessonDefById('saving goal');
    expect(lesson?.id, 'savings_goal');
    expect(lesson?.titleFr, 'Donner un nom à ton épargne');
  });
}
