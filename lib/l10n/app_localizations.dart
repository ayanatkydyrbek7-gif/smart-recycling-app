import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static const _localizedValues = <String, Map<String, String>>{
    'en': {
      'appTitle': 'Smart Recycling App',
      'login': 'Login',
      'register': 'Register',
      'email': 'Email',
      'password': 'Password',
      'name': 'Name',
      'signInGoogle': 'Sign in with Google',
      'home': 'Home',
      'scan': 'Scan',
      'map': 'Map',
      'profile': 'Profile',
      'points': 'Points',
      'level': 'Level',
      'scanTip': 'Take or upload a photo to identify waste.',
      'dailyTip': 'Daily Tip',
      'chooseImage': 'Choose Image',
      'takePhoto': 'Take Photo',
      'uploadPhoto': 'Upload Photo',
      'confirmRecycling': 'Confirm Recycling',
      'startScanning': 'Start Scanning',
      'result': 'Result',
      'confidence': 'Confidence',
      'materials': 'Materials',
      'nearestCenters': 'Nearest Recycling Centers',
      'filter': 'Filter',
      'signOut': 'Sign out',
      'editProfile': 'Edit Profile',
      'changeLanguage': 'Change Language',
      'save': 'Save',
      'premium': 'Premium',
      'free': 'Free',
      'upgrade': 'Upgrade',
      'recentLogs': 'Recent Activity',
      'noLogs': 'No recycling activity yet.',
      'history': 'History',
      'levelProgress': 'Level Progress',
    },
    'ru': {
      'appTitle': 'Умная Переработка',
      'login': 'Войти',
      'register': 'Регистрация',
      'email': 'Почта',
      'password': 'Пароль',
      'name': 'Имя',
      'signInGoogle': 'Войти через Google',
      'home': 'Главная',
      'scan': 'Сканер',
      'map': 'Карта',
      'profile': 'Профиль',
      'points': 'Очки',
      'level': 'Уровень',
      'scanTip': 'Сделайте фото или загрузите изображение.',
      'dailyTip': 'Совет дня',
      'chooseImage': 'Выбрать изображение',
      'takePhoto': 'Снять фото',
      'uploadPhoto': 'Загрузить фото',
      'confirmRecycling': 'Подтвердить переработку',
      'startScanning': 'Начать сканирование',
      'result': 'Результат',
      'confidence': 'Уверенность',
      'materials': 'Материалы',
      'nearestCenters': 'Ближайшие пункты',
      'filter': 'Фильтр',
      'signOut': 'Выйти',
      'editProfile': 'Редактировать профиль',
      'changeLanguage': 'Сменить язык',
      'save': 'Сохранить',
      'premium': 'Премиум',
      'free': 'Бесплатно',
      'upgrade': 'Повысить',
      'recentLogs': 'Последние действия',
      'noLogs': 'Пока нет активности.',
      'history': 'История',
      'levelProgress': 'Прогресс уровня',
    },
    'kk': {
      'appTitle': 'Ақылды Қайта Өңдеу',
      'login': 'Кіру',
      'register': 'Тіркелу',
      'email': 'Эл. пошта',
      'password': 'Құпиясөз',
      'name': 'Аты',
      'signInGoogle': 'Google арқылы кіру',
      'home': 'Басты',
      'scan': 'Сканер',
      'map': 'Карта',
      'profile': 'Профиль',
      'points': 'Ұпай',
      'level': 'Деңгей',
      'scanTip': 'Фото түсіріңіз немесе жүктеңіз.',
      'dailyTip': 'Күндік кеңес',
      'chooseImage': 'Сурет таңдау',
      'takePhoto': 'Фото түсіру',
      'uploadPhoto': 'Фото жүктеу',
      'confirmRecycling': 'Қайта өңдеуді растау',
      'startScanning': 'Сканерлеуді бастау',
      'result': 'Нәтиже',
      'confidence': 'Сенімділік',
      'materials': 'Материалдар',
      'nearestCenters': 'Жақын қабылдау пункттері',
      'filter': 'Сүзгі',
      'signOut': 'Шығу',
      'editProfile': 'Профильді өзгерту',
      'changeLanguage': 'Тілді ауыстыру',
      'save': 'Сақтау',
      'premium': 'Премиум',
      'free': 'Тегін',
      'upgrade': 'Жаңарту',
      'recentLogs': 'Соңғы әрекеттер',
      'noLogs': 'Әлі белсенділік жоқ.',
      'history': 'Тарих',
      'levelProgress': 'Деңгей прогресі',
    },
  };

  String t(String key) {
    final lang = _localizedValues[locale.languageCode] ?? _localizedValues['en']!;
    return lang[key] ?? _localizedValues['en']![key] ?? key;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'ru', 'kk'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
