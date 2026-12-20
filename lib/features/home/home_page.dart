import 'package:material_ui/material_ui.dart';

import '../../core/free_tier.dart';
import '../../core/models/question.dart';
import '../../core/services/pro_service.dart';
import '../../core/store/progress_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../mistakes/mistakes_page.dart';
import '../glossary/glossary_page.dart';
import '../plan/plan_page.dart';
import '../quiz/quiz_page.dart';
import '../settings/exam_date_flow.dart';
import '../topics/topic_list_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onOpenTab, this.now});

  final void Function(int tab) onOpenTab;

  /// Injectable clock for stable screenshots and tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final store = AppScope.of(context);
    final bank = AppScope.bankOf(context);
    final today = now ?? DateTime.now();
    final exam = store.examDate;
    final days = exam
        ?.difference(DateTime(today.year, today.month, today.day))
        .inDays;
    final scheme = Theme.of(context).colorScheme;
    final mistakes = store.mistakeIds.length;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            // The localized title, so the header follows the listing of the
            // language the student picked instead of one fixed name.
            tx.t('ehliyet_sinavi_2027'),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          _Countdown(store: store, days: days),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '${store.streak}',
                  label: tx.t('gun_seri'),
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.amber,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: '${store.todayCount}',
                  label: tx.t('bugun_cozulen'),
                  icon: Icons.today_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: store.answered == 0
                      ? '–'
                      : '%${(store.accuracy * 100).round()}',
                  label: tx.t('dogru_orani'),
                  icon: Icons.track_changes_rounded,
                  color: AppColors.success(context),
                ),
              ),
            ],
          ),
          SectionTitle(tx.t('derse_gore_calis')),
          for (final s in Subject.values) ...[
            _SubjectCard(subject: s),
            const SizedBox(height: 10),
          ],
          SectionTitle(tx.t('hizli_basla')),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: scheme.secondaryContainer,
                child: Icon(
                  Icons.event_note_rounded,
                  color: scheme.onSecondaryContainer,
                ),
              ),
              title: Text(tx.t('bugunun_plani')),
              subtitle: Text(
                tx.f('bugun_plan_soru', {
                  'd': '${store.todayCount}',
                  'g': '${store.dailyGoal}',
                }),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => const PlanPage())),
            ),
          ),
          const SizedBox(height: 10),
          _ResumeCard(store: store, bank: bank),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(
                  Icons.menu_book_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              title: Text(tx.t('sozluk')),
              subtitle: Text(tx.t('sik_gecen_terimlerin_kisa_aciklamalari')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const GlossaryPage()),
              ),
            ),
          ),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(
                  Icons.timer_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              title: Text(tx.t('deneme_sinavi')),
              subtitle: Text(tx.t('50_soru_45_dakika_gercek_sinav_duzeninde')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => onOpenTab(2),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: scheme.errorContainer,
                child: Icon(
                  Icons.replay_rounded,
                  color: scheme.onErrorContainer,
                ),
              ),
              title: Text(tx.t('yanlislarim')),
              subtitle: Text(
                mistakes == 0
                    ? tx.t('su_an_yanlis_yok')
                    : tx.f('yanlisi_tekrar_coz', {'n': '$mistakes'}),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const MistakesPage()),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _WeakTopicCard(store: store, bank: bank),
          const SizedBox(height: 10),
          _DueCard(store: store, bank: bank),

          FilledButton.icon(
            onPressed: () {
              final qs = List<Question>.of(
                FreeTier.openOnly(bank, bank.all, isPro: ProService.isPro),
              )..shuffle();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QuizPage(
                    title: tx.t('karisik_sorular'),
                    questions: qs.take(10).toList(),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(tx.t('10_karisik_soru_coz')),
          ),
        ],
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.days, required this.store});
  final int? days;
  final ProgressStore store;

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final scheme = Theme.of(context).colorScheme;
    final d = days;
    final exam = store.examDate;
    final String head;
    final String big;
    final String sub;
    if (d == null || exam == null) {
      head = tx.t('sinav_tarihin');
      big = tx.t('tarihini_sec');
      sub = tx.t('esinav_randevu');
    } else {
      head = tx.t('ehliyet_esinavin_icin');
      big = d > 0 ? tx.f('gun_kaldi', {'d': '$d'}) : tx.t('sinav_gunu');
      sub = tx.f('senin_tarihin', {'d': formatDate(exam)});
    }
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => pickExamDate(context, store),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [scheme.primary, scheme.primary.withValues(alpha: 0.78)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    head,
                    style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    big,
                    style: TextStyle(
                      color: scheme.onPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sub,
                    style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.school_rounded,
              size: 54,
              color: scheme.onPrimary.withValues(alpha: 0.9),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject});
  final Subject subject;

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final store = AppScope.of(context);
    final bank = AppScope.bankOf(context);
    final qs = bank.ofSubject(subject);
    final done = qs.where((q) => store.lastResult(q.id) == true).length;
    final color = AppColors.subjectColor(context, subject);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TopicListPage(subject: subject),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color.withValues(alpha: 0.16),
                child: Icon(switch (subject) {
                  Subject.trafik => Icons.traffic_rounded,
                  Subject.ilkyardim => Icons.medical_services_rounded,
                  Subject.aracteknigi => Icons.car_repair_rounded,
                  Subject.adap => Icons.handshake_rounded,
                }, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.label(tx),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      done == 0
                          ? tx.f('cozulen_yok', const {})
                          : tx.f('cozulen_dogru', {
                              'd': '$done',
                              't': '${qs.length}',
                            }),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    ProgressBar(
                      value: qs.isEmpty ? 0 : done / qs.length,
                      color: color,
                    ),
                    if (!ProService.isPro) ...[
                      const SizedBox(height: 10),
                      // The free count belongs on the home card itself:
                      // without it the section reads as fully paid until
                      // the student digs into the topic list.
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_open_rounded,
                              size: 15,
                              color: color,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                tx.f('ucretsiz_soru_acik', {
                                  'n':
                                      '${FreeTier.freeQuestions(bank, subject).length}',
                                }),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: color,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

/// Finds the topic with the lowest share of correct last answers (at least
/// two answered) and offers a focused set of its questions.
/// Spaced review: questions whose review day (1, 3, 7, 14 days after a miss)
/// has come.
class _DueCard extends StatelessWidget {
  const _DueCard({required this.store, required this.bank});
  final ProgressStore store;
  final QuestionBank bank;

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final scheme = Theme.of(context).colorScheme;
    final qs = <Question>[
      for (final id in store.dueIds())
        if (bank.byId(id) != null) bank.byId(id)!,
    ];
    if (qs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: CircleAvatar(
            backgroundColor: scheme.secondaryContainer,
            child: Icon(
              Icons.event_repeat_rounded,
              color: scheme.onSecondaryContainer,
            ),
          ),
          title: Text(tx.t('bugunun_tekrari')),
          subtitle: Text(tx.f('sorular_tekrar_zamani', {'n': '${qs.length}'})),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => QuizPage(
                title: tx.t('bugunun_tekrari'),
                questions: qs.take(15).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Continues the last unfinished quiz or deneme exactly where it stopped.
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.store, required this.bank});
  final ProgressStore store;
  final QuestionBank bank;

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final sess = store.session;
    if (sess == null) return const SizedBox.shrink();
    final qs = <Question>[
      for (final id in (sess['ids'] as List? ?? const []))
        if (bank.byId(id as String) != null) bank.byId(id)!,
    ];
    if (qs.isEmpty || qs.length != (sess['ids'] as List).length) {
      return const SizedBox.shrink();
    }
    final idx = ((sess['index'] as int?) ?? 0) + 1;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        color: scheme.primaryContainer,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: Icon(
            Icons.play_circle_fill_rounded,
            size: 36,
            color: scheme.onPrimaryContainer,
          ),
          title: Text(
            tx.t('kaldigin_yerden_devam_et'),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: scheme.onPrimaryContainer,
            ),
          ),
          subtitle: Text(
            '${sess['title']}, soru $idx / ${qs.length}',
            style: TextStyle(color: scheme.onPrimaryContainer),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => QuizPage(
                title: sess['title'] as String,
                questions: qs,
                examMinutes: sess['exam'] as int?,
                resume: sess,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WeakTopicCard extends StatelessWidget {
  const _WeakTopicCard({required this.store, required this.bank});
  final ProgressStore store;
  final QuestionBank bank;

  (Subject, String, double)? _weakest() {
    (Subject, String, double)? best;
    for (final s in Subject.values) {
      for (final t in bank.topics(s)) {
        final qs = bank.ofTopic(s, t);
        final answered = qs
            .where((q) => store.lastResult(q.id) != null)
            .toList();
        if (answered.length < 2) continue;
        final ok = answered.where((q) => store.lastResult(q.id) == true).length;
        final rate = ok / answered.length;
        if (rate < 1 && (best == null || rate < best.$3)) best = (s, t, rate);
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    final scheme = Theme.of(context).colorScheme;
    final w = _weakest();
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: scheme.tertiaryContainer,
          child: Icon(
            Icons.trending_up_rounded,
            color: scheme.onTertiaryContainer,
          ),
        ),
        title: Text(tx.t('en_zayif_konun')),
        subtitle: Text(
          w == null
              ? tx.t('zayif_konun_burada')
              : tx.f('zayif_konu_satir', {
                  's': w.$2,
                  'p': '${(w.$3 * 100).round()}',
                }),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: w == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QuizPage(
                    title: w.$2,
                    questions: (List<Question>.of(
                      FreeTier.openOnly(
                        bank,
                        bank.ofTopic(w.$1, w.$2),
                        isPro: ProService.isPro,
                      ),
                    )..shuffle()).take(10).toList(),
                  ),
                ),
              ),
      ),
    );
  }
}
