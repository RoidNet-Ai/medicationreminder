/// Arabic counts agree with the number, and the rule is not the English one:
/// 1 takes the singular, 2 the dual, 3 to 10 the plural, 11 to 99 the singular
/// accusative, and 100 and above the singular again. A screen that writes
/// "3 يوم" reads as a machine translation to a native speaker, so counts are
/// built here rather than by string concatenation.
library;

String arCount(
  int n, {
  required String one,
  required String two,
  required String few,
  required String many,
}) {
  final count = n.abs();
  if (count == 1) return one;
  if (count == 2) return two;
  if (count >= 3 && count <= 10) return '${_digits(count)} $few';
  if (count >= 11 && count <= 99) return '${_digits(count)} $many';
  return '${_digits(count)} $many';
}

/// A count with its unit in either language, so a screen never has to decide
/// which rule applies.
String countWithUnit(
  int n,
  String lang, {
  required String one,
  required String two,
  required String few,
  required String many,
  required String singular,
  required String plural,
}) {
  if (lang == 'ar') {
    return arCount(n, one: one, two: two, few: few, many: many);
  }
  return '${_digits(n)} ${n.abs() == 1 ? singular : plural}';
}

/// The noun alone, for a phrase that already carries its own number and
/// preposition: "9 من 36 خطوة". After من the dual is genitive, so the caller
/// passes خطوتين rather than خطوتان.
String arUnit(
  int n, {
  required String one,
  required String two,
  required String few,
  required String many,
}) {
  final count = n.abs();
  if (count == 1) return one;
  if (count == 2) return two;
  if (count >= 3 && count <= 10) return few;
  return many;
}

String _digits(int n) => n.toString();

/// Arabic ordinals for weeks and steps: الأسبوع الثالث, not الأسبوع 3. A number
/// dropped into an Arabic phrase reads as a placeholder, and the weeks are the
/// spine of every programme in these apps.
String arOrdinal(int n) {
  const words = [
    'الأول',
    'الثاني',
    'الثالث',
    'الرابع',
    'الخامس',
    'السادس',
    'السابع',
    'الثامن',
    'التاسع',
    'العاشر',
    'الحادي عشر',
    'الثاني عشر',
  ];
  if (n >= 1 && n <= words.length) return words[n - 1];
  return arCount(n, one: 'واحد', two: 'اثنان', few: 'أيام', many: 'يومًا');
}
