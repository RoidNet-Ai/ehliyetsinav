import 'dart:convert';

import 'package:flutter/services.dart';

import '../answer_layout.dart';

enum Subject {
  trafik('trafik', 'Trafik ve Çevre'),
  ilkyardim('ilkyardim', 'İlk Yardım'),
  aracteknigi('aracteknigi', 'Araç Tekniği'),
  adap('adap', 'Trafik Adabı');

  const Subject(this.key, this.label);
  final String key;
  final String label;

  static Subject fromKey(String key) =>
      Subject.values.firstWhere((s) => s.key == key);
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
