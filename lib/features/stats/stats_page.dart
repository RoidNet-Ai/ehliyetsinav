import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/store/progress_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

// The weekday initials come from the table so they read in the chosen
// language; the order is Monday first, which is how the week chart is drawn.
List<String> _daysOf(BuildContext context) =>
    AppScope.sOf(context).t('gunler').split('|');

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final tx = AppScope.sOf(context);
    final bank = AppScope.bankOf(context);
    final week = store.lastSevenDays;
    final maxDay = week.map((e) => e.$2).fold<int>(1, (a, b) => b > a ? b : a);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            tx.t('istatistik'),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '${store.answered}',
                  label: tx.t('cozulen_soru'),
                  icon: Icons.edit_note_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: store.answered == 0
                      ? '–'
                      : '%${(store.accuracy * 100).round()}',
                  label: tx.t('dogru_orani'),
                  icon: Icons.check_circle_rounded,
                  color: AppColors.success(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: '${store.streak}',
                  label: tx.t('gun_seri'),
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.amber,
                ),
              ),
            ],
          ),
          SectionTitle(tx.t('derse_gore_basari')),
          for (final sub in Subject.values) ...[
            _NetRow(subject: sub, nets: store.subjectNets(sub)),
            const SizedBox(height: 8),
          ],
          SectionTitle(tx.t('son_yedi_gun')),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (weekday, count) in week)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '$count',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 8 + 80 * (count / maxDay),
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: count == 0
                                    ? scheme.surfaceContainerHighest
                                    : scheme.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _daysOf(context)[weekday - 1],
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          for (final s in Subject.values) ...[
            SectionTitle(tx.f('konu_listesi', {'s': s.shortLabel(tx)})),
            for (final topic in bank.topics(s)) ...[
              _TopicStat(
                topic: topic,
                questions: bank.ofTopic(s, topic),
                store: store,
                color: AppColors.subjectColor(context, s),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

class _TopicStat extends StatelessWidget {
  const _TopicStat({
    required this.topic,
    required this.questions,
    required this.store,
    required this.color,
  });

  final String topic;
  final List<Question> questions;
  final ProgressStore store;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final seen = questions.where((q) => store.lastResult(q.id) != null).length;
    final right = questions.where((q) => store.lastResult(q.id) == true).length;
    // The denominator is the whole topic, the same one the bar below divides by
    // and the same one the Konular row prints: answered questions would make a
    // topic with gaps read as a perfect score here and as a partial one there.
    final text = seen == 0
        ? tx.t('baslamadin')
        : tx.f('dogru_orani_satiri', {
            'r': '$right',
            't': '${questions.length}',
          });
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    topic,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text(text, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            ProgressBar(
              value: seen == 0 ? 0 : right / questions.length,
              color: color,
            ),
          ],
        ),
      ),
    );
  }
}

class _NetRow extends StatelessWidget {
  const _NetRow({required this.subject, required this.nets});
  final Subject subject;
  final List<double> nets;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.subjectColor(context, subject);
    const maxNet = 100.0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              // Two lines rather than one: the Arabic name over the Turkish
              // section name, which is what the candidate reads on the paper.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subject.shortLabel(AppScope.sOf(context)),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  if (AppScope.sOf(context).lang == AppLang.ar)
                    Text(
                      subject.officialTerm(AppScope.sOf(context)),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            Expanded(
              child: nets.isEmpty
                  ? Text(
                      AppScope.sOf(context).t('henuz_deneme_yok'),
                      style: Theme.of(context).textTheme.bodySmall,
                    )
                  : SizedBox(
                      height: 36,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final n in nets)
                            Expanded(
                              child: Container(
                                height: 6 + 30 * (n.clamp(0, maxNet) / maxNet),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Text(
              nets.isEmpty ? '' : '%${nets.last.round()}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
