import 'package:flutter_test/flutter_test.dart';
import 'package:ehliyetsinav/core/exam_report.dart';
import 'package:ehliyetsinav/core/models/question.dart';

Question q(String id, Subject s) => Question(
      id: id,
      subject: s,
      topic: 't',
      text: 'x',
      options: const ['a', 'b', 'c', 'd'],
      answer: 0,
      explanation: 'explanation text',
      optionExplanations: const ['e1', 'e2', 'e3', 'e4'],
    );

void main() {
  // 50 questions: 23 trafik, 12 ilkyardim, 9 aracteknigi, 6 adap.
  final qs = [
    for (var i = 0; i < 23; i++) q('t$i', Subject.trafik),
    for (var i = 0; i < 12; i++) q('i$i', Subject.ilkyardim),
    for (var i = 0; i < 9; i++) q('a$i', Subject.aracteknigi),
    for (var i = 0; i < 6; i++) q('d$i', Subject.adap),
  ];

  test('35 correct passes, 34 does not and is 1 question (2 points) short', () {
    final pass = ExamReport.of(qs, {for (var i = 0; i < 35; i++) i: 0});
    expect(pass.passed, isTrue);
    expect(pass.score, 70);
    expect(pass.neededCorrect, 35);
    final fail = ExamReport.of(qs, {for (var i = 0; i < 34; i++) i: 0});
    expect(fail.passed, isFalse);
    expect(fail.missing, 1);
    expect(fail.neededCorrect, 35);
  });

  test('wrong and blank answers both cost points; weakest subject found', () {
    // Everything right except 8 of the 9 araç tekniği questions (wrong/blank).
    final chosen = <int, int>{};
    for (var i = 0; i < 50; i++) {
      final isArac = i >= 35 && i < 44;
      if (isArac && i < 43) {
        if (i.isEven) chosen[i] = 1; // wrong, odd ones stay blank
      } else {
        chosen[i] = 0;
      }
    }
    final r = ExamReport.of(qs, chosen);
    expect(r.weakest!.subject, Subject.aracteknigi);
    final arac = r.lines.firstWhere((l) => l.subject == Subject.aracteknigi);
    expect(arac.correct, 1);
    expect(arac.wrong + arac.blank, 8);
    expect(r.lost(arac), 16);
    expect(r.passed, isTrue); // 42 correct = 84
  });

  test('perfect exam has no weakest subject', () {
    final r = ExamReport.of(qs, {for (var i = 0; i < 50; i++) i: 0});
    expect(r.weakest, isNull);
    expect(r.score, 100);
  });
}
