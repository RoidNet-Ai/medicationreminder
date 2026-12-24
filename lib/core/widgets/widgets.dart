import 'package:material_ui/material_ui.dart';

import '../../spec.dart';
import '../l10n/arabic.dart';

/// What to call a source on screen. In Arabic an English source title would be
/// a sentence in another language in the middle of the page, so the Arabic
/// screens name the body in Arabic when it has a name there, and otherwise say
/// what it is and show the domain: the link stays checkable either way.
String sourceLabel(Source source, String lang) {
  if (lang != 'ar') return source.label;
  if (source.labelAr.isNotEmpty) return source.labelAr;
  final host = Uri.tryParse(source.url)?.host ?? '';
  return host.isEmpty ? 'مصدر رسمي' : 'مصدر رسمي · $host';
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone});
  final String text;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (tone ?? scheme.primary).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: tone ?? scheme.primary,
        ),
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value, this.label});
  final double value;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value.clamp(0, 1),
            minHeight: 8,
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}

/// The colour key for the day bars: taken, skipped, and the part with no
/// record. Without it the grey stretch on a bar is a colour the person has to
/// guess at, which is the same fault as an unlabelled number.
class DayLegend extends StatelessWidget {
  const DayLegend({super.key, required this.arabic});

  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodySmall;
    Widget chip(Color colour, String label) => Padding(
          padding: const EdgeInsets.only(right: 14, top: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: colour,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 5),
              Text(label, style: style),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 0),
      child: Wrap(
        children: [
          chip(scheme.primary, arabic ? 'مأخوذة' : 'taken'),
          chip(scheme.error, arabic ? 'متخطّاة' : 'skipped'),
          chip(scheme.surfaceContainerHighest, arabic ? 'بلا سجل' : 'no record'),
        ],
      ),
    );
  }
}

/// Doses a person logged that the app could not put on a time: the entry claimed
/// more doses than the day had left, or it sat too far from every dose to be
/// evidence for one. The count above it and the doses named below it would
/// otherwise look like they disagree, and the honest sentence is that they do
/// not - the app counted what was logged and still cannot say which dose it was.
class UnplacedDoses extends StatelessWidget {
  const UnplacedDoses({super.key, required this.count, required this.arabic});

  final int count;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        countWithUnit(
          count,
          arabic ? 'ar' : 'en',
          one: 'جرعة واحدة مسجّلة بدون وقت',
          two: 'جرعتان مسجّلتان بدون وقت',
          few: 'جرعات مسجّلة بدون وقت',
          many: 'جرعة مسجّلة بدون وقت',
          singular: 'dose logged with no time',
          plural: 'doses logged with no time',
        ),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class ItemCard extends StatefulWidget {
  const ItemCard({super.key, required this.item, required this.lang, this.index});
  final Item item;
  final String lang;
  final int? index;

  @override
  State<ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<ItemCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.title(widget.lang),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Icon(
                    _open ? Icons.expand_less : Icons.expand_more,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              if (_open) ...[
                const SizedBox(height: 10),
                Text(item.body(widget.lang), style: const TextStyle(height: 1.5)),
                if (item.source != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    sourceLabel(item.source!, widget.lang),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ),
    );
  }
}
