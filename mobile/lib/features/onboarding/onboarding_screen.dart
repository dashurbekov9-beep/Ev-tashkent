import '../../core/widgets/google_logo.dart';
import '../../core/auth/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLanguageProvider);
    final currentMode = ref.watch(themeModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const accentGreen = Color(0xFF10B981);
    final bgColor = isDark ? const Color(0xFF0B0B0C) : const Color(0xFFF8F9FA);
    final cardColor = isDark ? const Color(0xFF161618) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF262629) : const Color(0xFFE5E7EB);
    final primaryBtnBg = isDark ? Colors.white : const Color(0xFF111111);
    final primaryBtnFg = isDark ? const Color(0xFF111111) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF111111);
    final textSecondary = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ThemeChip(
                        label: _tr(lang, 'Oq', 'Светлая', 'Light'),
                        selected: currentMode == ThemeMode.light,
                        isDark: isDark,
                        onTap: () => ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light),
                      ),
                      _ThemeChip(
                        label: _tr(lang, 'Qora', 'Тёмная', 'Dark'),
                        selected: currentMode == ThemeMode.dark,
                        isDark: isDark,
                        onTap: () => ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark),
                      ),
                      _ThemeChip(
                        label: _tr(lang, 'Sistema', 'Система', 'System'),
                        selected: currentMode == ThemeMode.system,
                        isDark: isDark,
                        onTap: () => ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.system),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'EV TASHKENT',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.electric_car_rounded,
                  color: accentGreen,
                  size: 30,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _tr(
                lang,
                'Toshkent elektr quvvatlash xaritasi',
                'Карта электрозаправок Ташкента',
                'Tashkent EV charging map',
              ),
              style: TextStyle(
                fontSize: 15,
                color: textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            Expanded(
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const _SlowGreenRipple(color: accentGreen),
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accentGreen.withValues(alpha: isDark ? 0.10 : 0.08),
                        border: Border.all(
                          color: accentGreen,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accentGreen.withValues(alpha: 0.28),
                            blurRadius: 28,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.ev_station_rounded,
                        size: 56,
                        color: accentGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: cardBorder),
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBtnBg,
                        foregroundColor: primaryBtnFg,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => context.push('/sign-in'),
                      child: Text(
                        _tr(
                          lang,
                          'Kirish / Ro\'yxatdan o\'tish',
                          'Войти / Регистрация',
                          'Sign In / Register',
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF131314)
                            : Colors.white,
                        foregroundColor: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFFE3E3E3)
                            : const Color(0xFF1F1F1F),
                        side: BorderSide(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF8E918F)
                              : const Color(0xFFDADCE0),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        try {
                          final ok = await ref.read(authProvider.notifier).loginWithGoogle();
                          if (ok && context.mounted) context.go('/map');
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                            );
                          }
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const GoogleLogo(size: 20),
                          const SizedBox(width: 10),
                          Text(
                            _tr(
                              lang,
                              'Google bilan kirish',
                              'Войти через Google',
                              'Continue with Google',
                            ),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go('/map'),
                    child: Text(
                      _tr(
                        lang,
                        'Mehmon sifatida davom etish',
                        'Продолжить как гость',
                        'Continue as Guest',
                      ),
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _ThemeChip({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? Colors.white : const Color(0xFF111111);
    final activeFg = isDark ? const Color(0xFF111111) : Colors.white;
    final inactiveFg = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? activeFg : inactiveFg,
          ),
        ),
      ),
    );
  }
}


class _SlowGreenRipple extends StatefulWidget {
  final Color color;
  const _SlowGreenRipple({required this.color});

  @override
  State<_SlowGreenRipple> createState() => _SlowGreenRippleState();
}

class _SlowGreenRippleState extends State<_SlowGreenRipple>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _ring(double progress) {
    final size = 140.0 + (130.0 * progress);
    final opacity = (1.0 - progress) * 0.40;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: widget.color.withValues(alpha: opacity),
          width: 2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final t1 = _ctrl.value;
        final t2 = (_ctrl.value + 0.5) % 1.0;
        return SizedBox(
          width: 280,
          height: 280,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _ring(t1),
              _ring(t2),
            ],
          ),
        );
      },
    );
  }
}