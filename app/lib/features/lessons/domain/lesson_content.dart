/// Contenu pédagogique embarqué (miroirs des leçons du catalogue).
class LessonQuizContent {
  final String questionFr;
  final String questionEn;
  final List<String> optionsFr;
  final List<String> optionsEn;
  final int correctIndex;
  final String explainFr;
  final String explainEn;
  final String cardBodyFr;
  final String cardBodyEn;
  final String statementFr;
  final String statementEn;
  final bool statementIsTrue;
  final String statementOkFr;
  final String statementOkEn;
  final String statementNoFr;
  final String statementNoEn;

  const LessonQuizContent({
    required this.questionFr,
    required this.questionEn,
    required this.optionsFr,
    required this.optionsEn,
    required this.correctIndex,
    required this.explainFr,
    required this.explainEn,
    required this.cardBodyFr,
    required this.cardBodyEn,
    required this.statementFr,
    required this.statementEn,
    required this.statementIsTrue,
    required this.statementOkFr,
    required this.statementOkEn,
    required this.statementNoFr,
    required this.statementNoEn,
  });

  String question(bool fr) => fr ? questionFr : questionEn;
  List<String> options(bool fr) => fr ? optionsFr : optionsEn;
  String explain(bool fr) => fr ? explainFr : explainEn;
  String cardBody(bool fr) => fr ? cardBodyFr : cardBodyEn;
  String statement(bool fr) => fr ? statementFr : statementEn;

  String statementFeedback(bool fr, bool pickedTrue) {
    final ok = pickedTrue == statementIsTrue;
    if (ok) return fr ? statementOkFr : statementOkEn;
    return fr ? statementNoFr : statementNoEn;
  }
}

const kLessonContent = <String, LessonQuizContent>{
  'emergency_fund': LessonQuizContent(
    questionFr: 'Où placer un coussin d’urgence ?',
    questionEn: 'Where should your emergency fund live?',
    optionsFr: [
      'Sous le matelas',
      'Compte chèques courant',
      'Compte liquide / épargne accessible',
      'Actions individuelles',
    ],
    optionsEn: [
      'Under the mattress',
      'Everyday checking account',
      'Liquid / accessible savings account',
      'Individual stocks',
    ],
    correctIndex: 2,
    explainFr:
        'Un coussin doit être accessible rapidement, sans risque de marché.',
    explainEn:
        'An emergency cushion should be quickly accessible, without market risk.',
    cardBodyFr:
        'Vise 1 à 3 mois de dépenses essentielles sur un compte séparé et liquide.',
    cardBodyEn:
        'Aim for 1–3 months of essential expenses in a separate liquid account.',
    statementFr: 'Un coussin d’urgence doit rester disponible rapidement.',
    statementEn: 'An emergency cushion should stay quickly available.',
    statementIsTrue: true,
    statementOkFr: 'Exact. Accessible, ce n’est pas placé en bourse.',
    statementOkEn: 'Right. Available does not mean invested in the market.',
    statementNoFr: 'Pas tout à fait — il doit rester liquide.',
    statementNoEn: 'Not quite — it should stay liquid.',
  ),
  'needs_wants': LessonQuizContent(
    questionFr: 'Quelle dépense est plutôt un besoin ?',
    questionEn: 'Which expense is more of a need?',
    optionsFr: [
      'Loyer ou logement',
      'Nouvel abonnement streaming',
      'Sneakers édition limitée',
      'Restaurant gastronomique',
    ],
    optionsEn: [
      'Rent or housing',
      'New streaming subscription',
      'Limited-edition sneakers',
      'Fine dining',
    ],
    correctIndex: 0,
    explainFr: 'Le logement fait partie du socle indispensable.',
    explainEn: 'Housing is part of your essential base.',
    cardBodyFr:
        'Sépare besoins (socle) et envies (flexibles) pour décider sans culpabilité.',
    cardBodyEn:
        'Separate needs (base) from wants (flexible) to decide without guilt.',
    statementFr: 'Un abonnement streaming est un besoin, au même titre que le loyer.',
    statementEn: 'A streaming subscription is a need, just like rent.',
    statementIsTrue: false,
    statementOkFr: 'Oui. Le logement est un besoin, le streaming une envie.',
    statementOkEn: 'Yes. Housing is a need, streaming is a want.',
    statementNoFr: 'Le streaming peut attendre. Le loyer, non.',
    statementNoEn: 'Streaming can wait. Rent cannot.',
  ),
  'track_spending': LessonQuizContent(
    questionFr: 'Pourquoi noter ses dépenses ?',
    questionEn: 'Why track spending?',
    optionsFr: [
      'Pour se punir',
      'Pour voir où part l’argent',
      'Pour impressionner ses amis',
      'Pour éviter toute dépense plaisir',
    ],
    optionsEn: [
      'To punish yourself',
      'To see where money goes',
      'To impress friends',
      'To ban all fun spending',
    ],
    correctIndex: 1,
    explainFr: 'La trace révèle les fuites et les choix possibles.',
    explainEn: 'Tracking reveals leaks and possible choices.',
    cardBodyFr: 'Trois notes par jour suffisent pour démarrer une habitude solide.',
    cardBodyEn: 'Three logs a day are enough to start a solid habit.',
    statementFr: 'Noter ses dépenses sert à voir où part l’argent.',
    statementEn: 'Tracking spending shows where the money goes.',
    statementIsTrue: true,
    statementOkFr: 'Exact. La trace révèle les choix possibles.',
    statementOkEn: 'Right. The record shows the choices you can make.',
    statementNoFr: 'Ce n’est pas pour se punir. C’est pour voir clair.',
    statementNoEn: 'It is not about punishment. It is about seeing clearly.',
  ),
  'savings_goal': LessonQuizContent(
    questionFr: 'À quoi sert de nommer un objectif d’épargne ?',
    questionEn: 'Why name a savings goal?',
    optionsFr: [
      'Pour le rendre concret',
      'Pour le cacher',
      'Pour le comparer aux autres',
      'Pour l’oublier plus vite',
    ],
    optionsEn: [
      'To make it concrete',
      'To hide it',
      'To compare it with others',
      'To forget it faster',
    ],
    correctIndex: 0,
    explainFr: 'Un nom et un montant donnent une cible à tenir.',
    explainEn: 'A name and an amount give you a target to keep.',
    cardBodyFr: 'Choisis un nom, un montant et une date. Le flou se dissipe.',
    cardBodyEn: 'Pick a name, an amount, and a date. The fog lifts.',
    statementFr: 'Un objectif sans nom est aussi facile à tenir.',
    statementEn: 'A goal with no name is just as easy to keep.',
    statementIsTrue: false,
    statementOkFr: 'Oui. Sans nom, l’épargne se mélange au reste.',
    statementOkEn: 'Yes. Without a name, savings blend into everything else.',
    statementNoFr: 'Un nom rappelle pourquoi tu mets de côté.',
    statementNoEn: 'A name reminds you why you are setting money aside.',
  ),
  'pay_yourself_first': LessonQuizContent(
    questionFr: '« Se payer en premier », ça veut dire quoi ?',
    questionEn: 'What does “pay yourself first” mean?',
    optionsFr: [
      'Mettre de côté dès que l’argent arrive',
      'Attendre la fin du mois',
      'Dépenser le plaisir d’abord',
      'Emprunter pour épargner',
    ],
    optionsEn: [
      'Set money aside as soon as it arrives',
      'Wait until the end of the month',
      'Spend on fun first',
      'Borrow in order to save',
    ],
    correctIndex: 0,
    explainFr: 'Ce qui part en premier a plus de chances d’exister encore.',
    explainEn: 'What leaves first is more likely to still be there.',
    cardBodyFr: 'Décide un petit montant à mettre de côté avant les envies.',
    cardBodyEn: 'Decide a small amount to set aside before wants.',
    statementFr: 'Épargner après toutes les envies est la méthode la plus fiable.',
    statementEn: 'Saving after every want is the most reliable method.',
    statementIsTrue: false,
    statementOkFr: 'Oui. Après les envies, il ne reste souvent rien.',
    statementOkEn: 'Yes. After wants, there is often nothing left.',
    statementNoFr: 'Ce qui n’est pas mis de côté tôt disparaît.',
    statementNoEn: 'What is not set aside early tends to disappear.',
  ),
  'small_amounts': LessonQuizContent(
    questionFr: 'Pourquoi les petits montants comptent ?',
    questionEn: 'Why do small amounts count?',
    optionsFr: [
      'Ils créent une habitude régulière',
      'Ils remplacent un salaire',
      'Ils annulent les dettes seuls',
      'Ils n’ont aucun effet',
    ],
    optionsEn: [
      'They build a regular habit',
      'They replace a salary',
      'They clear debt by themselves',
      'They have no effect',
    ],
    correctIndex: 0,
    explainFr: 'La régularité pèse plus que le montant spectaculaire.',
    explainEn: 'Regularity matters more than a spectacular amount.',
    cardBodyFr: 'Un petit virement répété vaut mieux qu’un grand geste rare.',
    cardBodyEn: 'A small repeated transfer beats a rare grand gesture.',
    statementFr: 'De petits montants réguliers ne comptent pas.',
    statementEn: 'Small regular amounts do not count.',
    statementIsTrue: false,
    statementOkFr: 'Ils comptent. C’est la répétition qui construit.',
    statementOkEn: 'They count. Repetition is what builds.',
    statementNoFr: 'Même petit, un montant répété avance.',
    statementNoEn: 'Even a small amount moves you forward when repeated.',
  ),
  'debt_basics': LessonQuizContent(
    questionFr: 'Quand un crédit est-il le plus risqué ?',
    questionEn: 'When is credit the riskiest?',
    optionsFr: [
      'Pour une envie qu’on peut attendre',
      'Pour une facture déjà prévue',
      'Pour comparer deux prix',
      'Pour noter une dépense',
    ],
    optionsEn: [
      'For a want you can postpone',
      'For a bill you already planned',
      'For comparing two prices',
      'For logging an expense',
    ],
    correctIndex: 0,
    explainFr: 'Emprunter pour une envie reporte le coût et l’augmente.',
    explainEn: 'Borrowing for a want delays the cost and raises it.',
    cardBodyFr: 'Un crédit est un outil. Demande-toi si le besoin peut attendre.',
    cardBodyEn: 'Credit is a tool. Ask whether the need can wait.',
    statementFr: 'Un crédit est toujours la meilleure façon de payer un besoin.',
    statementEn: 'Credit is always the best way to pay for a need.',
    statementIsTrue: false,
    statementOkFr: 'Non. Parfois attendre ou étaler sans emprunter suffit.',
    statementOkEn: 'No. Sometimes waiting, or paying without borrowing, is enough.',
    statementNoFr: 'Le crédit a un coût. Il ne convient pas à tout.',
    statementNoEn: 'Credit has a cost. It does not fit every purchase.',
  ),
  'inflation_101': LessonQuizContent(
    questionFr: 'L’inflation, en une phrase ?',
    questionEn: 'Inflation, in one sentence?',
    optionsFr: [
      'Le même montant achète souvent moins avec le temps',
      'Les prix baissent toujours',
      'L’épargne disparaît du jour au lendemain',
      'Seul le loyer est concerné',
    ],
    optionsEn: [
      'The same amount often buys less over time',
      'Prices always fall',
      'Savings vanish overnight',
      'Only rent is affected',
    ],
    correctIndex: 0,
    explainFr: 'L’inflation décrit le pouvoir d’achat, pas une punition.',
    explainEn: 'Inflation describes purchasing power, not a punishment.',
    cardBodyFr: 'Garde l’œil sur ce que ton argent achète, pas seulement sur le chiffre.',
    cardBodyEn: 'Watch what your money buys, not only the number.',
    statementFr: 'Avec le temps, le même montant achète souvent moins.',
    statementEn: 'Over time, the same amount often buys less.',
    statementIsTrue: true,
    statementOkFr: 'Exact. C’est l’idée simple de l’inflation.',
    statementOkEn: 'Right. That is the simple idea of inflation.',
    statementNoFr: 'Si les prix montent, le même montant couvre moins.',
    statementNoEn: 'If prices rise, the same amount covers less.',
  ),
  'spotting_scams': LessonQuizContent(
    questionFr: 'Quel signal doit t’arrêter ?',
    questionEn: 'Which signal should stop you?',
    optionsFr: [
      'Un gain garanti et une urgence à payer',
      'Une question sur ton budget',
      'Un reçu que tu peux relire',
      'Un délai pour réfléchir',
    ],
    optionsEn: [
      'A guaranteed gain and pressure to pay now',
      'A question about your budget',
      'A receipt you can reread',
      'Time to think',
    ],
    correctIndex: 0,
    explainFr: 'Garantie + urgence, c’est le duo classique des arnaques.',
    explainEn: 'A guarantee plus urgency is the classic scam pair.',
    cardBodyFr: 'Personne de sérieux n’exige un paiement immédiat pour un gain sûr.',
    cardBodyEn: 'No serious offer demands instant payment for a sure gain.',
    statementFr: 'Une promesse de gain garanti et urgent est un signal d’arnaque.',
    statementEn: 'A promise of a guaranteed, urgent gain is a scam signal.',
    statementIsTrue: true,
    statementOkFr: 'Exact. Tu peux toujours prendre le temps de vérifier.',
    statementOkEn: 'Right. You can always take time to check.',
    statementNoFr: 'L’urgence est souvent le piège, pas l’opportunité.',
    statementNoEn: 'The urgency is often the trap, not the opportunity.',
  ),
  'investing_basics': LessonQuizContent(
    questionFr: 'Quel argent peut-on envisager d’investir ?',
    questionEn: 'Which money can you consider investing?',
    optionsFr: [
      'Celui qui n’est pas prévu pour les factures du mois',
      'Le loyer de la semaine',
      'Le coussin d’urgence entier',
      'Une dette à taux élevé',
    ],
    optionsEn: [
      'Money not needed for this month’s bills',
      'This week’s rent',
      'The entire emergency cushion',
      'A high-cost debt',
    ],
    correctIndex: 0,
    explainFr: 'On n’investit pas l’argent des factures ni le coussin.',
    explainEn: 'You do not invest bill money or the emergency cushion.',
    cardBodyFr: 'D’abord le socle et le coussin. L’investissement vient après.',
    cardBodyEn: 'Base and cushion first. Investing comes after.',
    statementFr: 'Investir, c’est placer l’argent déjà prévu pour les factures du mois.',
    statementEn: 'Investing means placing money already set aside for this month’s bills.',
    statementIsTrue: false,
    statementOkFr: 'Non. Cet argent doit rester disponible pour les factures.',
    statementOkEn: 'No. That money should stay available for bills.',
    statementNoFr: 'Les factures et le coussin passent avant.',
    statementNoEn: 'Bills and the cushion come first.',
  ),
  'compound_interest': LessonQuizContent(
    questionFr: 'Les intérêts composés, c’est quoi ?',
    questionEn: 'What is compound interest?',
    optionsFr: [
      'Des intérêts qui s’ajoutent au capital',
      'Un frais caché obligatoire',
      'Un taux inventé chaque jour',
      'Un cadeau de la banque',
    ],
    optionsEn: [
      'Interest that gets added to the principal',
      'A mandatory hidden fee',
      'A rate invented each day',
      'A gift from the bank',
    ],
    correctIndex: 0,
    explainFr: 'Le capital grossit, et la suite se calcule sur ce nouveau montant.',
    explainEn: 'The principal grows, and the next round uses that new amount.',
    cardBodyFr: 'Le temps compte autant que le montant. Commencer tôt change la suite.',
    cardBodyEn: 'Time matters as much as the amount. Starting early changes what follows.',
    statementFr: 'Les intérêts composés, ce sont des intérêts qui s’ajoutent au capital.',
    statementEn: 'Compound interest is interest added to the principal.',
    statementIsTrue: true,
    statementOkFr: 'Exact. La suite se calcule sur un montant plus grand.',
    statementOkEn: 'Right. The next round is calculated on a larger amount.',
    statementNoFr: 'Ce n’est pas un frais. C’est le capital qui grossit.',
    statementNoEn: 'It is not a fee. It is the principal growing.',
  ),
  'smart_budget_503020': LessonQuizContent(
    questionFr: 'La règle 50 / 30 / 20 sépare quoi ?',
    questionEn: 'What does the 50 / 30 / 20 rule split?',
    optionsFr: [
      'Besoins, envies et épargne',
      'Trois comptes bancaires obligatoires',
      'Impôts, amendes et cadeaux',
      'Uniquement les loisirs',
    ],
    optionsEn: [
      'Needs, wants, and savings',
      'Three mandatory bank accounts',
      'Taxes, fines, and gifts',
      'Only leisure',
    ],
    correctIndex: 0,
    explainFr: 'C’est un repère, pas une loi. Adapte-le à ton socle réel.',
    explainEn: 'It is a guide, not a law. Adapt it to your real base.',
    cardBodyFr: '50 besoins, 30 envies, 20 épargne : un cadre pour voir les écarts.',
    cardBodyEn: '50 needs, 30 wants, 20 savings: a frame to see the gaps.',
    statementFr: 'La règle 50 / 30 / 20 sépare besoins, envies et épargne.',
    statementEn: 'The 50 / 30 / 20 rule splits needs, wants, and savings.',
    statementIsTrue: true,
    statementOkFr: 'Exact. Ensuite tu compares avec tes vrais chiffres.',
    statementOkEn: 'Right. Then you compare it with your real numbers.',
    statementNoFr: 'Ce n’est pas trois comptes obligatoires. C’est un repère.',
    statementNoEn: 'It is not three mandatory accounts. It is a guide.',
  ),
};

LessonQuizContent lessonContentFor(String lessonId) {
  return kLessonContent[lessonId] ?? kLessonContent['emergency_fund']!;
}
