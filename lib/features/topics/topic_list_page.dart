import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../core/free_tier.dart';
import '../../core/services/ad_service.dart';
import '../../core/models/question.dart';
import '../../core/services/pro_service.dart';
import '../paywall/paywall_page.dart';
import '../../core/l10n/strings.dart';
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
        appBar: AppBar(title: Text(subject.label(AppScope.sOf(context)))),
        body: SafeArea(child: TopicList(subject: subject)),
      );
}

/// Questions one completed rewarded video adds to a topic.
const int kAdQuestionsPerVideo = 10;

/// Per-day rewarded unlocks: each completed opt-in rewarded video opens
/// [kAdQuestionsPerVideo] more questions in one topic until local midnight,
/// capped at that topic's paid questions, so the video can never open a
/// whole topic. Same shape as the other question-bank apps.
class AdTopicUnlocks {
  static const _dayKey = 'eh_unlock_topic_day';

  static String _key(String topic) => 'eh_unlock_topic_$topic';

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  /// Questions unlocked today in [topic].
  static Future<int> of(String topic) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_dayKey) != _today()) return 0;
    return prefs.getInt(_key(topic)) ?? 0;
  }

  /// The most questions a topic's rewarded videos may open in one day: 40% of
  /// the topic's paid questions, and never the whole topic. Videos stop paying
  /// out at whichever limit is lower.
  static int rewardedLimitFor(int cap) {
    if (cap <= 1) return 0;
    final pct = cap * 40 ~/ 100;
    final allButOne = cap - 1;
    return pct < allButOne ? pct : allButOne;
  }

  /// Videos one topic may reward in one day. Without a ceiling a user could
  /// watch their way through a small topic and never need Pro.
  static const int kAdGrantsPerTopicPerDay = 3;

  static String _videoKey(String topic) => 'eh_unlock_videos_$topic';

  /// Videos still available today for [topic]. The screen asks this before it
  /// offers an ad, so no ad ever plays for zero questions.
  static Future<int> grantsLeft(String topic) async {
    final prefs = await SharedPreferences.getInstance();
    final videos = prefs.getString(_dayKey) == _today()
        ? (prefs.getInt(_videoKey(topic)) ?? 0)
        : 0;
    final left = kAdGrantsPerTopicPerDay - videos;
    return left > 0 ? left : 0;
  }

  /// Paid questions a video can still open in a topic with [cap] paid
  /// questions of which [unlocked] are already open today. Zero means an ad
  /// buys nothing.
  static int roomFor(int cap, int unlocked) {
    final limit = rewardedLimitFor(cap);
    final room = limit - unlocked;
    return room > 0 ? room : 0;
  }

  /// Grants up to [n] unlocks for today. [cap] is the topic's paid questions;
  /// one of them always stays locked, so the topic is never fully open without
  /// Pro, and at most [kAdGrantsPerTopicPerDay] videos count in one topic in
  /// one day.
  static Future<int> grant(String topic, int n, int cap) async {
    if (cap <= 0) return 0;
    final prefs = await SharedPreferences.getInstance();
    final fresh = prefs.getString(_dayKey) == _today();
    final cur = fresh ? (prefs.getInt(_key(topic)) ?? 0) : 0;
    final videos = fresh ? (prefs.getInt(_videoKey(topic)) ?? 0) : 0;
    if (videos >= kAdGrantsPerTopicPerDay) return 0;
    final limit = rewardedLimitFor(cap);
    final room = limit - cur;
    final add = room <= 0 ? 0 : n.clamp(0, room);
    if (add > 0) {
      await prefs.setString(_dayKey, _today());
      await prefs.setInt(_key(topic), cur + add);
      await prefs.setInt(_videoKey(topic), videos + 1);
    }
    return add;
  }
}

class TopicList extends StatelessWidget {
  const TopicList({super.key, required this.subject});
  final Subject subject;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final tx = AppScope.sOf(context);
    final bank = AppScope.bankOf(context);
    final color = AppColors.subjectColor(context, subject);
    final all = bank.ofSubject(subject);
    final topics = bank.topics(subject);
    // Per section: 35% of this section, capped at 100 open questions.
    final freeQs = FreeTier.freeQuestions(bank, subject);
    final freeTotal = AppConfig.freeCountForSection(all.length);
    final paidTotal = all.length - freeTotal;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (!ProService.isPro)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Row(
              children: [
                Icon(Icons.lock_outline, size: 16, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tx.f('ucretsiz_vs_pro', {'f': '$freeTotal', 'p': '$paidTotal'}),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: Icon(Icons.shuffle_rounded, color: color),
            title: Text(tx.f('tum_konu_sorulari', {'s': subject.label(tx)})),
            // Mixed practice is open to everyone: free users shuffle this
            // section's free questions, Pro shuffles the whole section.
            // It used to be locked outright without Pro, which made the
            // whole section look locked even though 35% of it is free.
            subtitle: Text(ProService.isPro
                ? tx.f('sorular_karisik', {'n': '${all.length}'})
                : tx.f('sorular_karisik', {'n': '$freeTotal'})),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              final pool = ProService.isPro ? all : freeQs;
              _start(context, tx.f('karisik_baslik', {'s': subject.label(tx)}),
                  List<Question>.of(pool)..shuffle());
            },
          ),
        ),
        SectionTitle(AppScope.sOf(context).t('konular')),
        for (final topic in topics) ...[
          _TopicRow(
            subject: subject,
            topic: topic,
            questions: bank.ofTopic(subject, topic),
            freeQuestions: FreeTier.freeQuestions(bank, subject)
                .where((q) => q.topic == topic)
                .toList(),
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

class _TopicRow extends StatefulWidget {
  const _TopicRow({
    required this.subject,
    required this.topic,
    required this.questions,
    required this.freeQuestions,
    required this.store,
    required this.color,
  });

  final Subject subject;
  final String topic;
  final List<Question> questions;

  /// This topic's share of the section's free questions (see FreeTier).
  final List<Question> freeQuestions;
  final ProgressStore store;
  final Color color;

  @override
  State<_TopicRow> createState() => _TopicRowState();
}

class _TopicRowState extends State<_TopicRow> {
  /// The table, in the language the student picked.
  S get tx => AppScope.sOf(context);

  int _unlocked = 0;
  int _videosLeft = AdTopicUnlocks.kAdGrantsPerTopicPerDay;

  int get _base => widget.freeQuestions.length;

  /// Open right now: the free set plus today's rewarded unlocks, which
  /// open the next locked questions of this topic in order.
  List<Question> get _openQuestions {
    if (ProService.isPro) return widget.questions;
    final freeIds = widget.freeQuestions.map((q) => q.id).toSet();
    final extra = widget.questions
        .where((q) => !freeIds.contains(q.id))
        .take(_unlocked);
    final openIds = {...freeIds, ...extra.map((q) => q.id)};
    return widget.questions.where((q) => openIds.contains(q.id)).toList();
  }

  int get _freeLimit => _openQuestions.length;

  int get _locked => widget.questions.length - _freeLimit;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await AdTopicUnlocks.of(widget.topic);
    final v = await AdTopicUnlocks.grantsLeft(widget.topic);
    if (mounted) {
      setState(() {
        _unlocked = u;
        _videosLeft = v;
      });
    }
  }

  /// Strictly opt-in rewarded ad: the unlock is granted only on the SDK
  /// reward callback, never on show or dismiss.
  Future<void> _watchAd() async {
    // No ad is shown when the day's bonus is used up or only the last paid
    // question is left: the user would watch an ad and get nothing.
    if (_videosLeft <= 0 ||
        AdTopicUnlocks.roomFor(widget.questions.length - _base, _unlocked) <=
            0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(tx.t('bugunluk_bonus_bitti_gece_yarisi_yenilen'))));
      }
      return;
    }
    var earned = false;
    AdService.showRewarded(
      onReward: () => earned = true,
      onClosed: () async {
        if (!earned) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(tx.t('soru_acilmadi_reklam_tamamlanmadi'))));
          }
          return;
        }
        final granted = await AdTopicUnlocks.grant(
            widget.topic, kAdQuestionsPerVideo, widget.questions.length - _base);
        await _load();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(granted > 0
                ? tx.f('konuda_acilan_soru', {'n': '$granted'})
                : tx.t('konunun_tum_sorulari_acik'))));
      },
      onFailed: () async {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(tx.t('reklam_su_anda_hazir_degil_birazdan_tekr'))));
      },
    );
  }

  Future<void> _openTopic(BuildContext context) async {
    if (ProService.isPro || _locked <= 0) {
      TopicList._start(context, widget.topic, widget.questions);
      return;
    }
    final freeCount = _freeLimit;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tx.t('ucretsiz_sorular_acik')),
        content: Text(tx.f('ilk_ucretsiz_aciklama', {
          'f': '$freeCount',
          'a': '$kAdQuestionsPerVideo',
        })),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('free'),
            child: Text(tx.f('ucretsiz_basla', {'n': '$freeCount'})),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('pro'),
            child: const Text('Pro'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('ad'),
            child: Text(tx.t('reklam_izle')),
          ),
        ],
      ),
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'free') {
      TopicList._start(context, widget.topic, _openQuestions);
      return;
    }
    if (choice == 'pro') {
      await PaywallPage.show(context, source: PaywallSource.locked);
      return;
    }
    await _watchAd();
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.questions
        .where((q) => widget.store.lastResult(q.id) == true)
        .length;
    final showBoundary = !ProService.isPro && _locked > 0;
    final freeSuffix =
        ProService.isPro
          ? ''
          : ' · ${tx.f('ilk_ucretsiz_kisa', {'n': '$_freeLimit'})}';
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
                      widget.topic,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tx.f('dogru_orani_satiri', {
            'r': '$done',
            't': '${widget.questions.length}',
          }) +
              freeSuffix,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    ProgressBar(
                      value: widget.questions.isEmpty
                          ? 0
                          : done / widget.questions.length,
                      color: widget.color,
                    ),
                    if (showBoundary) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.lock_outline_rounded,
                              size: 14,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '$_locked soru kilitli',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                            ),
                          ),
                          if (AdTopicUnlocks.roomFor(
                                  widget.questions.length - _base,
                                  _unlocked) >
                              0)
                            if (_videosLeft > 0)
                              TextButton.icon(
                                onPressed: _watchAd,
                                icon: const Icon(
                                    Icons.play_circle_outline_rounded,
                                    size: 18),
                                label: const Text(
                                    '+$kAdQuestionsPerVideo soru'),
                              )
                            else
                              Text(
                                tx.t('bugunluk_bonus_bitti_gece_yarisi_yenilen'),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant),
                              ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: tx.t('ders_notu'),
                icon: const Icon(Icons.menu_book_rounded),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => NotesPage(
                      topic: widget.topic,
                      onPractice: () {
                        Navigator.of(context).pop();
                        TopicList._start(
                          context,
                          widget.topic,
                          _openQuestions,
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
