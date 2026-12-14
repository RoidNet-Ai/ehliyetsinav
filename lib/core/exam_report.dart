import 'models/question.dart';

/// Score breakdown for a 50-question e-sinav style mock: each question is
/// worth 100 / total points, pass mark 70, wrong answers do not subtract.
class SubjectLine {
  const SubjectLine(this.subject, this.total, this.correct, this.wrong);
  final Subject subject;
  final int total;
  final int correct;
  final int wrong;
  int get blank => total - correct - wrong;
}

class ExamReport {
  ExamReport(this.lines, this.total, this.correct);

  factory ExamReport.of(List<Question> qs, Map<int, int> chosen) {
    final tot = <Subject, int>{}, ok = <Subject, int>{}, bad = <Subject, int>{};
    var correct = 0;
    for (var i = 0; i < qs.length; i++) {
      final s = qs[i].subject;
      tot[s] = (tot[s] ?? 0) + 1;
      final c = chosen[i];
      if (c == null) continue;
      if (c == qs[i].answer) {
        ok[s] = (ok[s] ?? 0) + 1;
        correct++;
      } else {
        bad[s] = (bad[s] ?? 0) + 1;
      }
    }
    return ExamReport(
      [
        for (final s in Subject.values)
          if (tot.containsKey(s))
            SubjectLine(s, tot[s]!, ok[s] ?? 0, bad[s] ?? 0),
      ],
      qs.length,
      correct,
    );
  }

  static const passMark = 70;
  final List<SubjectLine> lines;
  final int total;
  final int correct;

  double get score => total == 0 ? 0 : correct * 100 / total;
  bool get passed => score >= passMark;

  /// Correct answers needed to reach the pass mark.
  int get neededCorrect => (passMark * total / 100).ceil();

  /// Extra correct answers still missing (0 when passed).
  int get missing => passed ? 0 : neededCorrect - correct;

  /// Points (out of 100) lost in a subject.
  double lost(SubjectLine l) => (l.total - l.correct) * 100 / total;

  /// Subject where the most points were lost, or null when nothing was lost.
  SubjectLine? get weakest {
    SubjectLine? w;
    for (final l in lines) {
      if (l.total - l.correct == 0) continue;
      if (w == null || lost(l) > lost(w)) w = l;
    }
    return w;
  }
}
