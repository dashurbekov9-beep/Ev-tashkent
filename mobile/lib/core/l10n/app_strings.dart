import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppLanguage { uz, ru, en }

class AppLanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => AppLanguage.uz;

  void setLanguage(AppLanguage lang) => state = lang;
}

final appLanguageProvider = NotifierProvider<AppLanguageNotifier, AppLanguage>(
  AppLanguageNotifier.new,
);

class AppStrings {
  final AppLanguage lang;
  const AppStrings(this.lang);

  String _t(String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  String get navMap => _t('Xarita', 'Карта', 'Map');
  String get navSearch => _t('Qidiruv', 'Поиск', 'Search');
  String get navFavorites => _t('Sevimlilar', 'Избранное', 'Favorites');
  String get navProfile => _t('Profil', 'Профиль', 'Profile');

  String get profileTitle => _t('Profil va Sozlamalar', 'Профиль и настройки', 'Profile & Settings');
  String get guestMode => _t('Mehmon rejimi', 'Гостевой режим', 'Guest Mode');
  String get guestDesc => _t(
        'Ro\'yxatdan o\'tmasdan barcha stansiyalarni ko\'rishingiz mumkin. Sevimlilar va mashinalarni sinxronlash uchun ixtiyoriy kiring.',
        'Вы можете свободно просматривать станции без регистрации. Войдите по желанию для синхронизации.',
        'You can browse all stations freely without an account. Sign in optionally to sync favorites and vehicles.',
      );
  String get signInBtn => _t('Kirish / Ro\'yxatdan o\'tish', 'Войти / Регистрация', 'Sign In / Create Account');
  String get myVehicles => _t('Mening avtomobillarim', 'Мои автомобили', 'My Vehicles');
  String get selectEvHint => _t(
        'Mos stansiyalarni filtrlash uchun EV tanlang',
        'Выберите электромобиль для фильтрации',
        'Select your EV for compatibility filters',
      );
  String vehiclesCount(int count) => _t(
        '$count ta avtomobil saqlangan',
        'Сохранено авто: $count',
        '$count vehicle(s) saved locally',
      );
  String get languageTitle => _t('Ilova tili', 'Язык приложения', 'Language');
  String get appearanceTitle => _t('Ko\'rinish', 'Оформление', 'Appearance');
  String get light => _t('Yorug\'', 'Светлая', 'Light');
  String get dark => _t('Qorong\'i', 'Тёмная', 'Dark');
  String get system => _t('Tizim', 'Система', 'System');
  String get about => _t('EV TASHKENT haqida', 'О EV TASHKENT', 'About EV TASHKENT');
  String get aboutSub => _t('100% bepul zaryadlash stansiyalari xaritasi', '100% бесплатный поиск зарядных станций', '100% free EV charging discovery platform');
  String get privacy => _t('Maxfiylik siyosati', 'Политика конфиденциальности', 'Privacy Policy');
  String get terms => _t('Foydalanish shartlari', 'Условия использования', 'Terms of Service');
  String get close => _t('Yopish', 'Закрыть', 'Close');
}
