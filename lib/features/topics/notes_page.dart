import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Short study notes of one topic. Points come from the explanations of the
/// reviewed question bank, so notes and answers never disagree.
class TopicNotes {
  static Map<String, List<String>>? _cache;

  static Future<Map<String, List<String>>> load([AssetBundle? bundle]) async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await (bundle ?? rootBundle).loadString('assets/data/notes.json');
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return _cache = {
      for (final e in m.entries)
        e.key: List<String>.from(
            (e.value as Map<String, dynamic>)['points'] as List),
    };
  }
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
                Text('Ders notu',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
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
                            child: Icon(Icons.lightbulb_outline_rounded,
                                size: 20),
                          ),
                          Expanded(child: Text(p)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onPractice,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Bu konuda soru çöz'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
