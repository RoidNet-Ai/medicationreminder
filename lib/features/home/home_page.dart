import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_spec.dart';
import '../about/about_page.dart';
import '../guide/guide_page.dart';
import '../log/log_page.dart';
import '../program/program_page.dart';
import '../report/report_page.dart';
import '../settings/settings_page.dart';
import '../signature/signature_section.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final done = state.displayDoneSteps;
    final total = spec.stepCount;
    return Scaffold(
      appBar: AppBar(
        title: Text(spec.name(lang)),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SettingsPage(state: state)),
            ),
            icon: const Icon(Icons.settings_outlined),
            tooltip: t('settings', lang),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(spec.tagline(lang),
                style: Theme.of(context).textTheme.titleMedium),
          ),
          if (spec.hasSignature) ...[
            SectionLabel(spec.signatureTitleAr.isNotEmpty && lang == 'ar'
                ? spec.signatureTitleAr
                : spec.signatureTitleEn),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SignatureSection(state: state),
              ),
            ),
          ],
          if (state.showExample) ...[
            const SizedBox(height: 8),
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('example_title', lang),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(t('example_body', lang),
                        style: Theme.of(context).textTheme.bodySmall),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: state.dismissExample,
                        child: Text(t('example_clear', lang)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (spec.redFlags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFFFFF4F2),
              child: ListTile(
                leading: const Icon(Icons.health_and_safety_outlined,
                    color: Color(0xFFB3261E)),
                title: Text(t('red_flags', lang),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _RedFlagPage(lang: lang),
                  ),
                ),
              ),
            ),
          ],
          if (total > 0) ...[
            const SectionLabel(''),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(t('your_progress', lang),
                              style: Theme.of(context).textTheme.titleMedium),
                        ),
                        Pill('${lat(done)} / ${lat(total)}'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ProgressLine(value: total == 0 ? 0 : done / total),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProgramPage(state: state),
                        ),
                      ),
                      child: Text(t('programme', lang)),
                    ),
                  ],
                ),
              ),
            ),
          ],
          SectionLabel(t('quick_actions', lang)),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(t('guide', lang)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => GuidePage(state: state)),
                  ),
                ),
                if (spec.logFields.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.edit_note_outlined),
                    title: Text(t('log', lang)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => LogPage(state: state)),
                    ),
                  ),
                if (spec.logFields.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.summarize_outlined),
                    title: Text(spec.reportTitle(lang)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ReportPage(state: state)),
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(t('about', lang)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => AboutPage(state: state)),
                  ),
                ),
              ],
            ),
          ),
          SectionLabel(t('start_here', lang)),
          for (final section in spec.sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  title: Text(section.title(lang)),
                  subtitle: Text(
                    section.subtitle(lang).isEmpty
                        ? '${lat(section.items.length)} ${t('entries', lang)}'
                        : section.subtitle(lang),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SectionPage(section: section, state: state),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            t('offline_note', lang),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _RedFlagPage extends StatelessWidget {
  const _RedFlagPage({required this.lang});
  final String lang;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('red_flags', lang))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final item in spec.redFlags)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title(lang),
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(item.body(lang), style: const TextStyle(height: 1.5)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
