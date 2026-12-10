import '../../core/auth/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/vehicle.dart';
import '../../core/theme/app_theme.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final vehicles = ref.watch(vehiclesProvider);
    final lang = ref.watch(appLanguageProvider);
    final s = AppStrings(lang);
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: auth.isAuthenticated
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.verified_user_rounded, color: Color(0xFF10B981)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                (auth.fullName != null && auth.fullName!.isNotEmpty)
                                    ? auth.fullName!
                                    : _tr(lang, 'Mening hisobim', 'Мой аккаунт', 'My Account'),
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        if (auth.email != null && auth.email!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(auth.email!, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                        ],
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => ref.read(authProvider.notifier).logout(),
                              icon: const Icon(Icons.logout, size: 18),
                              label: Text(_tr(lang, 'Chiqish', 'Выйти', 'Sign Out')),
                            ),
                            TextButton(
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(_tr(lang, 'Hisobni o\'chirish', 'Удалить аккаунт', 'Delete Account')),
                                    content: Text(_tr(
                                      lang,
                                      'Hisobingiz va barcha ma\'lumotlaringiz o\'chiriladi. Davom etasizmi?',
                                      'Ваш аккаунт и данные будут удалены. Продолжить?',
                                      'Your account and data will be deleted. Continue?',
                                    )),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.close)),
                                      FilledButton(
                                        style: FilledButton.styleFrom(backgroundColor: Colors.red),
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: Text(_tr(lang, 'O\'chirish', 'Удалить', 'Delete')),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  await ref.read(authProvider.notifier).deleteAccount();
                                }
                              },
                              child: Text(
                                _tr(lang, 'Hisobni o\'chirish', 'Удалить аккаунт', 'Delete Account'),
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Column(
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
                    _tr(
                      lang,
                      'EV TASHKENT — Toshkent shahridagi elektromobil quvvatlash stansiyalarini topish uchun 100% bepul ilova. Ilova orqali hech qanday to\'lov olinmaydi.',
                      'EV TASHKENT — полностью бесплатное приложение для поиска зарядных станций в Ташкенте. Приложение не принимает оплату за зарядку.',
                      'EV TASHKENT is a 100% free EV charging station discovery app for Tashkent. We never process charging payments or charge user fees.',
                    ),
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
                    _tr(
                      lang,
                      'Mehmon rejimida saqlangan stansiyalar va sozlamalar faqat sizning qurilmangizda saqlanadi. Joylashuv ruxsati ixtiyoriy.',
                      'В гостевом режиме избранные станции и настройки хранятся только на вашем устройстве. Доступ к геолокации необязателен.',
                      'Guest preferences and favorites stay locally on your device. Location permission is optional.',
                    ),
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
                    _tr(
                      lang,
                      'Stansiyalar haqidagi ma\'lumotlar tanishish uchun beriladi. Quvvatlash to\'lovlari bevosita stansiyaning o\'zida amalga oshiriladi.',
                      'Информация о станциях носит справочный характер. Оплата производится непосредственно на самой станции.',
                      'Station information is informational only. Payments are made directly at physical stations.',
                    ),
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
