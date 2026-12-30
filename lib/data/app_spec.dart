import 'package:material_ui/material_ui.dart';

import '../spec.dart';

/// Reminder and record only. This file contains app-use guidance, never
/// diagnosis, treatment advice, or a dose decision.
const AppSpec spec = AppSpec(
  id: 'medicationreminder',
  packageId: 'com.roidnet.medicationreminder',
  nameEn: 'Medication Reminder: Pill Log',
  nameAr: 'منبه الدواء: سجل الجرعات',
  taglineEn: 'Never miss a dose time',
  taglineAr: 'لا تنسَ وقت جرعتك',
  seedColor: Color(0xFF147A66),
  introEn:
      'Add each medicine once. The app reminds you, and you tap Taken or Skipped. Your record stays on this phone.',
  introAr:
      'أضف كل دواء مرة واحدة. يذكّرك التطبيق، وتضغط «أخذتها» أو «تخطيتها». يبقى سجلك على هذا الهاتف.',
  hasSignature: true,
  hasMedicines: true,
  proHeadlineEn: 'No ads, no medicine limit, and more people.',
  proHeadlineAr: 'بلا إعلانات، وبلا حد للأدوية، ولأشخاص أكثر.',
  sheetIntroEn: 'Your medicines and the doses you recorded.',
  sheetIntroAr: 'أدويتك والجرعات التي سجلتها.',
  proBenefitsEn: [
    'No ads anywhere',
    'Unlimited medicines and people',
    'Appointment sheet on one page',
    'Full history, calendar and streak',
  ],
  proBenefitsAr: [
    'بلا إعلانات في التطبيق',
    'أدوية وأشخاص بلا حد',
    'ورقة موعد في صفحة واحدة',
    'السجل الكامل والتقويم والأيام المتتالية',
  ],
  signatureTitleEn: "Today's doses",
  signatureTitleAr: 'جرعات اليوم',
  reportTitleEn: 'Dose summary',
  reportTitleAr: 'ملخص الجرعات',
  sections: [
    Section(
      id: 'add',
      titleEn: 'Add a medicine',
      titleAr: 'إضافة دواء',
      subtitleEn: 'One question at a time',
      subtitleAr: 'سؤال واحد في كل صفحة',
      items: [
        Item(
          titleEn: 'Start with the name',
          titleAr: 'ابدأ بالاسم',
          bodyEn:
              'Write the name as it appears on the box. Add the strength if you want, such as 500 mg.',
          bodyAr:
              'اكتب الاسم كما هو على العلبة. أضف التركيز إن أردت، مثل 500 mg.',
        ),
        Item(
          titleEn: 'Choose the plan',
          titleAr: 'اختر الخطة',
          bodyEn:
              'Every day, chosen days, every few hours, or only when needed. Use the plan your doctor or pharmacist gave you.',
          bodyAr:
              'كل يوم، أو أيام محددة، أو كل بضع ساعات، أو عند الحاجة فقط. استخدم الخطة التي أعطاك إياها الطبيب أو الصيدلي.',
        ),
        Item(
          titleEn: 'Edit or delete any time',
          titleAr: 'عدّل أو احذف في أي وقت',
          bodyEn:
              'Open Medicines. Every medicine has Edit, Delete and Archive buttons.',
          bodyAr:
              'افتح «الأدوية». لكل دواء أزرار «تعديل» و«حذف» و«أرشفة».',
        ),
      ],
    ),
    Section(
      id: 'today',
      titleEn: 'Use Today',
      titleAr: 'استخدام «اليوم»',
      subtitleEn: 'Taken, skipped, or remind me later',
      subtitleAr: 'أخذتها، تخطيتها، أو ذكّرني لاحقًا',
      items: [
        Item(
          titleEn: 'Tap a dose',
          titleAr: 'اضغط الجرعة',
          bodyEn:
              'Choose Taken or Skipped. You can also ask for another reminder in 15 minutes.',
          bodyAr:
              'اختر «أخذتها» أو «تخطيتها». يمكنك أيضًا طلب تذكير آخر بعد 15 دقيقة.',
        ),
        Item(
          titleEn: 'Your late-dose rule',
          titleAr: 'قاعدتك عند التأخر',
          bodyEn:
              'The app shows only the rule you wrote from your doctor or pharmacist. It never decides what to do.',
          bodyAr:
              'يعرض التطبيق فقط القاعدة التي كتبتها من طبيبك أو الصيدلي. لا يقرر أبدًا ما يجب فعله.',
        ),
        Item(
          titleEn: 'Stock and expiry',
          titleAr: 'المخزون وتاريخ الانتهاء',
          bodyEn:
              'Add how much is left and the expiry date if you want. The app can warn you before the medicine runs out.',
          bodyAr:
              'أضف الكمية المتبقية وتاريخ الانتهاء إن أردت. يمكن للتطبيق تنبيهك قبل أن ينتهي الدواء.',
        ),
      ],
    ),
    Section(
      id: 'history',
      titleEn: 'History and backup',
      titleAr: 'السجل والنسخة الاحتياطية',
      subtitleEn: 'Calendar, streak, export and import',
      subtitleAr: 'التقويم والأيام المتتالية والتصدير والاستيراد',
      items: [
        Item(
          titleEn: 'See your month',
          titleAr: 'اعرف شهرك',
          bodyEn:
              'History shows a calendar, your day streak, and every record. You can edit or delete a record.',
          bodyAr:
              'يعرض السجل تقويمًا وأيامك المتتالية وكل تسجيل. يمكنك تعديل أي تسجيل أو حذفه.',
        ),
        Item(
          titleEn: 'Copy a backup',
          titleAr: 'انسخ نسخة احتياطية',
          bodyEn:
              'In Settings, copy your backup text and keep it in a safe place. Paste it later to import.',
          bodyAr:
              'من الإعدادات، انسخ نص النسخة الاحتياطية واحفظه في مكان آمن. الصقه لاحقًا للاستيراد.',
        ),
        Item(
          titleEn: 'Your data stays here',
          titleAr: 'بياناتك تبقى هنا',
          bodyEn:
              'No account. Medicines and records stay on this phone unless you copy a backup.',
          bodyAr:
              'بلا حساب. تبقى الأدوية والسجلات على هذا الهاتف ما لم تنسخ نسخة احتياطية.',
        ),
      ],
    ),
  ],
  logFields: [
    LogField(
      key: 'medicine',
      labelEn: 'Medicine',
      labelAr: 'الدواء',
      kind: FieldKind.text,
    ),
    LogField(
      key: 'taken',
      labelEn: 'Doses taken',
      labelAr: 'الجرعات المأخوذة',
      kind: FieldKind.number,
      min: 0,
      max: 12,
    ),
    LogField(
      key: 'missed',
      labelEn: 'Doses skipped',
      labelAr: 'الجرعات المتروكة',
      kind: FieldKind.number,
      min: 0,
      max: 12,
    ),
    LogField(
      key: 'side',
      labelEn: 'How strong a side effect felt',
      labelAr: 'قوة أي أثر جانبي شعرت به',
      kind: FieldKind.scale,
      min: 0,
      max: 10,
    ),
    LogField(
      key: 'mood',
      labelEn: 'How the day went',
      labelAr: 'كيف كان اليوم',
      kind: FieldKind.choice,
      choices: [
        Choice('easy', 'Easy', 'سهل'),
        Choice('ok', 'Okay', 'مقبول'),
        Choice('hard', 'Hard', 'صعب'),
      ],
    ),
  ],
  redFlags: [],
  sources: [],
  disclaimerEn:
      'This app only reminds you and keeps your record. It is not a medical device. It does not diagnose, choose a dose, or advise treatment. Follow your doctor or pharmacist. If you feel unwell, contact them or your local emergency service.',
  disclaimerAr:
      'هذا التطبيق يذكّرك فقط ويحفظ سجلك. ليس جهازًا طبيًا. لا يشخّص، ولا يختار جرعة، ولا ينصح بعلاج. اتبع طبيبك أو الصيدلي. إذا شعرت بتعب، تواصل معهما أو مع خدمة الطوارئ في بلدك.',
);
