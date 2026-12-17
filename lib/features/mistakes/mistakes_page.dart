import 'package:material_ui/material_ui.dart';

import '../../core/free_tier.dart';
import '../../core/l10n/text_direction.dart';
import '../../core/models/question.dart';
import '../../core/store/progress_store.dart';
import '../../core/services/pro_service.dart';
import '../paywall/paywall_page.dart';
import '../quiz/quiz_page.dart';

class MistakesPage extends StatelessWidget {
  const MistakesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final s = AppScope.sOf(context);
    final bank = AppScope.bankOf(context);
    final ids = store.mistakeIds;
    final qs = <Question>[
      for (final id in ids)
        if (bank.byId(id) != null) bank.byId(id)!,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(s.t('yanlislarim'))),
      body: SafeArea(
        child: qs.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 64,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.t('yanlis_sorun_yok'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.t('yanlis_yaptigin_sorular_burada_toplanir'),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    s.f('sorular_seni_bekliyor', {'n': '${qs.length}'}),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  // Mistakes made on free questions are reviewed free;
                  // only the paid remainder sits behind Pro. Gating the
                  // whole list read as "everything is locked".
                  Builder(
                    builder: (context) {
                      final freeQs = FreeTier.openOnly(
                        bank,
                        qs,
                        isPro: ProService.isPro,
                      );
                      final paidCount = qs.length - freeQs.length;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton.icon(
                            onPressed: () async {
                              if (freeQs.isEmpty &&
                                  !await PaywallPage.show(
                                    context,
                                    source: PaywallSource.locked,
                                  )) {
                                return;
                              }
                              if (!context.mounted) return;
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (_) => QuizPage(
                                    title: s.t('yanlislarim'),
                                    questions: freeQs.isEmpty ? qs : freeQs,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.replay_rounded),
                            label: Text(
                              freeQs.isEmpty
                                  ? s.t('tekrar_coz_pro')
                                  : s.f('yanlisi_tekrar_coz', {
                                      'n': '${freeQs.length}',
                                    }),
                            ),
                          ),
                          if (paidCount > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: InkWell(
                                onTap: () => PaywallPage.show(
                                  context,
                                  source: PaywallSource.locked,
                                ),
                                child: Text(
                                  s.f('pro_ile_daha', {'n': '$paidCount'}),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  for (final q in qs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(
                            isolateRun(
                              q.text.split('\n\n').last,
                              Directionality.of(context),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${q.subject.shortLabel(AppScope.sOf(context))} · ${q.topic}',
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
