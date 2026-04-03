import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';

// =============================================================================
// ENTRY POINT
// =============================================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SmartRecyclingApp());
}

// =============================================================================
// CONSTANTS
// =============================================================================

const kLanguageKey = 'sr_language';
const kLogsPrefix  = 'sr_logs_';

const kGreen900 = Color(0xFF1B4D2E);
const kGreen700 = Color(0xFF2D6A4F);
const kGreen500 = Color(0xFF40916C);
const kGreen300 = Color(0xFF74C69D);
const kGreen100 = Color(0xFFD8F3DC);
const kBg       = Color(0xFFF0F7F0);
const kCard     = Color(0xFFFFFFFF);
const kBorder   = Color(0xFFD1E8D4);
const kMuted    = Color(0xFF6B8F71);
const kRed      = Color(0xFFDC2626);
const kDailyFreeScanLimit = 5;
const kPremiumMonthlyId = 'premium_monthly';
const kPremiumYearlyId = 'premium_yearly';

// =============================================================================
// MODELS
// =============================================================================

class AppUser {
  final String id;
  final String name;
  final String email;
  final int points;
  final int level;
  final int totalScans;
  final bool isPremium;
  final String subscriptionType;
  final String subscriptionExpiryDate;
  final String joinedAt;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.points,
    required this.level,
    required this.totalScans,
    required this.isPremium,
    required this.subscriptionType,
    required this.subscriptionExpiryDate,
    required this.joinedAt,
  });

  AppUser copyWith({
    String? name,
    String? email,
    int? points,
    int? level,
    int? totalScans,
    bool? isPremium,
    String? subscriptionType,
    String? subscriptionExpiryDate,
  }) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        points: points ?? this.points,
        level: level ?? this.level,
        totalScans: totalScans ?? this.totalScans,
        isPremium: isPremium ?? this.isPremium,
        subscriptionType: subscriptionType ?? this.subscriptionType,
        subscriptionExpiryDate:
            subscriptionExpiryDate ?? this.subscriptionExpiryDate,
        joinedAt: joinedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'points': points,
        'level': level,
        'totalScans': totalScans,
        'isPremium': isPremium,
        'subscriptionType': subscriptionType,
        'subscriptionExpiryDate': subscriptionExpiryDate,
        'joinedAt': joinedAt,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'],
        name: j['name'],
        email: j['email'],
        points: j['points'] ?? 0,
        level: j['level'] ?? 1,
        totalScans: j['totalScans'] ?? 0,
        isPremium: j['isPremium'] ?? false,
        subscriptionType: j['subscriptionType'] ?? 'free',
        subscriptionExpiryDate: j['subscriptionExpiryDate'] ?? '',
        joinedAt: j['joinedAt'] ?? DateTime.now().toIso8601String(),
      );

  DateTime? get expiryDate {
    if (subscriptionExpiryDate.isEmpty) return null;
    return DateTime.tryParse(subscriptionExpiryDate);
  }

  bool get isPremiumActive {
    if (!isPremium) return false;
    final exp = expiryDate;
    if (exp == null) return false;
    return exp.isAfter(DateTime.now());
  }

  static int levelFromPoints(int pts) {
    if (pts < 100) return 1;
    if (pts < 300) return 2;
    if (pts < 600) return 3;
    if (pts < 1000) return 4;
    return 5;
  }
}

class ScanLog {
  final String id;
  final String wasteType;
  final String material;
  final String recyclability;
  final int points;
  final String tip;
  final String scannedAt;

  const ScanLog({
    required this.id,
    required this.wasteType,
    required this.material,
    required this.recyclability,
    required this.points,
    required this.tip,
    required this.scannedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'wasteType': wasteType,
        'material': material,
        'recyclability': recyclability,
        'points': points,
        'tip': tip,
        'scannedAt': scannedAt,
      };

  factory ScanLog.fromJson(Map<String, dynamic> j) => ScanLog(
        id: j['id'],
        wasteType: j['wasteType'],
        material: j['material'],
        recyclability: j['recyclability'],
        points: j['points'],
        tip: j['tip'],
        scannedAt: j['scannedAt'],
      );
}

class RecyclingCenter {
  final String name;
  final String address;
  final List<String> accepts;
  final String phone;
  final double lat;
  final double lng;

  const RecyclingCenter({
    required this.name,
    required this.address,
    required this.accepts,
    required this.phone,
    required this.lat,
    required this.lng,
  });
}

// =============================================================================
// I18N
// =============================================================================

enum AppLanguage { en, ru, kk }

class AppStrings {
  final String appName, tagline;
  final String signIn, signUp, createAccount;
  final String email, password, name, orContinueWith;
  final String continueWithGoogle, continueWithApple;
  final String home, scan, map, profile;
  final String totalPoints, level, totalScans, achievements;
  final String tapToScan, scanning, result;
  final String recyclable, partlyRecyclable, notRecyclable;
  final String pointsEarned, tip, addToLog, close;
  final String recyclingCenters, openInMaps;
  final String scanHistory, noScansYet;
  final String signOut, deleteAccount, language;
  final String confirmSignOut, cancel, confirm;
  final String lvl;

  const AppStrings({
    required this.appName,
    required this.tagline,
    required this.signIn,
    required this.signUp,
    required this.createAccount,
    required this.email,
    required this.password,
    required this.name,
    required this.orContinueWith,
    required this.continueWithGoogle,
    required this.continueWithApple,
    required this.home,
    required this.scan,
    required this.map,
    required this.profile,
    required this.totalPoints,
    required this.level,
    required this.totalScans,
    required this.achievements,
    required this.tapToScan,
    required this.scanning,
    required this.result,
    required this.recyclable,
    required this.partlyRecyclable,
    required this.notRecyclable,
    required this.pointsEarned,
    required this.tip,
    required this.addToLog,
    required this.close,
    required this.recyclingCenters,
    required this.openInMaps,
    required this.scanHistory,
    required this.noScansYet,
    required this.signOut,
    required this.deleteAccount,
    required this.language,
    required this.confirmSignOut,
    required this.cancel,
    required this.confirm,
    required this.lvl,
  });
}

const kStringsEn = AppStrings(
  appName: 'Smart Recycling',
  tagline: 'Scan. Sort. Save the Planet.',
  signIn: 'Sign In',
  signUp: 'Sign Up',
  createAccount: 'Create Account',
  email: 'Email address',
  password: 'Password',
  name: 'Your name',
  orContinueWith: 'or continue with',
  continueWithGoogle: 'Continue with Google',
  continueWithApple: 'Continue with Apple',
  home: 'Home',
  scan: 'Scan',
  map: 'Map',
  profile: 'Profile',
  totalPoints: 'Total Points',
  level: 'Level',
  totalScans: 'Total Scans',
  achievements: 'Achievements',
  tapToScan: 'Tap to scan waste',
  scanning: 'Analysing…',
  result: 'Scan Result',
  recyclable: 'Recyclable',
  partlyRecyclable: 'Partly Recyclable',
  notRecyclable: 'Not Recyclable',
  pointsEarned: 'Points earned',
  tip: 'Recycling Tip',
  addToLog: 'Add to Log',
  close: 'Close',
  recyclingCenters: 'Recycling Centers',
  openInMaps: 'Open in Maps',
  scanHistory: 'Scan History',
  noScansYet: 'No scans yet. Start scanning!',
  signOut: 'Sign Out',
  deleteAccount: 'Delete Account',
  language: 'Language',
  confirmSignOut: 'Are you sure you want to sign out?',
  cancel: 'Cancel',
  confirm: 'Confirm',
  lvl: 'Lvl',
);

const kStringsRu = AppStrings(
  appName: 'Smart Recycling',
  tagline: 'Сканируй. Сортируй. Спасай Планету.',
  signIn: 'Войти',
  signUp: 'Регистрация',
  createAccount: 'Создать аккаунт',
  email: 'Email адрес',
  password: 'Пароль',
  name: 'Ваше имя',
  orContinueWith: 'или продолжить через',
  continueWithGoogle: 'Продолжить с Google',
  continueWithApple: 'Продолжить с Apple',
  home: 'Главная',
  scan: 'Сканер',
  map: 'Карта',
  profile: 'Профиль',
  totalPoints: 'Очки',
  level: 'Уровень',
  totalScans: 'Сканирований',
  achievements: 'Достижения',
  tapToScan: 'Нажмите для сканирования',
  scanning: 'Анализирую…',
  result: 'Результат',
  recyclable: 'Перерабатывается',
  partlyRecyclable: 'Частично',
  notRecyclable: 'Не перерабатывается',
  pointsEarned: 'Заработано очков',
  tip: 'Совет',
  addToLog: 'Добавить',
  close: 'Закрыть',
  recyclingCenters: 'Пункты приёма',
  openInMaps: 'Открыть в картах',
  scanHistory: 'История',
  noScansYet: 'Нет сканирований. Начните!',
  signOut: 'Выйти',
  deleteAccount: 'Удалить аккаунт',
  language: 'Язык',
  confirmSignOut: 'Вы уверены, что хотите выйти?',
  cancel: 'Отмена',
  confirm: 'Подтвердить',
  lvl: 'Ур',
);

const kStringsKk = AppStrings(
  appName: 'Smart Recycling',
  tagline: 'Скан. Сорт. Планетаны Сақта.',
  signIn: 'Кіру',
  signUp: 'Тіркелу',
  createAccount: 'Аккаунт жасау',
  email: 'Email мекенжайы',
  password: 'Құпия сөз',
  name: 'Есіміңіз',
  orContinueWith: 'немесе жалғастыру',
  continueWithGoogle: 'Google арқылы',
  continueWithApple: 'Apple арқылы',
  home: 'Басты',
  scan: 'Сканер',
  map: 'Карта',
  profile: 'Профиль',
  totalPoints: 'Ұпайлар',
  level: 'Деңгей',
  totalScans: 'Сканерлеу',
  achievements: 'Жетістіктер',
  tapToScan: 'Сканерлеу үшін басыңыз',
  scanning: 'Талдауда…',
  result: 'Нәтиже',
  recyclable: 'Қайта өңделеді',
  partlyRecyclable: 'Ішінара',
  notRecyclable: 'Өңделмейді',
  pointsEarned: 'Ұпай жиналды',
  tip: 'Кеңес',
  addToLog: 'Қосу',
  close: 'Жабу',
  recyclingCenters: 'Қабылдау орындары',
  openInMaps: 'Картада ашу',
  scanHistory: 'Тарих',
  noScansYet: 'Сканерлеу жоқ. Бастаңыз!',
  signOut: 'Шығу',
  deleteAccount: 'Аккаунтты жою',
  language: 'Тіл',
  confirmSignOut: 'Шыққыңыз келетініне сенімдісіз бе?',
  cancel: 'Болдырмау',
  confirm: 'Растау',
  lvl: 'Дн',
);

AppStrings stringsFor(AppLanguage lang) {
  switch (lang) {
    case AppLanguage.ru:
      return kStringsRu;
    case AppLanguage.kk:
      return kStringsKk;
    default:
      return kStringsEn;
  }
}

// =============================================================================
// WASTE CLASSIFIER (mock AI)
// =============================================================================

class WasteResult {
  final String wasteType;
  final String material;
  final String recyclability;
  final String tip;
  final int points;
  final double confidence;
  final bool advanced;

  const WasteResult({
    required this.wasteType,
    required this.material,
    required this.recyclability,
    required this.tip,
    required this.points,
    required this.confidence,
    required this.advanced,
  });
}

WasteResult classifyWaste(String imagePath, {required bool premium}) {
  final r = Random();
  const options = [
    WasteResult(
      wasteType: 'Plastic Bottle',
      material: 'PET Plastic',
      recyclability: 'recyclable',
      tip: 'Remove the cap and rinse before recycling.',
      points: 15,
      confidence: 0.72,
      advanced: false,
    ),
    WasteResult(
      wasteType: 'Cardboard Box',
      material: 'Corrugated Paper',
      recyclability: 'recyclable',
      tip: 'Flatten and keep dry for best recycling results.',
      points: 10,
      confidence: 0.68,
      advanced: false,
    ),
    WasteResult(
      wasteType: 'Glass Jar',
      material: 'Soda-lime Glass',
      recyclability: 'recyclable',
      tip: 'Remove lids and rinse. Glass is infinitely recyclable!',
      points: 20,
      confidence: 0.74,
      advanced: false,
    ),
    WasteResult(
      wasteType: 'Aluminium Can',
      material: 'Aluminium Alloy',
      recyclability: 'recyclable',
      tip: 'Crush to save space. Aluminium can be recycled forever.',
      points: 25,
      confidence: 0.77,
      advanced: false,
    ),
    WasteResult(
      wasteType: 'Food Wrapper',
      material: 'Multilayer Plastic',
      recyclability: 'notRecyclable',
      tip: 'Most food wrappers go to landfill. Reduce use where possible.',
      points: 5,
      confidence: 0.52,
      advanced: false,
    ),
    WasteResult(
      wasteType: 'Paper Cup',
      material: 'PE-coated Paper',
      recyclability: 'partlyRecyclable',
      tip: 'The plastic lining makes it hard to recycle. Use a reusable cup.',
      points: 8,
      confidence: 0.58,
      advanced: false,
    ),
    WasteResult(
      wasteType: 'Electronic Device',
      material: 'Mixed Materials',
      recyclability: 'partlyRecyclable',
      tip: 'Take to an e-waste facility. Never place in regular recycling.',
      points: 30,
      confidence: 0.61,
      advanced: false,
    ),
    WasteResult(
      wasteType: 'Metal Tin',
      material: 'Steel',
      recyclability: 'recyclable',
      tip: 'Steel tins are highly recyclable. Rinse before placing in bin.',
      points: 18,
      confidence: 0.70,
      advanced: false,
    ),
  ];
  final base = options[r.nextInt(options.length)];
  if (!premium) return base;
  final boosted = (base.confidence + 0.18).clamp(0.75, 0.97);
  return WasteResult(
    wasteType: base.wasteType,
    material: base.material,
    recyclability: base.recyclability,
    tip: base.tip,
    points: base.points + 5,
    confidence: boosted.toDouble(),
    advanced: true,
  );
}

// =============================================================================
// RECYCLING CENTERS (Almaty)
// =============================================================================

const kCenters = [
  RecyclingCenter(
    name: 'EcoPoint Almaty Centre',
    address: 'Abay Ave 44, Almaty',
    accepts: ['Plastic', 'Paper', 'Glass', 'Metal'],
    phone: '+7 727 123 4567',
    lat: 43.2380,
    lng: 76.9454,
  ),
  RecyclingCenter(
    name: 'GreenLine Recycling',
    address: 'Raiymbek Ave 212, Almaty',
    accepts: ['Plastic', 'Paper', 'E-waste'],
    phone: '+7 727 234 5678',
    lat: 43.2551,
    lng: 76.9726,
  ),
  RecyclingCenter(
    name: 'Eco Hub Bostandyk',
    address: 'Al-Farabi Ave 77, Almaty',
    accepts: ['Glass', 'Metal', 'Paper'],
    phone: '+7 727 345 6789',
    lat: 43.2139,
    lng: 76.8693,
  ),
  RecyclingCenter(
    name: 'RecyclePro Medeu',
    address: 'Dostyk Ave 132, Almaty',
    accepts: ['Plastic', 'Glass', 'Metal'],
    phone: '+7 727 456 7890',
    lat: 43.2197,
    lng: 76.9557,
  ),
  RecyclingCenter(
    name: 'CleanCity Navruz',
    address: 'Seifullin Ave 510, Almaty',
    accepts: ['Paper', 'Cardboard', 'Plastic'],
    phone: '+7 727 567 8901',
    lat: 43.2672,
    lng: 76.9318,
  ),
  RecyclingCenter(
    name: 'AlmatyEco Kok-Tobe',
    address: 'Timiryazev St 22, Almaty',
    accepts: ['E-waste', 'Batteries'],
    phone: '+7 727 678 9012',
    lat: 43.2315,
    lng: 76.9707,
  ),
];

// =============================================================================
// ACHIEVEMENTS
// =============================================================================

class Achievement {
  final String id;
  final String icon;
  final String label;
  final String description;
  final int requiredScans;

  const Achievement({
    required this.id,
    required this.icon,
    required this.label,
    required this.description,
    required this.requiredScans,
  });
}

const kAchievements = [
  Achievement(
    id: 'first_scan',
    icon: '🌱',
    label: 'First Step',
    description: 'Complete your first scan',
    requiredScans: 1,
  ),
  Achievement(
    id: 'scan_5',
    icon: '♻️',
    label: 'Eco Starter',
    description: 'Complete 5 scans',
    requiredScans: 5,
  ),
  Achievement(
    id: 'scan_10',
    icon: '🌿',
    label: 'Green Warrior',
    description: 'Complete 10 scans',
    requiredScans: 10,
  ),
  Achievement(
    id: 'scan_25',
    icon: '🌍',
    label: 'Planet Defender',
    description: 'Complete 25 scans',
    requiredScans: 25,
  ),
  Achievement(
    id: 'scan_50',
    icon: '🏆',
    label: 'Recycling Champion',
    description: 'Complete 50 scans',
    requiredScans: 50,
  ),
];

// =============================================================================
// APP STATE
// =============================================================================

class AppState extends ChangeNotifier {
  AppUser? _user;
  List<ScanLog> _logs = [];
  AppLanguage _language = AppLanguage.en;
  bool _loading = true;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  final List<String> _premiumNotified = [];

  AppUser? get user => _user;
  List<ScanLog> get logs => _logs;
  AppLanguage get language => _language;
  AppStrings get s => stringsFor(_language);
  bool get loading => _loading;
  bool get isPremium => _user?.isPremiumActive ?? false;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final langStr = prefs.getString(kLanguageKey) ?? 'en';
    _language = AppLanguage.values.firstWhere(
      (l) => l.name == langStr,
      orElse: () => AppLanguage.en,
    );
    final current = FirebaseAuth.instance.currentUser;
    if (current != null) {
      _user = await _loadOrCreateProfile(current);
      await _normalizePremium();
      _listenUserDoc();
      // Load logs in background; don't block app start.
      _loadLogsFromFirestore();
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> _loadLogsFromFirestore() async {
    if (_user == null) return;
    try {
      final snap = await _db
          .collection('Logs')
          .where('userId', isEqualTo: _user!.id)
          .orderBy('scannedAt', descending: true)
          .get();
      _logs = snap.docs.map((d) {
        final data = d.data();
        return ScanLog.fromJson({
          'id': d.id,
          'wasteType': data['wasteType'],
          'material': data['material'],
          'recyclability': data['recyclability'],
          'points': data['points'],
          'tip': data['tip'],
          'scannedAt': data['scannedAt'],
        });
      }).toList();
      notifyListeners();
    } catch (_) {
      _logs = [];
      notifyListeners();
    }
  }

  void _listenUserDoc() {
    _userSub?.cancel();
    if (_user == null) return;
    _userSub = _db.collection('Users').doc(_user!.id).snapshots().listen((doc) {
      if (!doc.exists) return;
      final data = doc.data();
      if (data == null) return;
      final updated = AppUser.fromJson({...data, 'id': doc.id});
      _user = updated;
      if (!updated.isPremiumActive &&
          (updated.isPremium ||
              updated.subscriptionType != 'free' ||
              updated.subscriptionExpiryDate.isNotEmpty)) {
        _normalizePremium();
      }
      notifyListeners();
    });
  }

  Future<void> _normalizePremium() async {
    if (_user == null) return;
    if (_user!.isPremiumActive) {
      if (!_user!.isPremium) {
        final updated = _user!.copyWith(isPremium: true);
        await _saveUser(updated);
      }
      return;
    }
    if (_user!.isPremium ||
        _user!.subscriptionType != 'free' ||
        _user!.subscriptionExpiryDate.isNotEmpty) {
      final updated = _user!.copyWith(
        isPremium: false,
        subscriptionType: 'free',
        subscriptionExpiryDate: '',
      );
      await _saveUser(updated);
    }
  }

  int scansLast24h() {
    final since = DateTime.now().subtract(const Duration(hours: 24));
    return _logs.where((l) {
      final dt = DateTime.tryParse(l.scannedAt);
      if (dt == null) return false;
      return dt.isAfter(since);
    }).length;
  }

  bool canScan() {
    if (isPremium) return true;
    return scansLast24h() < kDailyFreeScanLimit;
  }

  Future<void> startSubscription(String type) async {
    if (_user == null) return;
    await _normalizePremium();
    if (_user!.isPremiumActive) {
      throw Exception('У вас уже активная подписка.');
    }
    final now = DateTime.now();
    final expiry = type == 'yearly'
        ? now.add(const Duration(days: 365))
        : now.add(const Duration(days: 30));
    final updated = _user!.copyWith(
      isPremium: true,
      subscriptionType: type,
      subscriptionExpiryDate: expiry.toIso8601String(),
    );
    await _saveUser(updated);
    final uid = _user!.id;
    if (!_premiumNotified.contains(uid)) {
      _premiumNotified.add(uid);
      await _addNotification(
        title: 'Subscription active',
        body: 'Your subscription is active until ${expiry.toLocal().toString().split(' ').first}.',
      );
    }
    notifyListeners();
  }

  Future<void> cancelPremium() async {
    if (_user == null) return;
    final updated = _user!.copyWith(
      isPremium: false,
      subscriptionType: 'free',
      subscriptionExpiryDate: '',
    );
    await _saveUser(updated);
    notifyListeners();
  }

  Future<void> _addNotification({
    required String title,
    required String body,
  }) async {
    if (_user == null) return;
    await _db.collection('Notifications').add({
      'userId': _user!.id,
      'title': title,
      'body': body,
      'createdAt': DateTime.now().toIso8601String(),
      'read': false,
    });
  }

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  Future<void> _saveUser(AppUser u) async {
    await _db.collection('Users').doc(u.id).set(u.toJson(), SetOptions(merge: true));
    _user = u;
  }

  Future<AppUser> _loadOrCreateProfile(User user) async {
    final doc = await _db.collection('Users').doc(user.uid).get();
    if (doc.exists) {
      return AppUser.fromJson(doc.data()!..['id'] = doc.id);
    }
    final profile = AppUser(
      id: user.uid,
      name: user.displayName ?? 'User',
      email: user.email ?? '',
      points: 0,
      level: 1,
      totalScans: 0,
      isPremium: false,
      subscriptionType: 'free',
      subscriptionExpiryDate: '',
      joinedAt: DateTime.now().toIso8601String(),
    );
    await _saveUser(profile);
    return profile;
  }

  Future<void> signIn(String email, String password) async {
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw Exception('Такого аккаунта не существует.');
      }
      _user = await _loadOrCreateProfile(user);
      await _normalizePremium();
      _listenUserDoc();
      await _loadLogsFromFirestore();
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('Такого аккаунта не существует.');
      }
      if (e.code == 'wrong-password') {
        throw Exception('Неверный пароль.');
      }
      if (e.code == 'invalid-email') {
        throw Exception('Неверный email.');
      }
      rethrow;
    }
  }

  Future<void> signUp(String name, String email, String password) async {
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw Exception('Регистрация не удалась.');
      }
      await user.updateDisplayName(name);
      final profile = AppUser(
        id: user.uid,
        name: name,
        email: email,
        points: 0,
        level: 1,
        totalScans: 0,
        isPremium: false,
        subscriptionType: 'free',
        subscriptionExpiryDate: '',
        joinedAt: DateTime.now().toIso8601String(),
      );
      await _saveUser(profile);
      await _normalizePremium();
      _listenUserDoc();
      _logs = [];
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw Exception('Такой аккаунт уже существует.');
      }
      if (e.code == 'weak-password') {
        throw Exception('Слишком простой пароль.');
      }
      if (e.code == 'invalid-email') {
        throw Exception('Неверный email.');
      }
      rethrow;
    }
  }

  Future<void> signInWithSocial({
    required String name,
    required String email,
    required String provider,
  }) async {
    throw Exception('Social sign-in should use Firebase credentials.');
  }

  Future<void> signInWithFirebaseUser(User user, {required String provider}) async {
    _user = await _loadOrCreateProfile(user);
    await _normalizePremium();
    _listenUserDoc();
    await _loadLogsFromFirestore();
    notifyListeners();
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    await _userSub?.cancel();
    _userSub = null;
    _user = null;
    _logs = [];
    notifyListeners();
  }

  Future<void> addScanLog(ScanLog log) async {
    if (_user == null) return;
    if (!isPremium && scansLast24h() >= kDailyFreeScanLimit) {
      throw Exception('Достигнут дневной лимит сканов для Free.');
    }
    final doc = _db.collection('Logs').doc();
    final storedLog = ScanLog(
      id: doc.id,
      wasteType: log.wasteType,
      material: log.material,
      recyclability: log.recyclability,
      points: log.points,
      tip: log.tip,
      scannedAt: log.scannedAt,
    );
    _logs.insert(0, storedLog);
    await doc.set({
      'userId': _user!.id,
      'wasteType': log.wasteType,
      'material': log.material,
      'recyclability': log.recyclability,
      'points': log.points,
      'tip': log.tip,
      'scannedAt': log.scannedAt,
    });
    final newPoints = _user!.points + log.points;
    final updated = _user!.copyWith(
      points: newPoints,
      level: AppUser.levelFromPoints(newPoints),
      totalScans: _user!.totalScans + 1,
    );
    await _saveUser(updated);
    notifyListeners();
  }

  Future<void> deleteScanLog(String logId) async {
    if (_user == null) return;
    _logs.removeWhere((l) => l.id == logId);
    await _db.collection('Logs').doc(logId).delete();
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage lang) async {
    _language = lang;
    final prefs = await _prefs();
    await prefs.setString(kLanguageKey, lang.name);
    notifyListeners();
  }
}

// =============================================================================
// APP ROOT
// =============================================================================

class SmartRecyclingApp extends StatefulWidget {
  const SmartRecyclingApp({super.key});

  @override
  State<SmartRecyclingApp> createState() => _SmartRecyclingAppState();
}

class _SmartRecyclingAppState extends State<SmartRecyclingApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (ctx, _) {
        if (_state.loading) {
          return const MaterialApp(
            home: Scaffold(
              backgroundColor: kBg,
              body: Center(
                child: CircularProgressIndicator(color: kGreen700),
              ),
            ),
          );
        }
        return MaterialApp(
          title: 'Smart Recycling',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: kGreen700,
              brightness: Brightness.light,
            ),
            fontFamily: 'Roboto',
            scaffoldBackgroundColor: kBg,
            appBarTheme: const AppBarTheme(
              backgroundColor: kBg,
              elevation: 0,
              foregroundColor: kGreen900,
            ),
          ),
          home: _state.user == null
              ? AuthScreen(state: _state)
              : MainShell(state: _state),
        );
      },
    );
  }
}

class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, this.size = 88});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: kGreen700,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(Icons.recycling, size: size * 0.5, color: Colors.white),
    );
  }
}

// =============================================================================
// AUTH SCREEN
// =============================================================================

class AuthScreen extends StatefulWidget {
  final AppState state;
  const AuthScreen({super.key, required this.state});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignIn = true;
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _loading = false;
  String _error = '';

  AppStrings get s => widget.state.s;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() { _error = ''; _loading = true; });
    try {
      if (_isSignIn) {
        await widget.state.signIn(
          _emailCtrl.text.trim(), _passCtrl.text,
        );
      } else {
        if (_nameCtrl.text.trim().isEmpty) {
          throw Exception('Please enter your name.');
        }
        await widget.state.signUp(
          _nameCtrl.text.trim(),
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() { _error = ''; _loading = true; });
    try {
      final gsi = GoogleSignIn(scopes: ['email', 'profile']);
      final account = await gsi.signIn();
      if (account == null) { setState(() => _loading = false); return; }
      final auth = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: auth.idToken,
        accessToken: auth.accessToken,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = result.user;
      if (user == null) {
        throw Exception('Google sign-in failed.');
      }
      await widget.state.signInWithFirebaseUser(user, provider: 'google');
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? 'Google sign-in failed.');
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('sign_in_failed') || msg.contains('10:')) {
        setState(() => _error = 'Google Sign-In не доступен на этом эмуляторе. Создай эмулятор с Google Play и перезапусти.');
      } else {
        setState(() => _error = msg);
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _appleSignIn() async {
    setState(() { _error = ''; _loading = true; });
    try {
      if (!Platform.isIOS) {
        throw Exception('Apple sign-in works only on iOS devices.');
      }
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final oauth = OAuthProvider('apple.com').credential(
        idToken: credential.identityToken,
        accessToken: credential.authorizationCode,
      );
      final authResult = await FirebaseAuth.instance.signInWithCredential(oauth);
      final user = authResult.user;
      if (user == null) {
        throw Exception('Apple sign-in failed.');
      }
      final name = [credential.givenName, credential.familyName]
          .where((s) => s != null && s.isNotEmpty)
          .join(' ');
      if (name.isNotEmpty && (user.displayName == null || user.displayName!.isEmpty)) {
        await user.updateDisplayName(name);
      }
      await widget.state.signInWithFirebaseUser(user, provider: 'apple');
    } catch (e) {
      if (e.toString().contains('canceled')) {
        setState(() => _loading = false);
        return;
      }
      setState(() =>
          _error = 'Apple sign-in failed. Requires iOS with entitlements.');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Language switcher ────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: AppLanguage.values.map((lang) {
                  final labels = {
                    AppLanguage.en: '🇬🇧 EN',
                    AppLanguage.ru: '🇷🇺 RU',
                    AppLanguage.kk: '🇰🇿 KK',
                  };
                  final active = widget.state.language == lang;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: GestureDetector(
                      onTap: () => widget.state.setLanguage(lang),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: active ? kGreen700 : kCard,
                          border: Border.all(
                            color: active ? kGreen700 : kBorder,
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          labels[lang]!,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: active ? Colors.white : kGreen900,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 36),

              // ── Logo & brand ─────────────────────────────────────────────
              Center(
                child: Column(children: [
                  const AppLogo(),
                  const SizedBox(height: 14),
                  Text(
                    s.appName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 26,
                      color: kGreen900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.tagline,
                    style: const TextStyle(fontSize: 14, color: kMuted),
                  ),
                ]),
              ),
              const SizedBox(height: 32),

              // ── Google button ────────────────────────────────────────────
              _SocialButton(
                icon: Icons.g_mobiledata,
                iconColor: const Color(0xFFEA4335),
                label: s.continueWithGoogle,
                onTap: _googleSignIn,
                loading: _loading,
              ),
              const SizedBox(height: 12),

              // ── Apple button ─────────────────────────────────────────────
              _SocialButton(
                icon: Icons.apple,
                iconColor: Colors.white,
                label: s.continueWithApple,
                onTap: _appleSignIn,
                loading: _loading,
                dark: true,
              ),
              const SizedBox(height: 24),

              // ── Divider ──────────────────────────────────────────────────
              Row(children: [
                const Expanded(child: Divider(color: kBorder)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    s.orContinueWith,
                    style: const TextStyle(color: kMuted, fontSize: 13),
                  ),
                ),
                const Expanded(child: Divider(color: kBorder)),
              ]),
              const SizedBox(height: 20),

              // ── Email / password card ────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kBorder),
                ),
                child: Column(children: [
                  // Tab toggle
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: kGreen100,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: _Tab(
                          label: s.signIn,
                          active: _isSignIn,
                          onTap: () => setState(() {
                            _isSignIn = true;
                            _error = '';
                          }),
                        ),
                      ),
                      Expanded(
                        child: _Tab(
                          label: s.signUp,
                          active: !_isSignIn,
                          onTap: () => setState(() {
                            _isSignIn = false;
                            _error = '';
                          }),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  if (!_isSignIn) ...[
                    _Field(
                      ctrl: _nameCtrl,
                      hint: s.name,
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 12),
                  ],

                  _Field(
                    ctrl: _emailCtrl,
                    hint: s.email,
                    icon: Icons.email_outlined,
                    type: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),

                  _Field(
                    ctrl: _passCtrl,
                    hint: s.password,
                    icon: Icons.lock_outline,
                    obscure: true,
                  ),

                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFEF9A9A)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline,
                            size: 16, color: Color(0xFFC62828)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFFC62828),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ],

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kGreen700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              _isSignIn ? s.signIn : s.createAccount,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;
  final bool loading;
  final bool dark;

  const _SocialButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    required this.loading,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: dark ? Colors.black : kCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: dark ? Colors.black : kBorder,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: dark ? Colors.white : kGreen900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _Tab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? kCard : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                  )
                ]
              : [],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: active ? kGreen900 : kMuted,
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final TextInputType type;
  final bool obscure;

  const _Field({
    required this.ctrl,
    required this.hint,
    required this.icon,
    this.type = TextInputType.text,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBF5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kBorder, width: 1.5),
      ),
      child: Row(children: [
        Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Icon(icon, color: kMuted, size: 18),
        ),
        Expanded(
          child: TextField(
            controller: ctrl,
            keyboardType: type,
            obscureText: obscure,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: kMuted, fontSize: 15),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 14,
              ),
            ),
            style: const TextStyle(fontSize: 15, color: kGreen900),
          ),
        ),
      ]),
    );
  }
}

// =============================================================================
// MAIN SHELL (Tab Navigation)
// =============================================================================

class MainShell extends StatefulWidget {
  final AppState state;
  const MainShell({super.key, required this.state});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final screens = [
      HomeScreen(state: widget.state),
      ScanScreen(state: widget.state),
      MapScreen(state: widget.state),
      ProfileScreen(state: widget.state),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        backgroundColor: kCard,
        indicatorColor: kGreen100,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home, color: kGreen700),
            label: s.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.qr_code_scanner_outlined),
            selectedIcon:
                const Icon(Icons.qr_code_scanner, color: kGreen700),
            label: s.scan,
          ),
          NavigationDestination(
            icon: const Icon(Icons.map_outlined),
            selectedIcon: const Icon(Icons.map, color: kGreen700),
            label: s.map,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person, color: kGreen700),
            label: s.profile,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// HOME SCREEN
// =============================================================================

class HomeScreen extends StatelessWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  double _levelProgress(int pts, int level) {
    const thresholds = [0, 100, 300, 600, 1000];
    if (level >= 5) return 1.0;
    final start = thresholds[level - 1];
    final end = thresholds[level];
    return ((pts - start) / (end - start)).clamp(0.0, 1.0);
  }

  int _ptsToNext(int pts, int level) {
    const thresholds = [100, 300, 600, 1000];
    if (level > thresholds.length) return 0;
    return thresholds[level - 1] - pts;
  }

  int _scansLastDays(int days) {
    final since = DateTime.now().subtract(Duration(days: days));
    return state.logs.where((l) {
      final dt = DateTime.tryParse(l.scannedAt);
      if (dt == null) return false;
      return dt.isAfter(since);
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final u = state.user!;
    final s = state.s;
    final progress = _levelProgress(u.points, u.level);
    final ptsToNext = _ptsToNext(u.points, u.level);
    final unlocked =
        kAchievements.where((a) => u.totalScans >= a.requiredScans).toList();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(children: [
                const AppLogo(size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '👋 ${u.name}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                                color: kGreen900,
                              ),
                            ),
                          ),
                          if (state.isPremium)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: const Color(0xFFF59E0B)),
                              ),
                              child: const Text(
                                'Premium',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        '${s.lvl} ${u.level} · ${u.points} pts',
                        style: const TextStyle(color: kMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 20),

              // Level progress card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: kGreen700,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${s.level} ${u.level}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          '${u.points} pts',
                          style: const TextStyle(
                            color: kGreen300,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: kGreen900,
                        valueColor:
                            const AlwaysStoppedAnimation(kGreen300),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ptsToNext > 0
                        ? Text(
                            '$ptsToNext pts to Level ${u.level + 1}',
                            style: const TextStyle(
                              color: kGreen300,
                              fontSize: 12,
                            ),
                          )
                        : const Text(
                            'Max Level! 🏆',
                            style:
                                TextStyle(color: kGreen300, fontSize: 12),
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Stats row
              Row(children: [
                Expanded(
                  child: _StatCard(
                    label: s.totalPoints,
                    value: '${u.points}',
                    icon: Icons.stars,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: s.totalScans,
                    value: '${u.totalScans}',
                    icon: Icons.qr_code_scanner,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: s.achievements,
                    value: '${unlocked.length}/${kAchievements.length}',
                    icon: Icons.emoji_events,
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              if (!state.isPremium) ...[
                _AdBanner(),
                const SizedBox(height: 20),
              ],
              if (state.isPremium)
                _AnalyticsCard(
                  weeklyScans: _scansLastDays(7),
                  monthlyScans: _scansLastDays(30),
                  totalScans: u.totalScans,
                )
              else
                _LockedAnalytics(
                  onUpgrade: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PremiumScreen(state: state),
                    ),
                  ),
                ),
              const SizedBox(height: 20),

              // Achievements
              Text(
                s.achievements,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: kGreen900,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: kAchievements.map((a) {
                  final isUnlocked = u.totalScans >= a.requiredScans;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isUnlocked
                          ? kGreen100
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isUnlocked
                            ? kGreen300
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          a.icon,
                          style: TextStyle(
                            fontSize: 28,
                            color: isUnlocked
                                ? null
                                : const Color(0xFF9CA3AF),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          a.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isUnlocked ? kGreen900 : kMuted,
                          ),
                        ),
                        if (isUnlocked)
                          const Text(
                            'Unlocked ✓',
                            style:
                                TextStyle(fontSize: 10, color: kGreen700),
                          ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Recent scans
              if (state.logs.isNotEmpty) ...[
                Text(
                  s.scanHistory,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: kGreen900,
                  ),
                ),
                const SizedBox(height: 12),
                ...state.logs.take(3).map((log) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LogCard(log: log, s: s),
                    )),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: kGreen500, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: kGreen900,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: kMuted)),
      ]),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  final int weeklyScans;
  final int monthlyScans;
  final int totalScans;

  const _AnalyticsCard({
    required this.weeklyScans,
    required this.monthlyScans,
    required this.totalScans,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analytics',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: kGreen900,
            ),
          ),
          const SizedBox(height: 12),
          _InfoRow(label: 'Last 7 days', value: '$weeklyScans scans'),
          _InfoRow(label: 'Last 30 days', value: '$monthlyScans scans'),
          _InfoRow(label: 'Total', value: '$totalScans scans'),
        ],
      ),
    );
  }
}

class _LockedAnalytics extends StatelessWidget {
  final VoidCallback onUpgrade;
  const _LockedAnalytics({required this.onUpgrade});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analytics (Premium)',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: kGreen900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Upgrade to see detailed stats and charts.',
            style: TextStyle(color: kMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kGreen700,
                foregroundColor: Colors.white,
              ),
              onPressed: onUpgrade,
              child: const Text('Upgrade to Premium'),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// SCAN SCREEN
// =============================================================================

class ScanScreen extends StatefulWidget {
  final AppState state;
  const ScanScreen({super.key, required this.state});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _scanning = false;
  WasteResult? _result;
  bool _added = false;

  Future<void> _scan() async {
    if (!widget.state.canScan()) {
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PremiumScreen(state: widget.state),
          ),
        );
      }
      return;
    }
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.camera);
    if (img == null) return;
    setState(() { _scanning = true; _result = null; _added = false; });
    await Future.delayed(const Duration(milliseconds: 1500));
    setState(() {
      _scanning = false;
      _result = classifyWaste(
        img.path,
        premium: widget.state.isPremium,
      );
    });
  }

  Future<void> _addToLog() async {
    final r = _result;
    if (r == null) return;
    final log = ScanLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      wasteType: r.wasteType,
      material: r.material,
      recyclability: r.recyclability,
      points: r.points,
      tip: r.tip,
      scannedAt: DateTime.now().toIso8601String(),
    );
    try {
      await widget.state.addScanLog(log);
      if (!mounted) return;
      setState(() => _added = true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              s.scan,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 22,
                color: kGreen900,
              ),
            ),
            const SizedBox(height: 10),
            if (!widget.state.isPremium)
              _AdBanner(),
            const SizedBox(height: 12),
            if (!widget.state.isPremium)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Scans left today: ${kDailyFreeScanLimit - widget.state.scansLast24h()}',
                  style: const TextStyle(color: kMuted, fontSize: 12),
                ),
              ),
            _result == null
                ? _ScanPrompt(
                    scanning: _scanning,
                    label: _scanning ? s.scanning : s.tapToScan,
                    onTap: _scanning ? null : _scan,
                  )
                : _ResultView(
                    result: _result!,
                    s: s,
                    added: _added,
                    onAdd: _addToLog,
                    onReset: () =>
                        setState(() { _result = null; _added = false; }),
                  ),
          ],
        ),
      ),
    );
  }
}

class _ScanPrompt extends StatelessWidget {
  final bool scanning;
  final String label;
  final VoidCallback? onTap;

  const _ScanPrompt({
    required this.scanning,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 280,
        decoration: BoxDecoration(
          color: kGreen100,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kGreen300, width: 2),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (scanning)
                    const CircularProgressIndicator(color: kGreen700)
                  else
                    Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                        color: kGreen700,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),
                  const SizedBox(height: 14),
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: kGreen900,
                    ),
                  ),
                ],
              ),
            ),
            ..._scanCorners(),
          ],
        ),
      ),
    );
  }

  List<Widget> _scanCorners() {
    const size = 26.0;
    const border = BorderSide(color: kGreen700, width: 3);
    return [
      Positioned(
        top: -2,
        left: -2,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(border: Border(top: border, left: border)),
        ),
      ),
      Positioned(
        top: -2,
        right: -2,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(border: Border(top: border, right: border)),
        ),
      ),
      Positioned(
        bottom: -2,
        left: -2,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(border: Border(bottom: border, left: border)),
        ),
      ),
      Positioned(
        bottom: -2,
        right: -2,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(border: Border(bottom: border, right: border)),
        ),
      ),
    ];
  }
}

class _AdBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: const Row(
        children: [
          Icon(Icons.campaign, color: kMuted, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Ad: Go premium to remove ads',
              style: TextStyle(color: kMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  final WasteResult result;
  final AppStrings s;
  final bool added;
  final VoidCallback onAdd;
  final VoidCallback onReset;

  const _ResultView({
    required this.result,
    required this.s,
    required this.added,
    required this.onAdd,
    required this.onReset,
  });

  Color get _color {
    switch (result.recyclability) {
      case 'recyclable':       return kGreen500;
      case 'partlyRecyclable': return const Color(0xFFF59E0B);
      default:                 return kRed;
    }
  }

  String _label(AppStrings s) {
    switch (result.recyclability) {
      case 'recyclable':       return s.recyclable;
      case 'partlyRecyclable': return s.partlyRecyclable;
      default:                 return s.notRecyclable;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.result,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: kGreen900,
              ),
            ),
            const SizedBox(height: 16),

            // Recyclability badge
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: _color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _color.withValues(alpha: 0.4)),
              ),
              child: Text(
                _label(s),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _color,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                _InfoChip(
                  label: 'Confidence',
                  value: '${(result.confidence * 100).toStringAsFixed(0)}%',
                  color: kGreen700,
                ),
                const SizedBox(width: 8),
                if (result.advanced)
                  _InfoChip(
                    label: 'AI',
                    value: 'Advanced',
                    color: const Color(0xFF7C3AED),
                  )
                else
                  _InfoChip(
                    label: 'AI',
                    value: 'Basic',
                    color: kMuted,
                  ),
              ],
            ),
            const SizedBox(height: 12),

            _InfoRow(label: 'Waste Type', value: result.wasteType),
            _InfoRow(label: 'Material', value: result.material),
            const SizedBox(height: 12),

            // Points
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kGreen100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                const Icon(Icons.stars, color: kGreen700, size: 22),
                const SizedBox(width: 10),
                Text(
                  '+${result.points} ${s.pointsEarned}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: kGreen900,
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),

            // Tip
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDE7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDD835)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.tip,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF795548),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    result.tip,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF795548),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (!added)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kGreen700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: Text(
                  s.addToLog,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: kGreen100,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, color: kGreen700),
                    SizedBox(width: 8),
                    Text(
                      'Added to log!',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: kGreen700,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 10),
            TextButton(
              onPressed: onReset,
              child: Text(
                s.close,
                style: const TextStyle(color: kMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: kMuted, fontSize: 14)),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: kGreen900,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _InfoChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// =============================================================================
// MAP SCREEN
// =============================================================================

class MapScreen extends StatelessWidget {
  final AppState state;
  const MapScreen({super.key, required this.state});

  Future<void> _openMaps(RecyclingCenter c) async {
    final uri = Uri.parse('https://maps.google.com/?q=${c.lat},${c.lng}');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Text(
              s.recyclingCenters,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 22,
                color: kGreen900,
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: kCenters.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) {
                final c = kCenters[i];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: kGreen100,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.recycling,
                            color: kGreen700,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: kGreen900,
                                ),
                              ),
                              Text(
                                c.address,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: kMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: c.accepts
                            .map((a) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kGreen100,
                                    borderRadius:
                                        BorderRadius.circular(999),
                                    border:
                                        Border.all(color: kGreen300),
                                  ),
                                  child: Text(
                                    a,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: kGreen700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        const Icon(Icons.phone_outlined,
                            size: 14, color: kMuted),
                        const SizedBox(width: 4),
                        Text(
                          c.phone,
                          style: const TextStyle(
                            fontSize: 12,
                            color: kMuted,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: kGreen700,
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => _openMaps(c),
                          icon: const Icon(Icons.map_outlined, size: 16),
                          label: Text(
                            s.openInMaps,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ]),
                    ],
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

// =============================================================================
// PREMIUM SCREEN
// =============================================================================

class PremiumScreen extends StatelessWidget {
  final AppState state;
  const PremiumScreen({super.key, required this.state});

  Future<void> _upgrade(
    BuildContext context, {
    required String type,
  }) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Подтвердите оплату'),
        content: Text(
          type == 'yearly'
              ? 'Оплатить 10 000–15 000 ₸ за год Premium?'
              : 'Оплатить 1000–2000 ₸ за месяц Premium?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Оплатить'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (approved != true) return;
    try {
      await state.startSubscription(type);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Подписка активирована.')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = state.isPremium;
    final expiry = state.user?.expiryDate;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kGreen100,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kGreen300),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Premium Benefits',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: kGreen900,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text('• Advanced AI waste detection'),
                  Text('• Detailed analytics & charts'),
                  Text('• Unlimited scans'),
                  Text('• No ads'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _PlanCard(
              title: 'Monthly',
              price: '1000–2000 ₸ / month',
              actionLabel: 'Upgrade Monthly',
              onTap: () => _upgrade(context, type: 'monthly'),
              disabled: isPremium,
            ),
            const SizedBox(height: 12),
            _PlanCard(
              title: 'Yearly',
              price: '10,000–15,000 ₸ / year',
              actionLabel: 'Upgrade Yearly',
              onTap: () => _upgrade(context, type: 'yearly'),
              disabled: isPremium,
            ),
            if (isPremium) ...[
              if (expiry != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Active until ${expiry.toLocal().toString().split(' ').first}',
                  style: const TextStyle(color: kMuted),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kRed,
                  side: const BorderSide(color: kRed),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () async {
                  await state.cancelPremium();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Premium cancelled.')),
                    );
                    Navigator.pop(context);
                  }
                },
                child: const Text('Cancel Premium'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final String price;
  final String actionLabel;
  final VoidCallback onTap;
  final bool disabled;

  const _PlanCard({
    required this.title,
    required this.price,
    required this.actionLabel,
    required this.onTap,
    required this.disabled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: kGreen900,
            ),
          ),
          const SizedBox(height: 4),
          Text(price, style: const TextStyle(color: kMuted)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: disabled ? kMuted : kGreen700,
                foregroundColor: Colors.white,
              ),
              onPressed: disabled ? null : onTap,
              child: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// PROFILE SCREEN
// =============================================================================

class ProfileScreen extends StatelessWidget {
  final AppState state;
  const ProfileScreen({super.key, required this.state});

  void _confirmSignOut(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: Text(state.s.signOut),
        content: Text(state.s.confirmSignOut),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(state.s.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () { Navigator.pop(ctx); state.signOut(); },
            child: Text(state.s.confirm),
          ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = state.user!;
    final s = state.s;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.profile,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 22,
                  color: kGreen900,
                ),
              ),
              const SizedBox(height: 20),

              // User card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kBorder),
                ),
                child: Row(children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: kGreen700,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        u.name[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: kGreen900,
                          ),
                        ),
                        Text(
                          u.email,
                          style: const TextStyle(
                            color: kMuted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Joined ${_formatDate(u.joinedAt)}',
                          style: const TextStyle(
                            color: kMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 16),

              // Language switcher
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.language,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: kGreen900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: AppLanguage.values.map((lang) {
                        final labels = {
                          AppLanguage.en: '🇬🇧 English',
                          AppLanguage.ru: '🇷🇺 Русский',
                          AppLanguage.kk: '🇰🇿 Қазақша',
                        };
                        final active = state.language == lang;
                        return Expanded(
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 3),
                            child: GestureDetector(
                              onTap: () => state.setLanguage(lang),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: active
                                      ? kGreen700
                                      : const Color(0xFFF3F4F6),
                                  borderRadius:
                                      BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  labels[lang]!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: active
                                        ? Colors.white
                                        : kMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Premium
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.workspace_premium, color: kGreen700),
                        const SizedBox(width: 8),
                        Text(
                          'Premium',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: kGreen900,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: state.isPremium
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            state.isPremium ? 'Active' : 'Free',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: state.isPremium
                                  ? const Color(0xFF166534)
                                  : const Color(0xFF991B1B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'В месяц: 1000 – 2000 ₸\nВ год: 10,000 – 15,000 ₸ (со скидкой)',
                      style: TextStyle(color: kMuted, fontSize: 13),
                    ),
                    if (state.isPremium && u.expiryDate != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Active until ${_formatDate(u.expiryDate!.toIso8601String())}',
                        style: const TextStyle(color: kMuted, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kGreen700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PremiumScreen(state: state),
                          ),
                        ),
                        child: Text(
                          state.isPremium ? 'Manage Premium' : 'Upgrade Now',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Scan history
              Text(
                s.scanHistory,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: kGreen900,
                ),
              ),
              const SizedBox(height: 12),

              if (state.logs.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      s.noScansYet,
                      style: const TextStyle(color: kMuted),
                    ),
                  ),
                )
              else
                ...state.logs.map(
                  (log) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LogCard(
                      log: log,
                      s: s,
                      onDelete: () => state.deleteScanLog(log.id),
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // Sign out
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kRed,
                  side: const BorderSide(color: kRed),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _confirmSignOut(context),
                icon: const Icon(Icons.logout),
                label: Text(
                  s.signOut,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// LOG CARD (shared widget)
// =============================================================================

class _LogCard extends StatelessWidget {
  final ScanLog log;
  final AppStrings s;
  final VoidCallback? onDelete;

  const _LogCard({
    required this.log,
    required this.s,
    this.onDelete,
  });

  Color get _tagColor {
    switch (log.recyclability) {
      case 'recyclable':       return kGreen500;
      case 'partlyRecyclable': return const Color(0xFFF59E0B);
      default:                 return kRed;
    }
  }

  String get _tagLabel {
    switch (log.recyclability) {
      case 'recyclable':       return s.recyclable;
      case 'partlyRecyclable': return s.partlyRecyclable;
      default:                 return s.notRecyclable;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _tagColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.recycling, color: _tagColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                log.wasteType,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: kGreen900,
                ),
              ),
              const SizedBox(height: 4),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _tagColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _tagLabel,
                    style: TextStyle(
                      fontSize: 10,
                      color: _tagColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '+${log.points} pts',
                  style: const TextStyle(fontSize: 11, color: kMuted),
                ),
              ]),
            ],
          ),
        ),
        if (onDelete != null)
          IconButton(
            icon: const Icon(Icons.delete_outline, color: kMuted, size: 20),
            onPressed: onDelete,
          ),
      ]),
    );
  }
}
