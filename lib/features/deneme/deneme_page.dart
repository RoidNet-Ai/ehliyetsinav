import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/models/question.dart';
import '../../core/store/progress_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/services/pro_service.dart';
import '../paywall/paywall_page.dart';
import '../quiz/quiz_page.dart';

/// Questions per subject, matching the real MEB e-sinav distribution for
/// class B (50 questions, 45 minutes): 23 Trafik ve Cevre, 12 Ilk Yardim,
/// 9 Arac Teknigi, 6 Trafik Adabi. Passing score is 70/100.
const Map<Subject, int> kDenemeCounts = {
  Subject.trafik: 23,
  Subject.ilkyardim: 12,
  Subject.aracteknigi: 9,
  Subject.adap: 6,
};
final int kDenemeTotal = kDenemeCounts.values.fold(0, (a, b) => a + b);
const int kDenemeMinutes = 45;

/// Animated scenario questions mixed into every mock (counted in Trafik).
const int kDenemeScenarios = 3;

/// Number of fixed, repeatable numbered mocks (Deneme 1..N).
const int kNumberedMocks = 20;

class DenemePage extends StatelessWidget {
  const DenemePage({super.key});

  static List<Question> buildExam(QuestionBank bank, {int? seed}) {
    final rng = seed == null ? math.Random() : math.Random(seed * 7919 + 13);
    // Prefer questions not yet answered correctly, fill with the rest.
    final out = <Question>[];
    for (final s in Subject.values) {
      final pool = List<Question>.of(bank.ofSubject(s));
      if (s == Subject.trafik) {
        // The real e-sinav mixes in a few animated scenario questions.
        final sc = pool.where((q) => q.isScenario).toList()..shuffle(rng);
        final plain = pool.where((q) => !q.isScenario).toList()..shuffle(rng);
        final k = sc.length < kDenemeScenarios ? sc.length : kDenemeScenarios;
        out.addAll([...sc.take(k), ...plain.take(kDenemeCounts[s]! - k)]..shuffle(rng));
      } else {
        pool.shuffle(rng);
        out.addAll(pool.take(kDenemeCounts[s]!));
      }
    }
    return out;
  }

  /// Best score for numbered mock [m], or null when not taken yet.
  static double? bestOf(List<DenemeResult> all, int m) {
    double? best;
    for (final r in all) {
      if (r.mock != m) continue;
      if (best == null || r.net > best) best = r.net;
    }
    return best;
  }

  /// Starts a random mock, or numbered mock [mock]. Free users get one mock
  /// per day, Pro is unlimited.
  static Future<void> _start(
      BuildContext context, ProgressStore store, QuestionBank bank,
      {int? mock}) async {
    final n = DateTime.now();
    final today = store.denemeler
        .where((r) =>
            r.date.year == n.year &&
            r.date.month == n.month &&
            r.date.day == n.day)
        .length;
    if (today >= 1 && !ProService.isPro) {
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Günlük ücretsiz deneme doldu'),
          content: const Text(
              'Ücretsiz sürümde günde 1 deneme sınavı çözebilirsin. Yarın yeniden çözebilir ya da Pro ile sınırsız deneme yapabilirsin.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Yarın devam ederim'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Planları gör'),
            ),
          ],
        ),
      );
      if (go != true || !context.mounted) return;
      if (!await PaywallPage.show(context)) return;
    }
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizPage(
          title: mock == null ? 'Deneme sınavı' : 'Deneme $mock',
          questions: buildExam(bank, seed: mock),
          examMinutes: kDenemeMinutes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final bank = AppScope.bankOf(context);
    final scheme = Theme.of(context).colorScheme;
    final history = store.denemeler.reversed.take(5).toList();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            'Deneme sınavı',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Rule(Icons.quiz_rounded,
                      '$kDenemeTotal soru: 23 Trafik, 12 İlk Yardım, 9 Araç Tekniği, 6 Trafik Adabı'),
                  _Rule(Icons.timer_rounded, '$kDenemeMinutes dakika süre'),
                  _Rule(Icons.calculate_rounded,
                      'Yanlışlar doğruyu götürmez; geçme puanı 70'),
                  _Rule(Icons.visibility_off_rounded,
                      'Cevaplar sınav bitince açıklamalarıyla gösterilir'),
                  _Rule(Icons.lock_open_rounded, 'Ücretsizde günde 1 deneme, Pro ile sınırsız'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _start(context, store, bank),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Denemeyi başlat'),
                  ),
                ],
              ),
            ),
          ),
          const SectionTitle('Numaralı denemeler'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Her numara hep aynı 50 soruyu verir (3 animasyonlu senaryo dahil). İlerlemeni karşılaştırmak için aynı denemeyi tekrar çözebilirsin.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var m = 1; m <= kNumberedMocks; m++)
                        _MockChip(
                          key: Key('mock_$m'),
                          number: m,
                          best: bestOf(store.denemeler, m),
                          onTap: () => _start(context, store, bank, mock: m),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SectionTitle('Son denemelerin'),
          if (history.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Henüz deneme çözmedin. İlk denemeni çöz, puanların burada görünsün.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            )
          else
            for (final r in history) ...[
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    child: Text(
                      r.net.toStringAsFixed(1),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  title: Text('${r.net.toStringAsFixed(2)} net'),
                  subtitle: Text(
                    '${r.correct} doğru, ${r.wrong} yanlış, ${r.blank} boş',
                  ),
                  trailing: Text(
                    '${r.date.day.toString().padLeft(2, '0')}.'
                    '${r.date.month.toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      );
}

class _MockChip extends StatelessWidget {
  const _MockChip({super.key, required this.number, required this.best, required this.onTap});
  final int number;
  final double? best;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = best != null;
    final passed = done && best! >= 70;
    return ActionChip(
      onPressed: onTap,
      avatar: Icon(
        passed ? Icons.check_circle : (done ? Icons.refresh_rounded : Icons.play_circle_outline),
        size: 18,
        color: passed ? AppColors.success(context) : scheme.primary,
      ),
      label: Text(done ? '$number: ${best!.round()}' : '$number'),
    );
  }
}
