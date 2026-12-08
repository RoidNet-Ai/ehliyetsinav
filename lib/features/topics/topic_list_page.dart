import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../core/services/ad_service.dart';
import '../../core/models/question.dart';
import '../../core/services/pro_service.dart';
import '../paywall/paywall_page.dart';
import '../../core/store/progress_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../quiz/quiz_page.dart';
import 'notes_page.dart';

/// Full-screen topic list of one subject.
class TopicListPage extends StatelessWidget {
  const TopicListPage({super.key, required this.subject});
  final Subject subject;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(subject.label)),
        body: SafeArea(child: TopicList(subject: subject)),
      );
}

/// Topic rows with per-topic progress. Reused by the Konular tab.

/// Per-day rewarded unlocks: a topic unlocked by an opt-in rewarded ad
/// stays fully open until local midnight.
class AdTopicUnlocks {
  static const _dayKey = 'eh_unlock_topic_day';
  static const _topicsKey = 'eh_unlock_topics';

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  static Future<Set<String>> unlocked() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_dayKey) != _today()) return <String>{};
    return (prefs.getStringList(_topicsKey) ?? <String>[]).toSet();
  }

  static Future<void> unlock(String topic) async {
    final prefs = await SharedPreferences.getInstance();
    final set = prefs.getString(_dayKey) == _today()
        ? (prefs.getStringList(_topicsKey) ?? <String>[]).toSet()
        : <String>{};
    set.add(topic);
    await prefs.setString(_dayKey, _today());
    await prefs.setStringList(_topicsKey, set.toList());
  }
}

class TopicList extends StatelessWidget {
  const TopicList({super.key, required this.subject});
  final Subject subject;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final bank = AppScope.bankOf(context);
    final color = AppColors.subjectColor(context, subject);
    final all = bank.ofSubject(subject);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: Icon(Icons.shuffle_rounded, color: color),
            title: Text('Tüm ${subject.label} soruları'),
            subtitle: Text(ProService.isPro
                ? '${all.length} soru, karışık sırayla'
                : 'Pro ile ${all.length} soru, karışık sırayla'),
            trailing: Icon(ProService.isPro
                ? Icons.chevron_right_rounded
                : Icons.lock_rounded),
            onTap: () async {
              if (!ProService.isPro &&
                  !await PaywallPage.show(context,
                      source: PaywallSource.locked)) {
                return;
              }
              if (!context.mounted) return;
              _start(context, '${subject.label}: karışık',
                  List<Question>.of(all)..shuffle());
            },
          ),
        ),
        const SectionTitle('Konular'),
        for (final topic in bank.topics(subject)) ...[
          _TopicRow(
            subject: subject,
            topic: topic,
            questions: bank.ofTopic(subject, topic),
            store: store,
            color: color,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  static void _start(BuildContext context, String title, List<Question> qs) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => QuizPage(title: title, questions: qs),
    ));
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.subject,
    required this.topic,
    required this.questions,
    required this.store,
    required this.color,
  });

  final Subject subject;
  final String topic;
  final List<Question> questions;
  final ProgressStore store;
  final Color color;

  Future<void> _openTopic(BuildContext context) async {
    if (ProService.isPro) {
      TopicList._start(context, topic, questions);
      return;
    }
    final unlocked = await AdTopicUnlocks.unlocked();
    if (!context.mounted) return;
    if (unlocked.contains(topic)) {
      TopicList._start(context, topic, questions);
      return;
    }
    final freeCount = AppConfig.freeCountForTopic(questions.length);
    if (freeCount >= questions.length) {
      TopicList._start(context, topic, questions);
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konu kilitli'),
        content: Text(
            'İlk $freeCount soru ücretsiz. Bugünlük tüm konuyu açmak için kısa bir reklam izleyebilir ya da Pro\'ya geçebilirsin.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('free'),
            child: Text('Ücretsiz başla ($freeCount soru)'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('pro'),
            child: const Text('Pro'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('ad'),
            child: const Text('Reklam izle'),
          ),
        ],
      ),
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'free') {
      TopicList._start(
          context, topic, questions.take(freeCount).toList());
      return;
    }
    if (choice == 'pro') {
      await PaywallPage.show(context, source: PaywallSource.locked);
      return;
    }
    // Strictly opt-in rewarded ad: the topic unlocks only on the SDK
    // reward callback, never on show or dismiss.
    var rewarded = false;
    AdService.showRewarded(
      onReward: () {
        rewarded = true;
        AdTopicUnlocks.unlock(topic);
      },
      onClosed: () async {
        if (!context.mounted) return;
        if (rewarded) {
          TopicList._start(context, topic, questions);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Konu açılmadı: reklam tamamlanmadı.')));
        }
      },
      onFailed: () async {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Reklam şu anda hazır değil. Birazdan tekrar dene.')));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = questions.where((q) => store.lastResult(q.id) == true).length;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openTopic(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$done / ${questions.length} doğru',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    ProgressBar(
                      value: questions.isEmpty ? 0 : done / questions.length,
                      color: color,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Ders notu',
                icon: const Icon(Icons.menu_book_rounded),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => NotesPage(
                      topic: topic,
                      onPractice: () {
                        Navigator.of(context).pop();
                        TopicList._start(
                          context,
                          topic,
                          ProService.isPro
                              ? questions
                              : questions
                                  .take(AppConfig.freeCountForTopic(
                                      questions.length))
                                  .toList(),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const Icon(Icons.play_circle_outline_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
