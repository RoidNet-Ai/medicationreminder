
import '../../data/app_spec.dart';

/// UI chrome strings. Content lives in data/content.dart; this file only holds
/// the labels the screens share. Every key must exist in both languages, and
/// the content test enforces that.
const Map<String, Map<String, String>> uiStrings = {
  'app_language': {'en': 'Language', 'ar': 'اللغة'},
  'english': {'en': 'English', 'ar': 'English'},
  'arabic': {'en': 'العربية', 'ar': 'العربية'},
  'home': {'en': 'Home', 'ar': 'الرئيسية'},
  'today': {'en': 'Today', 'ar': 'اليوم'},
  'programme': {'en': 'Program', 'ar': 'البرنامج'},
  'log': {'en': 'Log', 'ar': 'السجل'},
  'guide': {'en': 'Guide', 'ar': 'الدليل'},
  'settings': {'en': 'Settings', 'ar': 'الإعدادات'},
  'about': {'en': 'About the app', 'ar': 'عن التطبيق'},
  'sources': {'en': 'Sources', 'ar': 'المصادر'},
  'disclaimer': {'en': 'Important', 'ar': 'تنبيه مهم'},
  'start_here': {'en': 'Start here', 'ar': 'ابدأ من هنا'},

  'your_progress': {'en': 'Your progress', 'ar': 'تقدمك'},
  'example_title': {'en': 'This is an example', 'ar': 'هذا مثال'},
  'example_body': {
    'en': 'This is only an example. It is not your record, and nothing was saved.',
    'ar': 'هذا مثال فقط. ليس سجلك، ولم يُحفظ منه شيء.',
  },
  'example_clear': {'en': 'Clear the example', 'ar': 'امسح المثال'},
  'week_n': {'en': 'Week', 'ar': 'الأسبوع'},
  'day_n': {'en': 'Day', 'ar': 'اليوم'},
  'mark_done': {'en': 'Mark done', 'ar': 'تم'},
  'done': {'en': 'Done', 'ar': 'منجز'},
  'not_started': {'en': 'Not started', 'ar': 'لم يبدأ'},
  'add_entry': {'en': 'Add record', 'ar': 'أضف تسجيلًا'},
  'save': {'en': 'Save', 'ar': 'حفظ'},
  'cancel': {'en': 'Cancel', 'ar': 'إلغاء'},
  'delete': {'en': 'Delete', 'ar': 'حذف'},
  'history': {'en': 'History', 'ar': 'السجل'},
  'no_entries': {'en': 'Nothing recorded yet.', 'ar': 'لا يوجد تسجيل بعد.'},
  'stats': {'en': 'Summary', 'ar': 'الملخص'},
  'share_report': {'en': 'Share summary', 'ar': 'شارك الملخص'},
  'reset': {'en': 'Reset all data', 'ar': 'حذف كل البيانات'},
  'reset_confirm': {
    'en': 'Delete medicines, records and reminders on this phone?',
    'ar': 'حذف الأدوية والسجلات والتذكيرات من هذا الهاتف؟'
  },
  'reset_done': {'en': 'All data deleted.', 'ar': 'تم حذف كل البيانات.'},
  'offline_note': {
    'en': 'Works offline. No account. Your record stays on this phone.',
    'ar': 'يعمل دون إنترنت. بلا حساب. يبقى سجلك على هذا الهاتف.'
  },
  'open_source': {'en': 'Open source', 'ar': 'افتح المصدر'},
  'entries': {'en': 'records', 'ar': 'تسجيلات'},
  // A section's rows are list items, not logged records. The two are different
  // words in Arabic - تسجيلات for what the diary holds, عناصر for what a list
  // holds - and a guide section is the second.
  'items': {'en': 'items', 'ar': 'عناصر'},
  'completed': {'en': 'completed', 'ar': 'مكتمل'},
  'read_more': {'en': 'Read more', 'ar': 'اقرأ المزيد'},
  'read_less': {'en': 'Read less', 'ar': 'أقل'},
  'search': {'en': 'Search', 'ar': 'بحث'},
  'nothing_found': {'en': 'Nothing matches that search.', 'ar': 'لا نتائج مطابقة.'},
  'step': {'en': 'Step', 'ar': 'الخطوة'},
  'notes': {'en': 'Notes', 'ar': 'ملاحظات'},
  'optional': {'en': 'optional', 'ar': 'اختياري'},
  'required': {'en': 'required', 'ar': 'مطلوب'},
  'saved': {'en': 'Saved.', 'ar': 'تم الحفظ.'},
  'red_flags': {'en': 'Important', 'ar': 'تنبيه مهم'},
  'quick_actions': {'en': 'Shortcuts', 'ar': 'اختصارات'},
  'week_of': {'en': 'Week of', 'ar': 'أسبوع'},
  'streak': {'en': 'Day streak', 'ar': 'أيام متتالية'},
  'contact': {'en': 'Contact us', 'ar': 'تواصل معنا'},
  'understood': {'en': 'I understand', 'ar': 'فهمت'},
  'average': {'en': 'average', 'ar': 'المتوسط'},
  'steps_word': {'en': 'steps', 'ar': 'خطوة'},
  'pick_date': {'en': 'Set the start date', 'ar': 'حدد تاريخ البداية'},






  'of_word': {'en': 'of', 'ar': 'من'},
  'pro_title': {'en': 'Pro', 'ar': 'النسخة الكاملة'},
  'pro_body': {
    'en': 'No ads, no medicine limit, and more people.',
    'ar': 'بلا إعلانات، وبلا حد للأدوية، ولأشخاص أكثر.'
  },
  'pro_no_ads': {'en': 'No ads anywhere in the app', 'ar': 'بلا إعلانات في التطبيق'},
  'pro_sheet': {
    'en': 'The appointment sheet: your record on one page',
    'ar': 'ورقة الموعد: سجلك في صفحة واحدة'
  },
  'pro_open': {'en': 'See Pro', 'ar': 'اعرض النسخة الكاملة'},
  'pro_active': {'en': 'Pro is on', 'ar': 'النسخة الكاملة مفعّلة'},
  'pro_restore': {'en': 'Restore purchase', 'ar': 'استعادة الشراء'},
  'pro_unavailable': {
    'en': 'Buying is not available right now. The free app still works.',
    'ar': 'الشراء غير متاح الآن. التطبيق المجاني يعمل كالمعتاد.'
  },
  'pro_thanks': {'en': 'Pro is on. Thank you.', 'ar': 'تم تشغيل النسخة الكاملة. شكرًا لك.'},
  'not_now': {'en': 'Not now', 'ar': 'ليس الآن'},
  'sheet_title': {'en': 'Appointment sheet', 'ar': 'ورقة الموعد'},
  'sheet_tile_body': {
    'en': 'Your medicines and record on one page',
    'ar': 'أدويتك وسجلك في صفحة واحدة'
  },
  'sheet_prepared': {'en': 'Prepared', 'ar': 'أُعدّت في'},
  'sheet_medicines': {'en': 'Medicines', 'ar': 'الأدوية'},
  'sheet_record': {'en': 'Record', 'ar': 'السجل'},
  'sheet_ask': {'en': 'Notes for the appointment', 'ar': 'ملاحظات للموعد'},
  // The Arabic said the sheet's name again under the app bar that already
  // carries it: "ورقة الموعد" over "ورقة الموعد جزء من برو". The English reads
  // as a sentence because it has an article to lean on; Arabic does not, so
  // the name repeated verbatim. "هذه الورقة" points at it instead of naming it
  // a second time, and still says which sheet is meant.
  'sheet_locked_title': {
    'en': 'The appointment sheet is part of Pro',
    'ar': 'هذه الورقة ضمن النسخة الكاملة'
  },
  'sheet_locked_body': {
    'en': 'Your free record stays on this phone. Pro puts your medicines and doses on one clear page.',
    'ar': 'يبقى سجلك المجاني على هذا الهاتف. تضع النسخة الكاملة أدويتك وجرعاتك في صفحة واضحة واحدة.'
  },
  'ads_note': {
    'en': 'The free version shows ads. They are not personalised, and your medicines and record are not sent with them.',
    'ar': 'تعرض النسخة المجانية إعلانات غير مخصصة. لا تُرسل أدويتك أو سجلك معها.'
  },
};

/// The voice of the app comes from the spec, not from a startup call, so a
/// screen rendered in isolation (a capture, a test) cannot fall back to the
/// masculine chrome. An app that says ابدئي in a paragraph and ابدأ on the
/// button reads as two authors.
String t(String key, String lang) {
  if (lang == 'ar' && spec.feminine) {
    // The feminine twins live in the app's spec, not in the shared table: a
    // table every app carries should hold no register that only two of them use.
    final local = spec.strings['${key}_f'];
    if (local != null && local.length > 1 && local[1].isNotEmpty) return local[1];
    final gendered = uiStrings['${key}_f'];
    if (gendered != null) return gendered['ar'] ?? key;
  }
  final row = uiStrings[key];
  if (row == null) return key;
  return row[lang] ?? row['en'] ?? key;
}