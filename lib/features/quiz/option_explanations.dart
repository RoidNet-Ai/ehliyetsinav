import 'package:material_ui/material_ui.dart';

import '../../core/models/question.dart';
import '../../core/theme/app_theme.dart';

/// Per-option explanation list: why each option A-D is right or wrong.
class OptionExplanations extends StatelessWidget {
  const OptionExplanations({super.key, required this.question});

  final Question question;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final good = AppColors.success(context);
    final bad = Theme.of(context).colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < question.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  i == question.answer
                      ? Icons.check_circle
                      : Icons.cancel_outlined,
                  size: 18,
                  color: i == question.answer ? good : bad,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${Question.letters[i]}) ${question.options[i]} — ${question.optionExplanations[i]}',
                    style: theme.bodyMedium?.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
