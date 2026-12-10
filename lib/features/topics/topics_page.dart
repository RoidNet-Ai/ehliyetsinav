import 'package:material_ui/material_ui.dart';

import '../../core/models/question.dart';
import '../../core/store/progress_store.dart';
import 'topic_list_page.dart';

/// "Konular" tab: subject switch plus topic list.
class TopicsPage extends StatefulWidget {
  const TopicsPage({super.key});

  @override
  State<TopicsPage> createState() => _TopicsPageState();
}

class _TopicsPageState extends State<TopicsPage> {
  Subject _subject = Subject.trafik;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Row(
              children: [
                Text(
                  AppScope.sOf(context).t('konular'),
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<Subject>(
              showSelectedIcon: false,
              segments: [
                for (final s in Subject.values)
                  ButtonSegment(
                      value: s,
                      label: Text(s.label(AppScope.sOf(context)))),
              ],
              selected: {_subject},
              onSelectionChanged: (v) => setState(() => _subject = v.first),
            ),
          ),
          Expanded(child: TopicList(subject: _subject)),
        ],
      ),
    );
  }
}
