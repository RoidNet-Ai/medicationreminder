import 'package:material_ui/material_ui.dart';
import 'package:clock/clock.dart';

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
import '../signature/signature_section.dart';
import '../trends/trends_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.state,
    this.openMedicines,
    this.openSound,
  });

  final AppState state;

  /// The screens this app has, opened by the app rather than imported here.
  ///
  /// A tile is layout; the page behind it is the app's. The kit's home page cannot
  /// import a screen the app does not have - Dart imports are not conditional, and
  /// the sound screen alone drags an audio dependency into every app that takes the
  /// home page, whether or not it plays anything. So the app opens its own screens,
  /// and a tile renders only when both its flag and its opener are there.
  final Future<void> Function(BuildContext)? openMedicines;
  final void Function(BuildContext)? openSound;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final done = state.displayDoneSteps;
    final total = spec.stepCount;
    return Scaffold(
      appBar: AppBar(
        title: Text(spec.name(lang), maxLines: 2, overflow: TextOverflow.ellipsis),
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
          if (spec.hasTrends) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.show_chart),
                title: Text(spec.trendTitleEn.isEmpty
                    ? (lang == 'ar' ? 'الاتجاه' : 'Trends')
                    : (lang == 'ar' ? spec.trendTitleAr : spec.trendTitleEn)),
                subtitle: Text(lang == 'ar'
                    ? 'آخر أسبوعين، وما كتبته في أيامك الأسوأ'
                    : 'The last fortnight, and what you noted on the worse days'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => TrendsPage(state: state)),
                ),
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
                        Flexible(
                          child: Pill(lang == 'ar'
                              ? '${lat(done)} من ${lat(total)} ${t('steps_word', lang)}'
                              : '${lat(done)} / ${lat(total)} ${t('steps_word', lang)}'),
                        ),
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
                  title: Text(t('guide', lang), maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => GuidePage(state: state)),
                  ),
                ),
                if (spec.hasMedicines && openMedicines != null)
                  ListTile(
                    leading: const Icon(Icons.medication_outlined),
                    title: Text(lang == 'ar'
                        ? 'أدويتي وقواعدها'
                        : 'My medicines and their rules'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openMedicines!(context),
                  ),
                if (spec.hasSound && openSound != null)
                  ListTile(
                    leading: const Icon(Icons.graphic_eq),
                    title: Text(lang == 'ar' ? 'أصوات' : 'Sounds', maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openSound!(context),
                  ),
                if (spec.foods.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.local_dining_outlined),
                    title: Text(spec.foodTitle(lang), maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => FoodsPage(state: state)),
                    ),
                  ),
                if (spec.logFields.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.edit_note_outlined),
                    title: Text(t('log', lang), maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => LogPage(state: state)),
                    ),
                  ),
                if (spec.logFields.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.summarize_outlined),
                    title: Text(spec.reportTitle(lang), maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ReportPage(state: state)),
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(t('about', lang), maxLines: 2, overflow: TextOverflow.ellipsis),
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
                  title: Text(section.title(lang), maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    section.subtitle(lang).isEmpty
                        ? '${lat(section.items.length)} ${t('items', lang)}'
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
      appBar: AppBar(title: Text(t('red_flags', lang), maxLines: 2, overflow: TextOverflow.ellipsis)),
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
                    ? 'حددي تاريخ البداية ليعرض التطبيق خطوة اليوم بدل أن تعد الأسابيع بنفسك.'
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
                      initialDate: clock.now(),
                      firstDate: clock.now().subtract(const Duration(days: 400)),
                      lastDate: clock.now(),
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
    final days = clock.now().difference(start).inDays;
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
                    _weekHeading(lang, weekIndex, week.title(lang)),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Flexible(
                  child: Pill('${lat(days + 1)} ${lang == 'ar' ? 'يوم' : 'days'}'),
                ),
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
                title: Text(week.steps[nextIndex].title(lang), maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(lang == 'ar' ? 'خطوة اليوم' : "Today's step", maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ),
    );
  }
}

/// The week card's heading. A spec that already titles its week "Week 2:
/// feeding rhythm" gets no second "Week 2 \u00b7" in front of it: the card read
/// "Week 2 \u00b7 Week 2: feeding rhythm", which nobody sees in the code and
/// everybody sees in a store frame.
String _weekHeading(String lang, int index, String title) {
  final label = lang == 'ar' ? '\u0627\u0644\u0623\u0633\u0628\u0648\u0639' : 'Week';
  final numbered = '$label ${lat(index + 1)}';
  if (title.startsWith(numbered)) return title;
  return '$numbered \u00b7 $title';
}
