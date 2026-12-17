import 'package:material_ui/material_ui.dart';

import '../../core/l10n/text_direction.dart';
import '../../core/models/question.dart';
import '../../core/store/progress_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/services/ad_service.dart';
import '../paywall/paywall_page.dart';
import '../../core/exam_report.dart';
import 'option_explanations.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({
    super.key,
    required this.title,
    required this.questions,
    required this.chosen,
    required this.exam,
  });

  final String title;
  final List<Question> questions;
  final Map<int, int> chosen;
  final bool exam;

  @override
  Widget build(BuildContext context) {
    final tx = AppScope.sOf(context);
    var d = 0, y = 0;
    final review = <int>[];
    for (var i = 0; i < questions.length; i++) {
      final c = chosen[i];
      if (c == null) {
        review.add(i);
      } else if (c == questions[i].answer) {
        d++;
      } else {
        y++;
        review.add(i);
      }
    }
    final blank = questions.length - d - y;
    final total = questions.length;
    final net = total == 0 ? 0.0 : d * 100 / total;
    final ratio = questions.isEmpty ? 0.0 : d / questions.length;
    return Scaffold(
      appBar: AppBar(title: Text(tx.t('sonuc'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _ResultPaywallTrigger(),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Text(
                      exam
                          ? net.round().toString()
                          : '\u2066$d / ${questions.length}\u2069',
                      style: Theme.of(context).textTheme.displaySmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text(exam ? tx.t('puan') : tx.t('dogru_kisa')),
                    const SizedBox(height: 14),
                    ProgressBar(
                      value: ratio,
                      color: AppColors.success(context),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Count(
                          tx.t('dogru_buyuk'),
                          d,
                          AppColors.success(context),
                        ),
                        _Count(
                          tx.t('yanlis_buyuk'),
                          y,
                          AppColors.error(context),
                        ),
                        _Count(
                          tx.t('bos'),
                          blank,
                          Theme.of(context).colorScheme.outline,
                        ),
                      ],
                    ),
                    if (exam) ...[
                      const SizedBox(height: 12),
                      Text(
                        tx.t('yanlislar_dogruyu_goturmez_gecme_puani_7'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (exam) _ExamBreakdown(report: ExamReport.of(questions, chosen)),
            if (review.isNotEmpty) ...[
              SectionTitle(tx.t('yanlis_ve_bos_sorular')),
              for (final i in review)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ReviewTile(
                    number: i + 1,
                    question: questions[i],
                    chosen: chosen[i],
                  ),
                ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Center(child: Text(tx.t('hepsi_dogru_harika'))),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                if (exam) AdService.showInterstitial();
              },
              child: Text(tx.t('tamam')),
            ),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        '$value',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: color, fontWeight: FontWeight.w800),
      ),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({
    required this.number,
    required this.question,
    required this.chosen,
  });

  final int number;
  final Question question;
  final int? chosen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final stem = question.text.split('\n\n').last;
    final tx = AppScope.sOf(context);
    return Card(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: Text(
            // The question is Turkish on every screen; on an Arabic one the
            // paragraph is right-to-left and would draw the number at the end of
            // the line and the question mark at the start.
            isolateRun('$number. $stem', Directionality.of(context)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            chosen == null
                ? tx.t('bos_birakildi')
                : tx.f('senin_cevabin', {'l': Question.letters[chosen!]}),
            style: theme.bodySmall,
          ),
          children: [
            Text(
              tx.f('dogru_cevap', {
                'l': Question.letters[question.answer],
                't': question.options[question.answer],
              }),
              style: theme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.success(context),
              ),
            ),
            const SizedBox(height: 8),
            OptionExplanations(question: question),
          ],
        ),
      ),
    );
  }
}

/// Pass/fail, points missing to 70 and where the points were lost.
class _ExamBreakdown extends StatelessWidget {
  const _ExamBreakdown({required this.report});
  final ExamReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final ok = report.passed;
    final color = ok ? AppColors.success(context) : AppColors.error(context);
    final w = report.weakest;
    final String head;
    final tx = AppScope.sOf(context);
    if (ok) {
      head = tx.f('antrenman_puani', {'s': '${report.score.round()}'});
    } else {
      final pts = report.missing * 100 / report.total;
      head = tx.f('baraja_kalan', {
        'p': '${pts.round()}',
        'm': '${report.missing}',
        'n': '${report.neededCorrect}',
      });
    }
    return Card(
      key: const Key('exam_breakdown'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  ok ? Icons.check_circle : Icons.flag_rounded,
                  color: color,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    head,
                    style: theme.titleSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final l in report.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(l.subject.label(tx), style: theme.bodyMedium),
                    ),
                    Expanded(
                      flex: 4,
                      child: ProgressBar(
                        value: l.total == 0 ? 0 : l.correct / l.total,
                        color: l.correct == l.total
                            ? AppColors.success(context)
                            : AppColors.error(context),
                      ),
                    ),
                    SizedBox(
                      width: 128,
                      // Two pieces, each laid out left to right, instead of one
                      // mixed string: a string holding an Arabic word turns the
                      // whole line right-to-left and bidi then moves the score
                      // and the minus to the far end, which read as "1/1 نقطة
                      // 0-". The fraction and the points lost keep their own
                      // order here, so the line reads 1/1 then -0 نقطة.
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        textDirection: TextDirection.ltr,
                        children: [
                          Text(
                            '${l.correct}/${l.total}',
                            style: theme.bodySmall,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            // The word for points comes from the table; it used
                            // to sit here as a Turkish literal.
                            '-${report.lost(l).round()} ${tx.t('puan')}',
                            style: theme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (w != null) ...[
              const SizedBox(height: 4),
              Text(
                tx.f('en_cok_kaybedilen_ders', {
                  's': w.subject.shortLabel(tx),
                  'p': '${report.lost(w).round()}',
                }),
                style: theme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Opens the paywall once, right after the user's first result.
class _ResultPaywallTrigger extends StatefulWidget {
  const _ResultPaywallTrigger();
  @override
  State<_ResultPaywallTrigger> createState() => _ResultPaywallTriggerState();
}

class _ResultPaywallTriggerState extends State<_ResultPaywallTrigger> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      PaywallPage.showOnce(
        context,
        'pw_shown_result',
        PaywallSource.result,
        delay: const Duration(milliseconds: 1800),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
