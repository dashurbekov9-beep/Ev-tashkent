import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/vehicle.dart';
import '../../core/theme/app_theme.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final vehicles = ref.watch(vehiclesProvider);
    final lang = ref.watch(appLanguageProvider);
    final s = AppStrings(lang);

    return Scaffold(
      appBar: AppBar(title: Text(s.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.guestMode,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(s.guestDesc),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => context.push('/sign-in'),
                    child: Text(s.signInBtn),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.directions_car_outlined),
              title: Text(s.myVehicles),
              subtitle: Text(
                vehicles.isEmpty ? s.selectEvHint : s.vehiclesCount(vehicles.length),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/vehicles'),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.languageTitle,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppLanguage>(
                      segments: const [
                        ButtonSegment(value: AppLanguage.uz, label: Text('O\'zbek')),
                        ButtonSegment(value: AppLanguage.ru, label: Text('Русский')),
                        ButtonSegment(value: AppLanguage.en, label: Text('English')),
                      ],
                      selected: {lang},
                      onSelectionChanged: (set) {
                        ref.read(appLanguageProvider.notifier).setLanguage(set.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.appearanceTitle,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text(s.light),
                          icon: const Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text(s.dark),
                          icon: const Icon(Icons.dark_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text(s.system),
                          icon: const Icon(Icons.settings_suggest_outlined),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (set) {
                        ref.read(themeModeProvider.notifier).setThemeMode(set.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(s.about),
                  subtitle: Text(s.aboutSub),
                  onTap: () => _showInfoDialog(
                    context,
                    s.about,
                    'EV TASHKENT is a completely free electric vehicle charging station discovery app for Tashkent, Uzbekistan. We never process charging payments or charge user fees.',
                    s.close,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(s.privacy),
                  onTap: () => _showInfoDialog(
                    context,
                    s.privacy,
                    'Guest preferences and favorites stay locally on your device. Location permission is optional and never required to browse the map.',
                    s.close,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(s.terms),
                  onTap: () => _showInfoDialog(
                    context,
                    s.terms,
                    'Charging tariffs and payment methods are informational only. Payments are made directly at physical charging stations.',
                    s.close,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog(
    BuildContext context,
    String title,
    String body,
    String closeLabel,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(closeLabel),
          ),
        ],
      ),
    );
  }
}
