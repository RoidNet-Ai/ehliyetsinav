import 'dart:convert';

import 'package:flutter/services.dart';

import '../answer_layout.dart';
import '../l10n/strings.dart';

enum Subject {
  trafik('trafik'),
  ilkyardim('ilkyardim'),
  aracteknigi('aracteknigi'),
  adap('adap');

  const Subject(this.key);
  final String key;

  static Subject fromKey(String key) =>
      Subject.values.firstWhere((s) => s.key == key);

  /// The subject name as the student's language writes it, with the official
  /// Turkish term beside it on Arabic screens; the enum keeps only the key, so
  /// the label can never drift from the table.
  String label(S tx) => tx.tWithOfficialTerm('ders_$key');

  /// The same name without the Turkish term, for a sentence that already names
  /// the section ("all questions of X"), where the pair reads as two names.
  String shortLabel(S tx) => tx.t('ders_$key');

  /// The Turkish section name on its own, for a row that prints it under the
  /// Arabic one instead of beside it.
  String officialTerm(S tx) => tx.officialTerm('ders_$key');
}

class Question {
  const Question({
    required this.id,
    required this.subject,
    required this.topic,
    required this.text,
    required this.options,
    required this.answer,
    required this.explanation,
    required this.optionExplanations,
    this.scene,
    this.i18n,
  });

  factory Question.fromJson(Map<String, dynamic> j) => Question(
    id: j['id'] as String,
    subject: Subject.fromKey(j['subject'] as String),
    topic: j['topic'] as String,
    text: j['q'] as String,
    options: List<String>.from(j['options'] as List),
    answer: j['answer'] as int,
    explanation: j['explanation'] as String,
    optionExplanations: List<String>.from(j['optionExplanations'] as List),
    scene: j['scene'] as Map<String, dynamic>?,
    i18n: j['i18n'] as Map<String, dynamic>?,
  );

  final String id;
  final Subject subject;
  final String topic;
  final String text;
  final List<String> options;
  final int answer;
  final String explanation;

  /// Why each option (A-D) is right or wrong; same order as [options].
  final List<String> optionExplanations;

  /// Animated scenario (road, actors, signs) drawn by the scenario view.
  final Map<String, dynamic>? scene;

  /// Optional en/ar text: {lang: {q, options, explanation}}, same option
  /// order as [options] before layout.
  final Map<String, dynamic>? i18n;

  bool get isScenario => scene != null;

  /// Text for [lang] ('tr' falls back to the authored Turkish).
  String textFor(String lang) =>
      lang == 'tr' ? text : ((i18n?[lang] as Map?)?['q'] as String? ?? text);

  List<String> optionsFor(String lang) => lang == 'tr'
      ? options
      : List<String>.from(
          ((i18n?[lang] as Map?)?['options'] as List?) ?? options,
        );

  String explanationFor(String lang) => lang == 'tr'
      ? explanation
      : ((i18n?[lang] as Map?)?['explanation'] as String? ?? explanation);

  static const letters = ['A', 'B', 'C', 'D'];
}

/// The bundled question bank.
class QuestionBank {
  QuestionBank(this.all) : _byId = {for (final q in all) q.id: q};

  final List<Question> all;
  final Map<String, Question> _byId;

  static Future<QuestionBank> load([AssetBundle? bundle]) async {
    final raw = await (bundle ?? rootBundle).loadString(
      'assets/data/questions.json',
    );
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return QuestionBank([
      for (var i = 0; i < list.length; i++)
        Question.fromJson(list[i]).laidOut(i),
    ]);
  }

  Question? byId(String id) => _byId[id];

  List<Question> ofSubject(Subject s) =>
      all.where((q) => q.subject == s).toList();

  /// Topic names of a subject in first-appearance order.
  List<String> topics(Subject s) {
    final seen = <String>{};
    return [
      for (final q in ofSubject(s))
        if (seen.add(q.topic)) q.topic,
    ];
  }

  List<Question> ofTopic(Subject s, String topic) =>
      ofSubject(s).where((q) => q.topic == topic).toList();
}
