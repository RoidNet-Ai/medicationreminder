import 'digits.dart';

/// An Arabic count of days, in the shape Arabic actually uses: the dual for
/// two, the spelled-out numbers for three to ten, and the digit with the
/// accusative from eleven up. "في 2 أيام" is not Arabic; "في يومين" is.
String arabicDayCount(int days) {
  if (days <= 0) return 'لا أيام';
  if (days == 1) return 'يوم واحد';
  if (days == 2) return 'يومين';
  const words = <String>[
    '',
    'واحد',
    'اثنان',
    'ثلاثة',
    'أربعة',
    'خمسة',
    'ستة',
    'سبعة',
    'ثمانية',
    'تسعة',
    'عشرة',
  ];
  if (days <= 10) return '${words[days]} أيام';
  return '${lat(days)} يوماً';
}

/// The same count for a phrase that already carries its own preposition, such
/// as "سُجّل في" or "مذكور في".
String arabicInDays(int days) => arabicDayCount(days);
