import 'config/app_config.dart';
import 'models/question.dart';

/// Which questions are open without Pro.
///
/// The rule is per SECTION (subject): a true 60% of the section with
/// no cap (Muhammad's exception for this app; see AppConfig) —
/// trafik 404 -> 242, ilkyardim 195 -> 117, aracteknigi 140 -> 84,
/// adap 100 -> 60; 503 of 839 free in total, 336 paid.
///
/// The section's free count is spread over its topics in proportion to
/// topic size (every topic keeps at least one open question), and inside a
/// topic the first questions are the open ones. Spreading matters: taking
/// the first N of the section in bank order would leave whole topics with
/// nothing open, which reads as "everything is locked".
///
/// This never depends on RevenueCat or any store state: the free tier
/// fails OPEN even when purchases cannot load. Only the paid remainder is
/// gated, by [isPro] at the call site.
class FreeTier {
  FreeTier._();

  /// Ids of every question open without Pro, across all sections.
  static Set<String> freeIds(QuestionBank bank) {
    final ids = <String>{};
    for (final subject in Subject.values) {
      ids.addAll(freeQuestions(bank, subject).map((q) => q.id));
    }
    return ids;
  }

  /// The open questions of one [subject], in bank order. Exactly
  /// [AppConfig.freeCountForSection] of them (or the whole section when it
  /// is smaller than that).
  static List<Question> freeQuestions(QuestionBank bank, Subject subject) {
    final section = bank.ofSubject(subject);
    final totalFree = AppConfig.freeCountForSection(section.length);
    if (totalFree >= section.length) return section;
    final topics = bank.topics(subject);
    final byTopic = {for (final t in topics) t: bank.ofTopic(subject, t)};
    final quota = _quotas({
      for (final t in topics) t: byTopic[t]!.length,
    }, totalFree);
    final open = <String>{
      for (final t in topics)
        ...byTopic[t]!.take(quota[t] ?? 0).map((q) => q.id),
    };
    return section.where((q) => open.contains(q.id)).toList();
  }

  static bool isFree(QuestionBank bank, Question q) =>
      freeQuestions(bank, q.subject).any((f) => f.id == q.id);

  /// [questions] narrowed to what may be opened: everything for Pro, only
  /// the free set otherwise. Entry points that shuffle or pick questions
  /// (mixed practice, plan, weak topic) go through here so they can
  /// neither bypass the gate nor lock the free set.
  static List<Question> openOnly(
    QuestionBank bank,
    List<Question> questions, {
    required bool isPro,
  }) {
    if (isPro) return questions;
    final ids = freeIds(bank);
    return questions.where((q) => ids.contains(q.id)).toList();
  }

  /// Splits [total] over topics sized [sizes] in proportion to size
  /// (largest remainder), keeping at least one per topic when [total]
  /// allows it and never more than the topic holds.
  static Map<String, int> _quotas(Map<String, int> sizes, int total) {
    final sectionSize = sizes.values.fold<int>(0, (a, b) => a + b);
    if (sectionSize == 0 || total <= 0) {
      return {for (final t in sizes.keys) t: 0};
    }
    final exact = {
      for (final e in sizes.entries) e.key: total * e.value / sectionSize,
    };
    final quota = {
      for (final e in exact.entries)
        e.key: e.value.floor().clamp(0, sizes[e.key]!),
    };
    var left = total - quota.values.fold<int>(0, (a, b) => a + b);
    final byRemainder = sizes.keys.toList()
      ..sort(
        (a, b) => (exact[b]! - exact[b]!.floor()).compareTo(
          exact[a]! - exact[a]!.floor(),
        ),
      );
    for (final t in byRemainder) {
      if (left <= 0) break;
      if (quota[t]! < sizes[t]!) {
        quota[t] = quota[t]! + 1;
        left--;
      }
    }
    // No topic with nothing open while another topic holds several.
    if (total >= sizes.length) {
      for (final t in sizes.keys) {
        if (quota[t] == 0 && sizes[t]! > 0) {
          final donor = sizes.keys
              .where((d) => quota[d]! > 1)
              .fold<String?>(
                null,
                (best, d) =>
                    best == null || quota[d]! > quota[best]! ? d : best,
              );
          if (donor == null) break;
          quota[donor] = quota[donor]! - 1;
          quota[t] = 1;
        }
      }
    }
    return quota;
  }
}
