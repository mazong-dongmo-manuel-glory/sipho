/// Leçon générée côté serveur (`users/{uid}/aiLessons/{id}`).
class AiLesson {
  const AiLesson({
    required this.id,
    required this.title,
    required this.objective,
    required this.steps,
  });

  final String id;
  final String title;
  final String objective;
  final List<AiLessonStep> steps;

  static AiLesson? tryParse(String id, Map<String, dynamic>? data) {
    if (data == null) return null;
    final title = data['title'];
    final rawSteps = data['steps'];
    if (title is! String || title.trim().isEmpty) return null;
    if (rawSteps is! List) return null;
    final steps = <AiLessonStep>[];
    for (final raw in rawSteps) {
      if (raw is! Map) continue;
      final step = AiLessonStep.tryParse(Map<String, dynamic>.from(raw));
      if (step != null) steps.add(step);
    }
    if (steps.isEmpty) return null;
    final objective = data['objective'];
    return AiLesson(
      id: (data['lessonId'] as String?) ?? (data['slotId'] as String?) ?? id,
      title: title.trim(),
      objective: objective is String ? objective.trim() : '',
      steps: steps,
    );
  }
}

class AiLessonStep {
  const AiLessonStep.info({
    required this.title,
    required this.body,
  })  : type = AiLessonStepType.info,
        question = '',
        choices = const [],
        correctIndex = 0,
        statement = '',
        answer = true,
        explanation = '';

  const AiLessonStep.quiz({
    required this.question,
    required this.choices,
    required this.correctIndex,
    required this.explanation,
  })  : type = AiLessonStepType.quiz,
        title = '',
        body = '',
        statement = '',
        answer = true;

  const AiLessonStep.trueFalse({
    required this.statement,
    required this.answer,
    required this.explanation,
  })  : type = AiLessonStepType.trueFalse,
        title = '',
        body = '',
        question = '',
        choices = const [],
        correctIndex = 0;

  final AiLessonStepType type;
  final String title;
  final String body;
  final String question;
  final List<String> choices;
  final int correctIndex;
  final String statement;
  final bool answer;
  final String explanation;

  static AiLessonStep? tryParse(Map<String, dynamic> raw) {
    final type = raw['type'];
    if (type == 'info') {
      final body = raw['body'];
      if (body is! String || body.trim().isEmpty) return null;
      final title = raw['title'];
      return AiLessonStep.info(
        title: title is String ? title.trim() : '',
        body: body.trim(),
      );
    }
    if (type == 'quiz') {
      final question = raw['question'];
      final choicesRaw = raw['choices'];
      if (question is! String || choicesRaw is! List) return null;
      final choices = <String>[];
      var correct = -1;
      for (final choice in choicesRaw) {
        if (choice is! Map) continue;
        final text = choice['text'];
        if (text is! String || text.trim().isEmpty) continue;
        if (choice['correct'] == true && correct < 0) correct = choices.length;
        choices.add(text.trim());
      }
      if (choices.length < 2 || correct < 0) return null;
      final explanation = raw['explanation'];
      return AiLessonStep.quiz(
        question: question.trim(),
        choices: choices,
        correctIndex: correct,
        explanation: explanation is String ? explanation.trim() : '',
      );
    }
    if (type == 'trueFalse') {
      final statement = raw['statement'];
      if (statement is! String || statement.trim().isEmpty) return null;
      final explanation = raw['explanation'];
      return AiLessonStep.trueFalse(
        statement: statement.trim(),
        answer: raw['answer'] == true,
        explanation: explanation is String ? explanation.trim() : '',
      );
    }
    return null;
  }
}

enum AiLessonStepType { info, quiz, trueFalse }
