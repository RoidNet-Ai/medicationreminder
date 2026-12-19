import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/monetize/ad_banner.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_spec.dart';
import '../about/about_page.dart';
import '../foods/foods_page.dart';
import '../guide/guide_page.dart';
import '../log/log_page.dart';
import '../program/program_page.dart';
import '../report/report_page.dart';
import '../settings/settings_page.dart';
import '../medicines/medicine_store.dart';
import '../medicines/medicines_page.dart';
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
      // The one banner in the app: pinned under the content, outside the
      // scroll, and zero height until an ad actually loads, so it never
      // reserves a grey box or shifts the screen.
      bottomNavigationBar: const AdBanner(),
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
          if (spec.weeks.isNotEmpty) ...[
            const SizedBox(height: 4),
            _WeekCard(state: state),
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
                        // "6 / 27" reorders to "27 / 6" in a right-to-left
                        // line, so Arabic gets a word instead of a slash.
                        // The count names its unit: "9 / 36" alone leaves the
                        // reader to work out what is being counted.
                        Pill(lang == 'ar'
                            ? '${lat(done)} من ${lat(total)} ${t('steps_word', lang)}'
                            : '${lat(done)} / ${lat(total)} ${t('steps_word', lang)}'),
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
                if (spec.hasMedicines)
                  ListTile(
                    leading: const Icon(Icons.medication_outlined),
                    title: Text(lang == 'ar' ? 'أدويتي وقواعدها' : 'My medicines and their rules'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final store = MedicineStore();
                      await store.load();
                      if (!context.mounted) return;
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MedicinesPage(
                            store: store,
                            arabic: lang == 'ar',
                          ),
                        ),
                      );
                    },
                  ),
                if (spec.foods.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.local_dining_outlined),
                    title: Text(spec.foodTitle(lang)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => FoodsPage(state: state)),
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


/// Which week of the programme the person is in, worked out from a start date,
/// and the next step of that week. The programme page is the reference; this
/// card is the only thing most days need.
class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final start = state.dateFlag('programme_start');
    final scheme = Theme.of(context).colorScheme;
    if (start == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(lang == 'ar' ? 'أي أسبوع أنت فيه؟' : 'Which week are you in?',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                lang == 'ar'
                    ? 'حدد تاريخ البداية ليعرض التطبيق خطوة اليوم بدل أن تعد الأسابيع بنفسك.'
                    : "Set the start date and the app shows today's step instead of asking you to count weeks.",
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonal(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now().subtract(const Duration(days: 400)),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      await state.setDateFlag('programme_start', picked);
                    }
                  },
                  child: Text(t('pick_date', lang)),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final days = DateTime.now().difference(start).inDays;
    final weekIndex = (days ~/ 7).clamp(0, spec.weeks.length - 1);
    final week = spec.weeks[weekIndex];
    var nextIndex = 0;
    for (var i = 0; i < week.steps.length; i++) {
      if (!state.isStepDone('w${weekIndex}s$i')) {
        nextIndex = i;
        break;
      }
    }
    var allDone = true;
    for (var i = 0; i < week.steps.length; i++) {
      if (!state.isStepDone('w${weekIndex}s$i')) allDone = false;
    }
    return Card(
      color: scheme.secondaryContainer.withValues(alpha: 0.4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${lang == 'ar' ? 'الأسبوع' : 'Week'} ${lat(weekIndex + 1)} · ${week.title(lang)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Pill('${lat(days + 1)} ${lang == 'ar' ? 'يوم' : 'days'}'),
              ],
            ),
            const SizedBox(height: 6),
            if (allDone)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  lang == 'ar'
                      ? 'أنجزت خطوات هذا الأسبوع. الأسبوع القادم يبدأ وحده.'
                      : "This week's steps are done. The next week starts on its own.",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: false,
                onChanged: (_) => state.toggleStep('w${weekIndex}s$nextIndex'),
                title: Text(week.steps[nextIndex].title(lang)),
                subtitle: Text(lang == 'ar' ? 'خطوة اليوم' : "Today's step"),
              ),
          ],
        ),
      ),
    );
  }
}
