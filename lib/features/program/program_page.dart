import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_spec.dart';

class ProgramPage extends StatelessWidget {
  const ProgramPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final done = state.doneSteps.length;
    final total = spec.stepCount;
    return Scaffold(
      appBar: AppBar(title: Text(t('programme', lang))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${lat(done)} / ${lat(total)} ${t('completed', lang)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Pill(percentLabel(total == 0 ? 0 : done * 100 ~/ total)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ProgressLine(value: total == 0 ? 0 : done / total),
                ],
              ),
            ),
          ),
          for (var w = 0; w < spec.weeks.length; w++) ...[
            SectionLabel('${t('week_n', lang)} ${lat(w + 1)}'),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(spec.weeks[w].title(lang),
                          style: Theme.of(context).textTheme.titleSmall),
                    ),
                    for (var s = 0; s < spec.weeks[w].steps.length; s++)
                      CheckboxListTile(
                        value: state.isStepDone('w${w}s$s'),
                        onChanged: (_) => state.toggleStep('w${w}s$s'),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          spec.weeks[w].steps[s].title(lang),
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
