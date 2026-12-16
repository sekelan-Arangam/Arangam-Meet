import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

/// Persisted app-wide preferences: theme mode, language (en/ta), display name, token server URL.
class AppSettings extends ChangeNotifier {
  static const _kThemeKey = 'arangam_theme_dark';
  static const _kLocaleKey = 'arangam_locale';
  static const _kNameKey = 'arangam_display_name';
  static const _kServerKey = 'arangam_token_server_url';

  ThemeMode _themeMode = ThemeMode.dark;
  Locale _locale = const Locale('en');
  String _displayName = '';
  String _tokenServerUrl = AppConfig.defaultTokenServerUrl;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;
  Locale get locale => _locale;
  String get displayName => _displayName;
  String get tokenServerUrl => _tokenServerUrl;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final dark = prefs.getBool(_kThemeKey);
    if (dark != null) {
      _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    }
    final lang = prefs.getString(_kLocaleKey);
    if (lang == 'ta' || lang == 'en') {
      _locale = Locale(lang!);
    }
    _displayName = prefs.getString(_kNameKey) ?? '';
    final savedUrl = prefs.getString(_kServerKey);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      _tokenServerUrl = savedUrl.trim();
    }
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kThemeKey, isDark);
  }

  Future<void> toggleLanguage() async {
    _locale = _locale.languageCode == 'en'
        ? const Locale('ta')
        : const Locale('en');
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocaleKey, _locale.languageCode);
  }

  Future<void> setDisplayName(String name) async {
    _displayName = name.trim();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNameKey, _displayName);
  }

  Future<void> setTokenServerUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return;
    _tokenServerUrl = cleaned;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerKey, _tokenServerUrl);
  }
}
