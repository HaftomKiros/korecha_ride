import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n/strings.dart';
import '../../core/settings/app_settings.dart';
import '../../widgets/korecha_logo.dart';
import '../auth/phone_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'account.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ProfileCard(),
          const SizedBox(height: 16),
          _SettingsCard(),
          const SizedBox(height: 16),
          _DangerCard(),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<AppSettings>().locale.languageCode;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const KorechaLogo(size: 64),
            const SizedBox(height: 12),
            Text(
              lang == 'am' ? 'አቤት ወልደ' : lang == 'ti' ? 'ኣቤት ወልደ' : 'Abet Welde',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              'yordanos.h@example.com',
              style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 20),
            _field(context, Icons.phone_rounded, '+251 91 122 3344'),
            const SizedBox(height: 8),
            _field(
              context,
              Icons.emergency_rounded,
              '${S.of(context, 'account.emergency')}: +251 91 555 7788',
            ),
            Text(
              S.of(context, 'account.emergencyHint'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(BuildContext context, IconData icon, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: KorechaColors.leatherBrown),
          const SizedBox(width: 10),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.translate_rounded, color: scheme.primary),
                const SizedBox(width: 10),
                Text(
                  S.of(context, 'account.language'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in localeNames.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: settings.locale.languageCode == entry.key,
                    onSelected: (_) =>
                        settings.locale = Locale(entry.key),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DangerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            title: Text(S.of(context, 'account.signOut')),
            onTap: () {
              context.read<AppSettings>().signedIn = false;
              Navigator.of(context, rootNavigator: true)
                  .pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const PhoneScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}
