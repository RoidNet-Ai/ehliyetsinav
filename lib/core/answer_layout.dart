/// Deterministic answer layout: evens out the correct-answer slot across
/// the bank. Option explanations are permuted together with their option;
/// "all of the above"-style options keep their authored slot.
library;

import 'models/question.dart';

/// True for choices that must keep their position, like
/// "All of the above" or "None of the above".
bool isLockedChoice(String text) {
  final s = text.trim().toLowerCase();
  const needles = [
    'all of the above',
    'none of the above',
    'both of the above',
    'todas las anteriores',
    'ninguna de las anteriores',
    'toutes les réponses',
    'aucune des réponses',
    'yukarıdakilerin hepsi',
    'hepsi doğrudur',
    'hiçbiri',
    'alle oben genannten',
    'keine der oben genannten',
    'كل ما سبق',
    'جميع ما سبق',
    'لا شيء مما سبق',
    'todas as anteriores',
    'nenhuma das anteriores',
  ];
  return needles.any(s.contains);
}

extension AnswerLayout on Question {
  /// Correct option moves to slot `position % options.length` (wrapping
  /// past locked slots); wrong options keep their authored order.
  /// Deterministic per [position]: even slot distribution by construction.
  Question laidOut(int position) {
    final n = options.length;
    if (n < 2 || isLockedChoice(options[answer])) return this;
    var target = position % n;
    var guard = 0;
    while (isLockedChoice(options[target]) && guard < n) {
      target = (target + 1) % n;
      guard++;
    }
    if (target == answer) return this;
    final o = List<String>.of(options);
    final e = List<String>.of(optionExplanations);
    final tmp = o[target];
    o[target] = o[answer];
    o[answer] = tmp;
    final te = e[target];
    e[target] = e[answer];
    e[answer] = te;
    return Question(
      id: id,
      subject: subject,
      topic: topic,
      text: text,
      options: o,
      answer: target,
      explanation: explanation,
      optionExplanations: e,
    );
  }
}
