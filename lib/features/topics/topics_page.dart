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
          // Wrap chips, not a SegmentedButton: the four subject names are
          // long in every language (Traffic and Environment / الإسعافات
          // الأولية) and a segmented control broke them mid-word.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in Subject.values)
                    ChoiceChip(
                      label: Text(s.label(AppScope.sOf(context))),
                      selected: _subject == s,
                      onSelected: (_) => setState(() => _subject = s),
                    ),
                ],
              ),
            ),
          ),
          Expanded(child: TopicList(subject: _subject)),
        ],
      ),
    );
  }
}
