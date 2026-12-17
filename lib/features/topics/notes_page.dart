import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/text_direction.dart';
import '../../core/store/progress_store.dart';

/// Short study notes of one topic. Points come from the explanations of the
/// reviewed question bank, so notes and answers never disagree.
class TopicNotes {
  /// The bank's subject id for first aid, matched exactly. The subject is a
  /// fixed id from notes.json, not a display string, so no case folding is
  /// involved and a dotted İ can never break the match.
  static const String firstAidSubject = 'ilkyardim';

  static Map<String, List<String>>? _cache;
  static Set<String> _firstAid = const <String>{};

  static Future<Map<String, List<String>>> load([AssetBundle? bundle]) async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await (bundle ?? rootBundle).loadString(
      'assets/data/notes.json',
    );
    final m = jsonDecode(raw) as Map<String, dynamic>;
    _firstAid = {
      for (final e in m.entries)
        if ((e.value as Map<String, dynamic>)['subject'] == firstAidSubject)
          e.key,
    };
    return _cache = {
      for (final e in m.entries)
        e.key: List<String>.from(
          (e.value as Map<String, dynamic>)['points'] as List,
        ),
    };
  }

  /// First aid topics carry a fixed disclaimer on the notes screen: the
  /// content prepares for the exam and is not medical advice.
  static bool isFirstAid(String topic) => _firstAid.contains(topic);
}

class NotesPage extends StatelessWidget {
  const NotesPage({super.key, required this.topic, required this.onPractice});
  final String topic;
  final VoidCallback onPractice;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(topic)),
      body: SafeArea(
        child: FutureBuilder<Map<String, List<String>>>(
          future: TopicNotes.load(),
          builder: (context, snap) {
            final pts = snap.data?[topic] ?? const <String>[];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Text(
                  AppScope.sOf(context).t('ders_notu'),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (final p in pts)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2, right: 10),
                            child: Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 20,
                            ),
                          ),
                          // The notes are Turkish; on an Arabic screen the
                          // right-to-left paragraph would otherwise put the
                          // full stop at the start of every line.
                          Expanded(
                            child: Text(
                              isolateRun(p, Directionality.of(context)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onPractice,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(AppScope.sOf(context).t('bu_konuda_soru_coz')),
                ),
                if (TopicNotes.isFirstAid(topic))
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppScope.sOf(context).t('ilk_yardim_uyarisi'),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onErrorContainer,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
