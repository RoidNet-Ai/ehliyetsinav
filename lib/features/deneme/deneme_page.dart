import 'package:material_ui/material_ui.dart';

import '../../core/models/question.dart';
import '../../core/store/progress_store.dart';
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

class DenemePage extends StatelessWidget {
  const DenemePage({super.key});

  static List<Question> buildExam(QuestionBank bank, {int? seed}) {
    // Prefer questions not yet answered correctly, fill with the rest.
    final out = <Question>[];
    for (final s in Subject.values) {
      final pool = List<Question>.of(bank.ofSubject(s));
      if (s == Subject.trafik) {
        // The real e-sinav mixes in a few animated scenario questions.
        final sc = pool.where((q) => q.isScenario).toList()..shuffle();
        final plain = pool.where((q) => !q.isScenario).toList()..shuffle();
        final k = sc.length < kDenemeScenarios ? sc.length : kDenemeScenarios;
        out.addAll([...sc.take(k), ...plain.take(kDenemeCounts[s]! - k)]..shuffle());
      } else {
        pool.shuffle();
        out.addAll(pool.take(kDenemeCounts[s]!));
      }
    }
    return out;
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
                    onPressed: () async {
                      final n = DateTime.now();
                      final today = store.denemeler.where((r) =>
                          r.date.year == n.year &&
                          r.date.month == n.month &&
                          r.date.day == n.day).length;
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
                          title: 'Deneme sınavı',
                          questions: buildExam(bank),
                          examMinutes: kDenemeMinutes,
                        ),
                      ),
                    );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Denemeyi başlat'),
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
