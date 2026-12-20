import 'package:material_ui/material_ui.dart';

import '../../data/app_spec.dart';
import '../../spec.dart';
import '../l10n/digits.dart';
import '../l10n/strings.dart';
import '../state/app_state.dart';

/// The record as a table: one row per day, one column per measure, the note
/// under its own row, and the average on the last line.
///
/// This widget is app-agnostic on purpose. It reads the app's own log fields,
/// and an app that wants shorter column headings passes them in through
/// [shortLabels] rather than this file learning about that app's fields. If a
/// future app needs a variation inside this widget, the widget is wrong - the
/// answer is a parameter, not a special case.
class RecordTable extends StatelessWidget {
  const RecordTable({
    super.key,
    required this.entries,
    required this.lang,
    this.shortLabels = const {},
    this.columns = const [],
    this.textColumnWidth = 110,
  });

  final List<LogEntry> entries;
  final String lang;

  /// The fields that become columns, in this order, by field key. Empty means
  /// every measure: a free-text field is a note, not a column, unless the app
  /// names it here - a medicine name is the first thing a doctor reads, and it
  /// belongs in the row, not in prose under it.
  final List<String> columns;

  /// The width a text column is held to. The value wraps inside it instead of
  /// widening the table or being cut: an ellipsis that hides the difference
  /// between metformin and metronidazole is a lie on a clinical sheet.
  final double textColumnWidth;

  /// Column headings shorter than the log form's labels, keyed by field key:
  /// `{'sleep': ['Sleep', 'النوم']}`. A field with no entry here uses its label.
  final Map<String, List<String>> shortLabels;

  String heading(LogField field) {
    final pair = shortLabels[field.key];
    if (pair == null) return field.label(lang);
    return lang == 'ar' ? pair[1] : pair[0];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final columns = recordColumns();
    final headerStyle =
        theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700);
    final cellStyle = theme.textTheme.bodySmall ?? const TextStyle();

    // Column widths are measured from the strings they hold, not guessed in
    // pixels: a fixed width that fits "Sleep" in one font breaks it into "Slee"
    // and "p" in another, and a text scaler does the same to any hard number.
    final dateCells = <String>[
      lang == 'ar' ? 'التاريخ' : 'Date',
      for (final entry in entries) shortDate(entry.date, lang),
      t('average', lang),
    ];
    final dateWidth = _widthOf(context, dateCells, headerStyle, cellStyle);
    final cells = <LogField, List<String>>{
      for (final field in columns)
        field: <String>[
          heading(field),
          for (final entry in entries)
            recordValue(field, entry.values[field.key], lang),
          _average(field),
        ],
    };
    final widths = <LogField, double>{
      for (final field in columns)
        field: _widthOf(
          context,
          cells[field]!,
          headerStyle,
          cellStyle,
          cap: field.kind == FieldKind.text ? textColumnWidth : null,
        ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The width the card has, for the note under a row: a note is a
            // sentence, not a column, and inside the scroller it would run one
            // line wide and be cut at the card's edge.
            LayoutBuilder(builder: (context, constraints) {
              final noteWidth = constraints.maxWidth;
              return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cell(context, dateCells.first,
                          width: dateWidth, style: headerStyle),
                      for (final field in columns)
                        _cell(context, cells[field]!.first,
                            width: widths[field]!, style: headerStyle),
                    ],
                  ),
                  Divider(height: 12, color: scheme.outlineVariant),
                  for (var i = 0; i < entries.length; i++) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _cell(context, dateCells[i + 1],
                            width: dateWidth, style: cellStyle),
                        for (final field in columns)
                          _cell(context, cells[field]![i + 1],
                              width: widths[field]!,
                              style: cellStyle,
                              wrap: field.kind == FieldKind.text),
                      ],
                    ),
                    if (entries[i].note.trim().isNotEmpty)
                      Padding(
                        // A note under a date column with nothing tying it to
                        // the row above reads as a stray value, and in Arabic it
                        // lands directly under the date. The rule down the edge
                        // and the label say which row it belongs to.
                        padding: const EdgeInsetsDirectional.only(
                            start: 8, top: 2, bottom: 4),
                        child: Container(
                          width: noteWidth - 16,
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                width: 2,
                                color: scheme.outlineVariant,
                              ),
                            ),
                          ),
                          child: Text(
                            '${t('notes', lang)}: ${entries[i].note.trim()}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ),
                    Divider(
                      height: 10,
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cell(context, dateCells.last,
                          width: dateWidth, style: headerStyle),
                      for (final field in columns)
                        _cell(context, cells[field]!.last,
                            width: widths[field]!, style: headerStyle),
                    ],
                  ),
                ],
              ),
              );
            }),
            // Outside the scroller, so it wraps to the card rather than running
            // off the end of the table.
            if (columns.any((field) => field.kind == FieldKind.scale)) ...[
              const SizedBox(height: 6),
              Text(_scaleNote(columns), style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  /// The columns a record table carries: every logged measure except free text,
  /// which has no width of its own and belongs in the note under its row.
  List<LogField> recordColumns() {
    if (columns.isEmpty) {
      return spec.logFields
          .where((field) => field.kind != FieldKind.text)
          .toList();
    }
    return [
      for (final key in columns)
        for (final field in spec.logFields)
          if (field.key == key) field,
    ];
  }

  double _widthOf(
    BuildContext context,
    List<String> texts,
    TextStyle? headerStyle,
    TextStyle cellStyle, {
    double? cap,
  }) {
    var widest = 0.0;
    for (var i = 0; i < texts.length; i++) {
      final style = (i == 0 || i == texts.length - 1) ? headerStyle : cellStyle;
      final painter = TextPainter(
        text: TextSpan(text: texts[i], style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
    }
    final width = widest.ceilToDouble() + 5;
    if (cap == null || width <= cap) return width;
    // A cap may not split a word. "Metronidazol / e 400 mg" is a drug name a
    // doctor has to reassemble, which is the same class of error as an
    // ellipsis: the column gives way to the longest word it must hold.
    var word = 0.0;
    for (final text in texts) {
      for (final part in text.split(RegExp(r'\s+'))) {
        final painter = TextPainter(
          text: TextSpan(text: part, style: cellStyle),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        if (painter.width > word) word = painter.width;
      }
    }
    final needed = word.ceilToDouble() + 5;
    return needed > cap ? needed : cap;
  }

  /// The mean of the numbers logged for a column, or nothing where the column
  /// is a choice: an average of "none" would be a number that means nothing.
  String _average(LogField field) {
    if (field.kind == FieldKind.choice || field.kind == FieldKind.text) {
      return '';
    }
    final numbers = entries
        .map((entry) => entry.values[field.key])
        .whereType<num>()
        .map((value) => value.toDouble())
        .toList();
    if (numbers.isEmpty) return '';
    final mean = numbers.reduce((a, b) => a + b) / numbers.length;
    final rounded = (mean * 10).round() / 10;
    final text = rounded == rounded.roundToDouble()
        ? lat(rounded.toInt())
        : lat(rounded);
    // A mean over two rows printed beside a mean over five is the same defect
    // as "3 of 4" with an uncounted four: the number has a denominator and the
    // sheet does not say it. The count rides with the number, and a full column
    // stays clean.
    if (numbers.length >= entries.length) return text;
    return ltrRun('$text (${lat(numbers.length)})');
  }

  /// The sentence under the table names the columns it is about.
  ///
  /// "Scales run from 0 to 10" beside a column of degrees was one sentence
  /// covering two kinds of number, and a knee bend of 95 is not a scale. The
  /// columns that are scales are named, and the rest carry their unit in the
  /// heading.
  String _scaleNote(List<LogField> columns) {
    final scaled =
        columns.where((field) => field.kind == FieldKind.scale).toList();
    if (scaled.isEmpty) return '';
    final top = scaled.map((field) => field.max).reduce((a, b) => a > b ? a : b);
    final names = [
      for (final field in scaled) heading(field).replaceAll('\n', ' '),
    ];
    final last = names.removeLast();
    final list = names.isEmpty
        ? last
        : '${names.join(lang == 'ar' ? '، ' : ', ')}${lang == 'ar' ? ' و' : ' and '}$last';
    return lang == 'ar'
        ? '$list من ${lat(0)} إلى ${lat(top)}'
        : '$list: ${lat(0)} to ${lat(top)}';
  }

  Widget _cell(
    BuildContext context,
    String text, {
    required double width,
    required TextStyle? style,
    bool wrap = false,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsetsDirectional.only(end: 5),
      child: Text(text, style: style, softWrap: wrap),
    );
  }
}

/// A stored value as it should read: numbers in Latin digits, a choice in the
/// language the person is reading, anything else as written.
String recordValue(LogField field, Object? value, String lang) {
  if (value == null) return '';
  final text = '$value';
  if (text.trim().isEmpty) return '';
  if (value is num) return lat(value);
  for (final choice in field.choices) {
    if (choice.value == text) return choice.label(lang);
  }
  return text;
}

/// The same table as text, for pasting into a message. Columns are padded so it
/// stays a table wherever it is pasted.
List<String> recordTableLines(
  List<LogEntry> entries,
  String lang, {
  Map<String, List<String>> shortLabels = const {},
  List<String> columns = const [],
}) {
  String heading(LogField field) {
    final pair = shortLabels[field.key];
    final label =
        pair == null ? field.label(lang) : (lang == 'ar' ? pair[1] : pair[0]);
    // A heading may be given on two lines to keep a wide table on a phone; the
    // pasted text is one line per row, so the break becomes a space.
    return label.replaceAll('\n', ' ');
  }

  final fields = columns.isEmpty
      ? spec.logFields.where((field) => field.kind != FieldKind.text).toList()
      : [
          for (final key in columns)
            for (final field in spec.logFields)
              if (field.key == key) field,
        ];
  final headers = <String>[
    lang == 'ar' ? 'التاريخ' : 'Date',
    for (final field in fields) heading(field),
  ];
  final rows = <List<String>>[
    for (final entry in entries)
      <String>[
        shortDate(entry.date, lang),
        for (final field in fields)
          recordValue(field, entry.values[field.key], lang),
      ],
  ];
  final widths = <int>[
    for (var i = 0; i < headers.length; i++)
      [headers[i].length, ...rows.map((row) => row[i].length)]
          .reduce((a, b) => a > b ? a : b),
  ];
  String pad(List<String> cells) {
    final buffer = StringBuffer();
    for (var i = 0; i < cells.length; i++) {
      buffer.write(cells[i]);
      if (i < cells.length - 1) {
        buffer.write(' ' * (widths[i] - cells[i].length + 2));
      }
    }
    return buffer.toString();
  }

  final lines = <String>[
    pad(headers),
    pad([for (final width in widths) '-' * width]),
  ];
  for (var i = 0; i < rows.length; i++) {
    lines.add(pad(rows[i]));
    final note = entries[i].note.trim();
    if (note.isNotEmpty) {
      lines.add('  ${t('notes', lang)}: $note');
    }
  }
  return lines;
}
