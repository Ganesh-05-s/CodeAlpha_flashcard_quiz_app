import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'service_provider.dart';

class SettingsState {
  final ThemeMode themeMode;
  final String language;

  SettingsState({
    required this.themeMode,
    required this.language,
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? language,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final isDark = prefs.getBool('is_dark_mode') ?? false;
    final lang = prefs.getString('language_code') ?? 'en';

    return SettingsState(
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      language: lang,
    );
  }

  Future<void> toggleTheme() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final isDarkNow = state.themeMode == ThemeMode.dark;
    final nextTheme = isDarkNow ? ThemeMode.light : ThemeMode.dark;

    state = state.copyWith(themeMode: nextTheme);
    await prefs.setBool('is_dark_mode', !isDarkNow);
  }

  Future<void> setLanguage(String code) async {
    final prefs = ref.read(sharedPreferencesProvider);
    state = state.copyWith(language: code);
    await prefs.setString('language_code', code);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(() {
  return SettingsNotifier();
});

// Localization dictionary utility for simple multilingual support
class AppLocale {
  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'welcome': 'Welcome back',
      'search_sets': 'Search flashcard sets...',
      'categories': 'Categories',
      'daily_streak': 'Daily Streak',
      'total_cards': 'Total Cards',
      'quizzes_done': 'Quizzes Done',
      'settings': 'Settings',
      'profile': 'Profile',
      'dark_mode': 'Dark Mode',
      'language': 'Language',
      'export': 'Export Flashcards (JSON)',
      'import': 'Import Flashcards (JSON)',
      'logout': 'Logout',
      'leaderboard': 'Leaderboard',
      'weekly': 'Weekly',
      'global': 'Global',
      'study': 'Study',
      'quiz': 'Quiz',
      'create_set': 'Create Flashcard Set',
      'edit_set': 'Edit Flashcard Set',
      'add_card': 'Add Card',
      'save': 'Save',
      'cancel': 'Cancel',
    },
    'ta': {
      'welcome': 'மீண்டும் வரவேற்கிறோம்',
      'search_sets': 'அட்டைகளைத் தேடுங்கள்...',
      'categories': 'பிரிவுகள்',
      'daily_streak': 'தினசரி தொடர்',
      'total_cards': 'மொத்த அட்டைகள்',
      'quizzes_done': 'முடித்த வினாடி வினாக்கள்',
      'settings': 'அமைப்புகள்',
      'profile': 'சுயவிவரம்',
      'dark_mode': 'இருண்ட பயன்முறை',
      'language': 'மொழி',
      'export': 'அட்டைகளை ஏற்றுமதி செய் (JSON)',
      'import': 'அட்டைகளை இறக்குமதி செய் (JSON)',
      'logout': 'வெளியேறு',
      'leaderboard': 'முன்னணி வரிசை',
      'weekly': 'வாராந்திர',
      'global': 'உலகளாவிய',
      'study': 'படிப்பு',
      'quiz': 'வினாடி வினா',
      'create_set': 'புதிய தொகுப்பு உருவாக்கு',
      'edit_set': 'தொகுப்பைத் திருத்து',
      'add_card': 'அட்டையைச் சேர்',
      'save': 'சேமி',
      'cancel': 'ரத்துசெய்',
    },
    'hi': {
      'welcome': 'सुस्वागतम',
      'search_sets': 'फ्लैशकार्ड सेट खोजें...',
      'categories': 'श्रेणियाँ',
      'daily_streak': 'दैनिक स्ट्रीक',
      'total_cards': 'कुल फ्लैशकार्ड',
      'quizzes_done': 'पूरे किए गए क्विज़',
      'settings': 'सेटिंग्स',
      'profile': 'प्रोफ़ाइल',
      'dark_mode': 'डार्क मोड',
      'language': 'भाषा',
      'export': 'फ्लैशकार्ड निर्यात (JSON)',
      'import': 'फ्लैशकार्ड आयात (JSON)',
      'logout': 'लॉगआउट',
      'leaderboard': 'लीडरबोर्ड',
      'weekly': 'साप्ताहिक',
      'global': 'वैश्विक',
      'study': 'अध्ययन',
      'quiz': 'क्विज़',
      'create_set': 'सेट बनाएं',
      'edit_set': 'सेट संपादित करें',
      'add_card': 'कार्ड जोड़ें',
      'save': 'सहेजें',
      'cancel': 'रद्द करें',
    }
  };

  static String translate(BuildContext context, String key, String languageCode) {
    return _localizedValues[languageCode]?[key] ?? key;
  }
}

extension BuildContextLocale on BuildContext {
  String tr(String key, WidgetRef ref) {
    final lang = ref.watch(settingsProvider).language;
    return AppLocale.translate(this, key, lang);
  }
}
