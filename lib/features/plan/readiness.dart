import '../../core/models/question.dart';
import '../../core/store/progress_store.dart';

/// Study-progress estimate, 0..100: the share of each subject's questions
/// whose last answer was right, averaged over subjects. It is a study
/// estimate only and does not predict any real exam result.
class ReadinessEstimate {
  const ReadinessEstimate(this.percent, this.bySubject);
  final int percent;
  final Map<Subject, int> bySubject;

  Subject? get weakest {
    if (bySubject.isEmpty) return null;
    final l = bySubject.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return l.first.key;
  }
}

ReadinessEstimate readinessOf(ProgressStore store, QuestionBank bank) {
  final out = <Subject, int>{};
  for (final s in Subject.values) {
    final qs = bank.all.where((q) => q.subject == s).toList();
    if (qs.isEmpty) continue;
    final ok = qs.where((q) => store.lastResult(q.id) == true).length;
    out[s] = (100 * ok / qs.length).round();
  }
  if (out.isEmpty) return const ReadinessEstimate(0, {});
  final avg = out.values.reduce((a, b) => a + b) / out.length;
  return ReadinessEstimate(avg.round(), out);
}
