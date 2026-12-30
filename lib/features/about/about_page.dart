import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_spec.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    return Scaffold(
      appBar: AppBar(title: Text(t('about', lang), maxLines: 2, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(spec.intro(lang), style: const TextStyle(height: 1.5)),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('disclaimer', lang),
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(spec.disclaimer(lang), style: const TextStyle(height: 1.5)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(t('offline_note', lang), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Text('${spec.name(lang)} · ${spec.packageId}',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),
          if (lang == 'ar')
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.chat_outlined),
              title: const Text('تواصل معنا'),
              subtitle: const Text('واتساب'),
              onTap: () async {
                final uri = Uri.tryParse(AppConfig.getWhatsappUrl('ar'));
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
            )
          else ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.mail_outline),
              title: const Text('Email support'),
              subtitle: const Text(AppConfig.supportEmail),
              onTap: () => launchUrl(
                  Uri.parse('mailto:${AppConfig.supportEmail}'),
                  mode: LaunchMode.externalApplication),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.chat_outlined),
              title: const Text('WhatsApp support'),
              onTap: () async {
                final uri = Uri.tryParse(AppConfig.getWhatsappSupportUrl());
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
            ),
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.language),
            title: Text(AppConfig.developerName),
            subtitle: const Text('roidnet.com'),
            onTap: () => launchUrl(Uri.parse(AppConfig.website),
                mode: LaunchMode.externalApplication),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(lang == 'ar' ? 'سياسة الخصوصية' : 'Privacy policy'),
            onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl),
                mode: LaunchMode.externalApplication),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: Text(lang == 'ar' ? 'شروط الاستخدام' : 'Terms of use'),
            onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl),
                mode: LaunchMode.externalApplication),
          ),
          const SizedBox(height: 8),
          Text(t('sources', lang), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final source in spec.sources)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(sourceLabel(source, lang), maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(source.url, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () async {
                final uri = Uri.tryParse(source.url);
                if (uri == null) return;
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
            ),
        ],
      ),
    );
  }
}
