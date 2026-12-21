import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/digits.dart';
import '../../core/state/app_state.dart';
import '../../data/app_spec.dart';

/// A searchable food list: one row per food, its FODMAP group, and the portion
/// note that makes it useful in a kitchen. Built for a phone held in one hand
/// at a shop shelf, so search sits at the top and nothing else competes.
class FoodsPage extends StatefulWidget {
  const FoodsPage({super.key, required this.state});

  final AppState state;

  @override
  State<FoodsPage> createState() => _FoodsPageState();
}

class _FoodsPageState extends State<FoodsPage> {
  String _query = '';
  String _group = 'all';

  /// The group names are the reintroduction board's names, so the same group
  /// is called the same thing on both screens. GOS keeps its acronym because
  /// Arabic has no word for it; the rest are named.
  static const _groupLabels = <String, List<String>>{
    'fructans': ['Fructans', 'فركتان'],
    'gos': ['GOS', 'غالاكتو'],
    'lactose': ['Lactose', 'لاكتوز'],
    'fructose': ['Excess fructose', 'فركتوز زائد'],
    'sorbitol': ['Sorbitol', 'سوربيتول'],
    'mannitol': ['Mannitol', 'مانيتول'],
    'free': ['Low FODMAP', 'منخفض'],
  };

  /// A letter per group, so the badge reads without relying on colour.
  static const _marks = <String, String>{
    'fructans': 'F',
    'gos': 'G',
    'lactose': 'L',
    'fructose': 'Fr',
    'sorbitol': 'S',
    'mannitol': 'M',
    'free': 'OK',
  };

  Color _tone(String group, ColorScheme scheme) {
    switch (group) {
      case 'free':
        return const Color(0xFF1B7F5A);
      case 'lactose':
        return const Color(0xFF7A5C9E);
      case 'fructose':
        return const Color(0xFF9A6B12);
      case 'sorbitol':
        return const Color(0xFF2C6E9B);
      case 'mannitol':
        return const Color(0xFF6B4E9B);
      default:
        return scheme.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.lang;
    final scheme = Theme.of(context).colorScheme;
    final query = _query.trim().toLowerCase();
    final foods = spec.foods.where((food) {
      final matchesGroup = _group == 'all' || food.group == _group;
      final matchesQuery =
          query.isEmpty ||
          food.nameEn.toLowerCase().contains(query) ||
          food.nameAr.contains(query) ||
          food.noteEn.toLowerCase().contains(query);
      return matchesGroup && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(spec.foodTitle(lang), maxLines: 2, overflow: TextOverflow.ellipsis)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: lang == 'ar' ? 'ابحث عن طعام' : 'Search a food',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(lang == 'ar' ? 'الكل' : 'All'),
                    selected: _group == 'all',
                    onSelected: (_) => setState(() => _group = 'all'),
                  ),
                ),
                for (final entry in _groupLabels.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(
                        lang == 'ar' ? entry.value[1] : entry.value[0],
                      ),
                      selected: _group == entry.key,
                      onSelected: (_) => setState(() => _group = entry.key),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang == 'ar'
                      ? '${lat(spec.foods.length)} طعاماً: ست مجموعات فودماب وقائمة منخفضة'
                      : '${lat(spec.foods.length)} foods: six FODMAP groups and the low-FODMAP list',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                // The groups are named with their counts instead of drawn as
                // slices. A pie of six slices invites a comparison of areas
                // that nobody can make, and nothing on the screen said which
                // slice was which. This also decodes the letter on each row's
                // badge: F is Fructans, and here is how many foods that is.
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    for (final entry in _groupLabels.entries)
                      _GroupKey(
                        mark: _marks[entry.key] ?? '?',
                        label: lang == 'ar' ? entry.value[1] : entry.value[0],
                        count: spec.foods
                            .where((f) => f.group == entry.key)
                            .length,
                        tone: _tone(entry.key, scheme),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: foods.isEmpty
                ? Center(
                    child: Text(
                      lang == 'ar'
                          ? 'لا نتيجة. جرّب كلمة أخرى.'
                          : 'Nothing found. Try another word.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    itemCount: foods.length + 1,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        // Why most rows carry no amount. A number the app made
                        // up would be worse than an empty space, and saying so
                        // is more useful than leaving the gap unexplained. It
                        // lives in the list, not the header: in the header it
                        // pushed the column past the screen at 320 dp.
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            lang == 'ar'
                                ? 'حيث لا يذكر المصدر مقداراً لا يعرض التطبيق رقماً من عنده: المقدار المعروض يأتي من ورقة هيئة الصحة البريطانية المذكورة تحت كل طعام.'
                                : 'Where the source gives no amount the row shows none: the app does not invent a number. Every amount comes from an NHS sheet named under that food.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        );
                      }
                      final food = foods[index - 1];
                      final tone = _tone(food.group, scheme);
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 6),
                        leading: Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tone,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _marks[food.group] ?? '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        // The name is the title on its own: a chip wedged
                        // into it split "Spring onion, green part" across
                        // three lines with the amount in the middle.
                        title: Text(
                          food.name(lang),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (food.hasPortion)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 4,
                                  bottom: 2,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(6),
                                    color: tone.withValues(alpha: 0.14),
                                  ),
                                  child: Text(
                                    food.portion(lang),
                                    style: TextStyle(
                                      color: tone,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            Text(food.note(lang)),
                            if (food.hasPortion && food.sourceName.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: InkWell(
                                  onTap: food.sourceUrl.isEmpty
                                      ? null
                                      : () => launchUrl(
                                          Uri.parse(food.sourceUrl),
                                        ),
                                  child: Text(
                                    lang == 'ar'
                                        ? 'المقدار من: ${food.source(lang)}'
                                        : 'Amount from: ${food.source(lang)}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          fontSize: 11,
                                          decoration: TextDecoration.underline,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        trailing: Text(
                          lang == 'ar'
                              ? (_groupLabels[food.group]?[1] ?? '')
                              : (_groupLabels[food.group]?[0] ?? ''),
                          style: TextStyle(color: tone, fontSize: 12),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// One entry of the group key: the same letter and colour the rows carry, the
/// group's name, and how many foods the app holds for it.
class _GroupKey extends StatelessWidget {
  const _GroupKey({
    required this.mark,
    required this.label,
    required this.count,
    required this.tone,
  });

  final String mark;
  final String label;
  final int count;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    // Bounded, because the label has to be able to shrink: at 320 dp with the
    // system text at 1.3 a min-size Row ran 12 px past the edge.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 190),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              mark,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(width: 3),
          Text(
            lat(count),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontWeight: FontWeight.w700, color: tone),
          ),
        ],
      ),
    );
  }
}
