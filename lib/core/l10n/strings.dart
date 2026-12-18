
/// UI chrome strings. Content lives in data/content.dart; this file only holds
/// the labels the screens share. Every key must exist in both languages, and
/// the content test enforces that.
const Map<String, Map<String, String>> uiStrings = {
  'app_language': {'en': 'Language', 'ar': 'اللغة'},
  'english': {'en': 'English', 'ar': 'الإنجليزية'},
  'arabic': {'en': 'Arabic', 'ar': 'العربية'},
  'home': {'en': 'Home', 'ar': 'الرئيسية'},
  'today': {'en': 'Today', 'ar': 'اليوم'},
  'programme': {'en': 'Programme', 'ar': 'البرنامج'},
  'log': {'en': 'Log', 'ar': 'السجل'},
  'guide': {'en': 'Guide', 'ar': 'الدليل'},
  'settings': {'en': 'Settings', 'ar': 'الإعدادات'},
  'about': {'en': 'About and sources', 'ar': 'عن التطبيق والمصادر'},
  'sources': {'en': 'Sources', 'ar': 'المصادر'},
  'disclaimer': {'en': 'Important', 'ar': 'تنبيه مهم'},
  'start_here': {'en': 'Start here', 'ar': 'ابدأ من هنا'},
  'your_progress': {'en': 'Your progress', 'ar': 'تقدمك'},
  'example_title': {'en': 'This is an example', 'ar': 'هذا مثال'},
  'example_body': {
    'en': 'The screen is showing sample entries so you can see how it works. They are not your records and nothing was saved.',
    'ar': 'الشاشة تعرض مدخلات تجريبية لترى كيف تعمل. ليست سجلاتك ولم يُحفظ منها شيء.',
  },
  'example_clear': {'en': 'Clear the example', 'ar': 'امسح المثال'},
  'week_n': {'en': 'Week', 'ar': 'الأسبوع'},
  'day_n': {'en': 'Day', 'ar': 'اليوم'},
  'mark_done': {'en': 'Mark done', 'ar': 'تم'},
  'done': {'en': 'Done', 'ar': 'منجز'},
  'not_started': {'en': 'Not started', 'ar': 'لم يبدأ'},
  'add_entry': {'en': 'Add entry', 'ar': 'أضف تسجيلة'},
  'save': {'en': 'Save', 'ar': 'حفظ'},
  'cancel': {'en': 'Cancel', 'ar': 'إلغاء'},
  'delete': {'en': 'Delete', 'ar': 'حذف'},
  'history': {'en': 'History', 'ar': 'السجل'},
  'no_entries': {'en': 'Nothing recorded yet.', 'ar': 'لا توجد تسجيلات بعد.'},
  'stats': {'en': 'Summary', 'ar': 'الملخص'},
  'share_report': {'en': 'Share summary', 'ar': 'شارك الملخص'},
  'reset': {'en': 'Reset all data', 'ar': 'حذف كل البيانات'},
  'reset_confirm': {
    'en': 'Delete every entry and all progress on this device?',
    'ar': 'حذف كل التسجيلات والتقدم على هذا الجهاز؟'
  },
  'reset_done': {'en': 'All data deleted.', 'ar': 'تم حذف كل البيانات.'},
  'offline_note': {
    'en': 'Works offline. No account, no cloud, nothing leaves your phone.',
    'ar': 'يعمل دون إنترنت. بلا حساب وبلا سحابة، ولا شيء يخرج من هاتفك.'
  },
  'open_source': {'en': 'Open source', 'ar': 'افتح المصدر'},
  'entries': {'en': 'entries', 'ar': 'تسجيلات'},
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
  'red_flags': {'en': 'When to get help now', 'ar': 'متى تطلب المساعدة فوراً'},
  'quick_actions': {'en': 'Quick actions', 'ar': 'إجراءات سريعة'},
  'week_of': {'en': 'Week of', 'ar': 'أسبوع'},
  'streak': {'en': 'Days recorded', 'ar': 'أيام مسجلة'},
  'contact': {'en': 'Contact the developer', 'ar': 'تواصل مع المطور'},
  'understood': {'en': 'I understand', 'ar': 'فهمت'},
  'average': {'en': 'average', 'ar': 'المتوسط'},

};

String t(String key, String lang) {
  final row = uiStrings[key];
  if (row == null) return key;
  return row[lang] ?? row['en'] ?? key;
}
