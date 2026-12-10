import 'package:material_ui/material_ui.dart';

import '../../core/store/progress_store.dart';

String formatDate(DateTime d) => '${d.day}.${d.month}.${d.year}';

/// The MEB e-sinav date is personal (each candidate books an appointment),
/// so the user always enters it by hand. Local only.
Future<void> pickExamDate(BuildContext context, ProgressStore store) async {
  final now = DateTime.now();
  final d = await showDatePicker(
    context: context,
    helpText: AppScope.sOf(context).t('sinav_tarihini_sec'),
    initialDate: now.add(const Duration(days: 30)),
    firstDate: now,
    lastDate: DateTime(now.year + 2, 12, 31),
  );
  if (d != null) await store.setExamDate(d);
}
