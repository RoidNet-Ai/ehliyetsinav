import 'package:material_ui/material_ui.dart';

import '../../core/content/glossary_tr.dart';
import '../../core/l10n/text_direction.dart';
import '../../core/store/progress_store.dart';

class GlossaryPage extends StatefulWidget {
  const GlossaryPage({super.key});

  @override
  State<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends State<GlossaryPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.sOf(context);
    final q = _q.toLowerCase();
    final items = [
      for (final e in kGlossary)
        if (q.isEmpty ||
            e.$1.toLowerCase().contains(q) ||
            e.$2.toLowerCase().contains(q))
          e,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(s.t('sozluk'))),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                key: const Key('glossary_search'),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: s.t('terim_ara'),
                ),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  for (final e in items)
                    Card(
                      // The glossary is Turkish, so each entry is isolated from
                      // the Arabic paragraph around it.
                      child: ListTile(
                        title: Text(
                          isolateRun(e.$1, Directionality.of(context)),
                        ),
                        subtitle: Text(
                          isolateRun(e.$2, Directionality.of(context)),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      s.t('genel_kavramlardir_resmi_metin_yerine_ge'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
