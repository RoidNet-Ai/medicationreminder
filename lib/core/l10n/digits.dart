/// Latin digits everywhere. The owner rules forbid Arabic-Indic digits in the
/// UI, so numbers are formatted with this helper rather than a locale-aware
/// NumberFormat.
String lat(Object value) {
  final raw = value.toString();
  const arabic = '\u0660\u0661\u0662\u0663\u0664\u0665\u0666\u0667\u0668\u0669';
  final buffer = StringBuffer();
  for (final unit in raw.runes) {
    final ch = String.fromCharCode(unit);
    final index = arabic.indexOf(ch);
    buffer.write(index >= 0 ? index.toString() : ch);
  }
  return buffer.toString();
}

String latDate(DateTime date) =>
    '${lat(date.year)}-${lat(date.month.toString().padLeft(2, '0'))}-${lat(date.day.toString().padLeft(2, '0'))}';
