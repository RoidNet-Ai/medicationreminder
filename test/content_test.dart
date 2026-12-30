import 'package:flutter_test/flutter_test.dart';
import 'package:medicationreminder/data/app_spec.dart';

void main() {
  test('content is substantial in both languages', () {
    expect(spec.sections.length, greaterThanOrEqualTo(3));
    expect(spec.itemCount, greaterThanOrEqualTo(9));
    for (final section in spec.sections) {
      expect(section.items.length, greaterThanOrEqualTo(3),
          reason: 'section ${section.id} is thin');
      expect(section.titleEn.trim(), isNotEmpty);
      expect(section.titleAr.trim(), isNotEmpty);
      for (final item in section.items) {
        expect(item.titleEn.trim(), isNotEmpty);
        expect(item.titleAr.trim(), isNotEmpty);
        expect(item.bodyEn.trim().length, greaterThan(60),
            reason: '${item.titleEn} English body is too short');
        expect(item.bodyAr.trim().length, greaterThan(40),
            reason: '${item.titleAr} Arabic body is too short');
        expect(RegExp(r'[\u0600-\u06FF]').hasMatch(item.titleAr), isTrue,
            reason: '${item.titleEn} Arabic title is not Arabic');
      }
    }
  });

  test('the food library is real when present', () {
    if (spec.foods.isEmpty) return;
    expect(spec.foods.length, greaterThanOrEqualTo(60));
    const groups = {'fructans', 'gos', 'lactose', 'fructose', 'sorbitol', 'mannitol', 'free'};
    for (final food in spec.foods) {
      expect(groups.contains(food.group), isTrue,
          reason: '${food.nameEn} has an unknown group ${food.group}');
      expect(food.nameEn.trim(), isNotEmpty);
      expect(food.nameAr.trim(), isNotEmpty);
      expect(RegExp(r'[؀-ۿ]').hasMatch(food.nameAr), isTrue,
          reason: '${food.nameEn} Arabic name is not Arabic');
      expect(food.noteEn.trim().length, greaterThan(20),
          reason: '${food.nameEn} has no usable portion note');
      expect(food.noteAr.trim().length, greaterThan(15),
          reason: '${food.nameEn} has no usable Arabic note');
    }
  });

  test('the programme is a real multi-week plan when present', () {
    if (spec.weeks.isEmpty) return;
    expect(spec.weeks.length, greaterThanOrEqualTo(8));
    for (final week in spec.weeks) {
      expect(week.steps.length, greaterThanOrEqualTo(3));
      for (final step in week.steps) {
        expect(step.titleEn.trim(), isNotEmpty);
        expect(step.titleAr.trim(), isNotEmpty);
      }
    }
  });

  test('the log records something and the report has a shape', () {
    if (spec.logFields.isEmpty) return;
    expect(spec.logFields.length, greaterThanOrEqualTo(2));
    for (final field in spec.logFields) {
      expect(field.labelEn.trim(), isNotEmpty);
      expect(field.labelAr.trim(), isNotEmpty);
      if (field.kind.name == 'choice') {
        expect(field.choices.length, greaterThanOrEqualTo(2));
      }
    }
  });

  test('reminder-only disclaimer, no medical advice content', () {
    expect(spec.disclaimerEn, contains('not a medical device'));
    expect(spec.disclaimerAr, contains('ليس جهازًا طبيًا'));
    expect(spec.redFlags, isEmpty);
    final all = spec.sections
        .expand((s) => s.items)
        .map((i) => '${i.titleEn} ${i.bodyEn} ${i.titleAr} ${i.bodyAr}')
        .join(' ')
        .toLowerCase();
    for (final banned in [
      'stop the medicine',
      'never double',
      'half-way rule',
      'أوقف الدواء',
      'لا تضاعف',
    ]) {
      expect(all.contains(banned), isFalse, reason: banned);
    }
  });

  test('no Arabic-Indic digits in content', () {
    final digits = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');
    for (final section in spec.sections) {
      for (final item in section.items) {
        expect(digits.hasMatch(item.bodyAr), isFalse, reason: item.titleEn);
      }
    }
  });
}
