/// Central app configuration. Every app-wide value flows through here.
class AppConfig {
  AppConfig._();

  static const String packageName = 'com.roidnet.medicationreminder';
  static const String packageSuffix = 'medicationreminder';
  static const String appNameEn = 'Medication Reminder: Pill Log';
  static const String appNameAr = 'منبه الدواء: سجل الجرعات';
  static const String developerName = 'RoidNet';

  /// Health and wellbeing app: the disclaimer is on the About screen and in
  /// the store listing, and no screen makes a diagnostic or treatment claim.
  static const bool isHealthApp = true;

  static String get website => 'https://roidnet.com/?utm_source=$packageSuffix';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static const String supportEmail = 'info@roidnet.com';
  static String get privacyUrl => privacyPolicyUrl;
  static String get termsUrl => termsOfUseUrl;
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';

  /// In-app contact: a WhatsApp button only. The number is never displayed as
  /// text in the UI (owner rule 2026-12-15).
  static const String whatsappNumber = '963933025098';
  static String get whatsapp => 'https://wa.me/$whatsappNumber';

  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    // The owner's approved app-development text, verbatim (standing rule
    // 2026-12-15): the app name goes in the middle, nothing else changes.
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق $appName وأرغب في الاستفسار عن خدمات تطوير التطبيقات.'
        : 'Hello, I am coming from $appName app and I want to inquire about custom app development services.';
    return 'https://wa.me/$whatsappNumber?text=${Uri.encodeComponent(message)}';
  }

  /// English-market WhatsApp is secondary support only, never a sales pitch.
  static String getWhatsappSupportUrl() {
    const message =
        'Hello, I need help with the Medication Reminder app.';
    return 'https://wa.me/$whatsappNumber?text=${Uri.encodeComponent(message)}';
  }
}
