import '../../core/widgets/google_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/l10n/app_strings.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  bool _isRegister = false;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  Future<void> _submitEmail(AppLanguage lang) async {
    setState(() => _error = null);
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.length < 8) {
      setState(() {
        _error = _tr(
          lang,
          'To\'g\'ri email va kamida 8 belgili parol kiriting.',
          'Введите корректный email и пароль (мин. 8 символов).',
          'Enter a valid email and password (min 8 chars).',
        );
      });
      return;
    }
    try {
      if (_isRegister) {
        await ref.read(authProvider.notifier).registerWithEmail(
              email: email,
              password: pass,
              fullName: _nameCtrl.text.trim(),
            );
      } else {
        await ref.read(authProvider.notifier).loginWithEmail(
              email: email,
              password: pass,
            );
      }
      if (mounted) context.go('/map');
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final lang = ref.watch(appLanguageProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isRegister
              ? _tr(lang, 'Ro\'yxatdan o\'tish', 'Регистрация', 'Create Account')
              : _tr(lang, 'Tizimga kirish', 'Вход', 'Sign In'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            _isRegister
                ? _tr(lang, 'Yangi hisob yaratish', 'Создать аккаунт', 'Create your account')
                : _tr(lang, 'Hisobingizga kiring', 'Войдите в аккаунт', 'Sign in to your account'),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            _tr(
              lang,
              'Sevimli stansiyalar va avtomobillaringizni saqlash uchun ixtiyoriy hisob.',
              'Необязательный аккаунт для сохранения избранного и автомобилей.',
              'Optional account for syncing favorites and vehicles.',
            ),
            style: TextStyle(color: colors.onSurface.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 20),
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
            const SizedBox(height: 12),
          ],
          if (_isRegister) ...[
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: _tr(lang, 'Ismingiz (ixtiyoriy)', 'Имя (необязательно)', 'Full Name (optional)'),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passCtrl,
            obscureText: true,
            decoration: InputDecoration(
              labelText: _tr(lang, 'Parol (kamida 8 belgi)', 'Пароль (мин. 8 символов)', 'Password (min 8 chars)'),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: auth.isLoading ? null : () => _submitEmail(lang),
              child: Text(
                auth.isLoading
                    ? _tr(lang, 'Kuting...', 'Подождите...', 'Please wait...')
                    : (_isRegister
                        ? _tr(lang, 'Ro\'yxatdan o\'tish', 'Зарегистрироваться', 'Create Account')
                        : _tr(lang, 'Kirish', 'Войти', 'Sign In')),
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => setState(() => _isRegister = !_isRegister),
            child: Text(
              _isRegister
                  ? _tr(lang, 'Hisobingiz bormi? Kirish', 'Уже есть аккаунт? Войти', 'Already have an account? Sign In')
                  : _tr(lang, 'Yangi foydalanuvchimisiz? Ro\'yxatdan o\'tish', 'Нет аккаунта? Регистрация', 'New here? Create an account'),
            ),
          ),
          const Divider(height: 28),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: auth.isLoading
                  ? null
                  : () async {
                      setState(() => _error = null);
                      try {
                        final ok = await ref.read(authProvider.notifier).loginWithGoogle();
                        if (ok && mounted) context.go('/map');
                      } catch (e) {
                        if (mounted) {
                          setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
                        }
                      }
                    },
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
              icon: const GoogleLogo(size: 20),
              label: Text(_tr(lang, 'Google bilan kirish', 'Войти через Google', 'Continue with Google')),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(_tr(
                      lang,
                      'Apple bilan kirish iOS/Xcode chiqarish bosqichida yoqiladi.',
                      'Вход через Apple будет включён при сборке iOS в Xcode.',
                      'Sign in with Apple requires macOS/Xcode at iOS release.',
                    )),
                  ),
                );
              },
              icon: const Icon(Icons.apple),
              label: Text(_tr(lang, 'Apple bilan kirish', 'Войти через Apple', 'Sign in with Apple')),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => context.go('/map'),
            child: Text(_tr(lang, 'Mehmon sifatida davom etish', 'Продолжить как гость', 'Continue as Guest')),
          ),
        ],
      ),
    );
  }
}
