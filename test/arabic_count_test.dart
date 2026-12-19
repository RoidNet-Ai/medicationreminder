import 'package:flutter_test/flutter_test.dart';
import 'package:medicationreminder/core/l10n/arabic.dart';

void main() {
  test('Arabic counts agree with the number', () {
    String day(int n) => countWithUnit(
          n,
          'ar',
          one: 'يوم واحد',
          two: 'يومان',
          few: 'أيام',
          many: 'يومًا',
          singular: 'day',
          plural: 'days',
        );
    expect(day(1), 'يوم واحد');
    expect(day(2), 'يومان');
    expect(day(3), '3 أيام');
    expect(day(10), '10 أيام');
    expect(day(11), '11 يومًا');
    expect(day(14), '14 يومًا');
    expect(day(99), '99 يومًا');
    expect(day(100), '100 يومًا');
  });

  test('Arabic ordinals are words, not digits', () {
    expect(arOrdinal(1), 'الأول');
    expect(arOrdinal(3), 'الثالث');
    expect(arOrdinal(10), 'العاشر');
    expect(arOrdinal(12), 'الثاني عشر');
  });

  test('English counts only need a singular and a plural', () {
    String day(int n) => countWithUnit(
          n,
          'en',
          one: 'يوم واحد',
          two: 'يومان',
          few: 'أيام',
          many: 'يومًا',
          singular: 'day',
          plural: 'days',
        );
    expect(day(1), '1 day');
    expect(day(2), '2 days');
    expect(day(11), '11 days');
  });
}
