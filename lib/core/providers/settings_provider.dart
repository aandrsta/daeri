import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../theme/app_text_styles.dart';
import '../theme/responsive.dart';

class SettingsProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  String _displayName = 'dini';
  String _nickname = '@dini.diary';
  String _avatarEmoji = '🌸';
  String _avatarImagePath = '';
  String _birthday = '2002-05-14';
  String _zodiac = 'taurus ♉';
  String _bio = 'soft days, warm matcha, and little thoughts kept safe here 🌸';
  List<String> _interests = [
    'journaling',
    'reading',
    'matcha hunting',
    'skincare',
    'stationery',
    'lo-fi playlists',
  ];
  List<String> _musicInterests = ['conan gray', 'niki', 'cozy lo-fi'];
  int _avatarEmojiColorValue = 0xFFF2C4CE; // default dustyRose
  String _themeModeStr = 'light'; // 'light' | 'dark' | 'system'
  AppFont _font = AppFont.nunito;
  AppFontWeight _fontWeight = AppFontWeight.bold;
  UiScalePreset _uiScalePreset = UiScalePreset.cozy;
  bool _appLockEnabled = false;
  String _appLockPin = '';
  bool _biometricEnabled = false;
  bool _allowEditDaets = false;

  String get displayName => _displayName;
  String get nickname => _nickname;
  String get avatarEmoji => _avatarEmoji;
  String get avatarImagePath => _avatarImagePath;
  int get avatarEmojiColorValue => _avatarEmojiColorValue;
  Color get avatarEmojiColor => Color(_avatarEmojiColorValue);
  String get birthday => _birthday;
  String get zodiac => _zodiac;
  String get bio => _bio;
  List<String> get interests => _interests;
  List<String> get musicInterests => _musicInterests;
  String get themeModeKey => _themeModeStr;
  AppFont get font => _font;
  AppFontWeight get fontWeight => _fontWeight;
  UiScalePreset get uiScalePreset => _uiScalePreset;
  double get uiScaleFactor => _uiScalePreset.factor;
  bool get appLockEnabled => _appLockEnabled && _appLockPin.length == 4;
  bool get biometricEnabled => _biometricEnabled;
  bool get allowEditDaets => _allowEditDaets;

  ThemeMode get themeMode => switch (_themeModeStr) {
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => ThemeMode.light,
  };

  Future<void> load() async {
    final db = await _db.database;
    final rows = await db.query('settings');
    final map = {
      for (final r in rows) r['key'] as String: r['value'] as String,
    };
    _displayName = map['display_name'] ?? 'dini';
    _nickname = map['nickname'] ?? '@dini.diary';
    _avatarEmoji = map['avatar_emoji'] ?? '🌸';
    _avatarImagePath = map['avatar_image_path'] ?? '';
    _birthday = map['birthday'] ?? '2002-05-14';
    _zodiac = map['zodiac'] ?? getZodiacFromBirthday(_birthday);
    _bio =
        map['bio'] ??
        'soft days, warm matcha, and little thoughts kept safe here 🌸';
    final loadedInterests = <String>[];
    if (map['interests'] != null) {
      loadedInterests.addAll(List<String>.from(jsonDecode(map['interests']!)));
    }
    // Seamlessly merge legacy hobbies into interests once so user data is kept.
    if (map['hobbies'] != null && map['hobbies_merged'] != 'true') {
      for (final h in List<String>.from(jsonDecode(map['hobbies']!))) {
        if (!loadedInterests.contains(h)) loadedInterests.add(h);
      }
      await _setSetting('interests', jsonEncode(loadedInterests));
      await _setSetting('hobbies_merged', 'true');
    }
    if (loadedInterests.isNotEmpty || map['interests'] != null) {
      _interests = loadedInterests;
    }
    if (map['music_interests'] != null) {
      _musicInterests = List<String>.from(jsonDecode(map['music_interests']!));
    }
    if (map['avatar_emoji_color'] != null) {
      _avatarEmojiColorValue =
          int.tryParse(map['avatar_emoji_color']!) ?? 0xFFF2C4CE;
    }
    final savedTheme = map['theme_mode'];
    if (savedTheme == 'light' ||
        savedTheme == 'dark' ||
        savedTheme == 'system') {
      _themeModeStr = savedTheme!;
    }
    _font = AppFont.values.firstWhere(
      (font) => font.name == map['font_style'],
      orElse: () => AppFont.nunito,
    );
    _fontWeight = AppFontWeight.values.firstWhere(
      (weight) => weight.name == map['font_weight'],
      orElse: () => AppFontWeight.bold,
    );
    _uiScalePreset = UiScalePreset.fromKey(map['ui_scale']);
    _appLockEnabled = map['app_lock_enabled'] == 'true';
    _appLockPin = map['app_lock_pin'] ?? '';
    _biometricEnabled = map['biometric_enabled'] == 'true';
    _allowEditDaets = map['allow_edit_daets'] == 'true';
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    _themeModeStr = mode;
    await _setSetting('theme_mode', mode);
    notifyListeners();
  }

  Future<void> setFont(AppFont font) async {
    if (_font == font) return;
    _font = font;
    notifyListeners();
    await _setSetting('font_style', font.name);
  }

  Future<void> setFontWeight(AppFontWeight weight) async {
    if (_fontWeight == weight) return;
    _fontWeight = weight;
    notifyListeners();
    await _setSetting('font_weight', weight.name);
  }

  Future<void> setUiScale(UiScalePreset preset) async {
    if (_uiScalePreset == preset) return;
    _uiScalePreset = preset;
    notifyListeners();
    await _setSetting('ui_scale', preset.key);
  }

  Future<void> setAppLockPin(String pin) async {
    _appLockPin = pin;
    _appLockEnabled = pin.length == 4;
    await _setSetting('app_lock_pin', _appLockPin);
    await _setSetting('app_lock_enabled', _appLockEnabled.toString());
    notifyListeners();
  }

  Future<void> disableAppLock() async {
    _appLockEnabled = false;
    _biometricEnabled = false;
    await _setSetting('app_lock_enabled', 'false');
    await _setSetting('biometric_enabled', 'false');
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
    await _setSetting('biometric_enabled', enabled.toString());
    notifyListeners();
  }

  Future<void> setAllowEditDaets(bool enabled, {bool persist = true}) async {
    if (_allowEditDaets == enabled) return;
    _allowEditDaets = enabled;
    notifyListeners();
    if (persist) {
      await _setSetting('allow_edit_daets', enabled.toString());
    }
  }

  bool verifyPin(String pin) => _appLockPin.isNotEmpty && pin == _appLockPin;

  Future<void> updateProfile({
    required String displayName,
    required String nickname,
    String? avatarEmoji,
    int? avatarEmojiColorValue,
    String? avatarImagePath,
    required String birthday,
    required String zodiac,
    required String bio,
    required List<String> interests,
    required List<String> musicInterests,
  }) async {
    _displayName = displayName;
    _nickname = nickname.startsWith('@') ? nickname : '@$nickname';
    if (avatarEmoji != null && avatarEmoji.isNotEmpty) {
      _avatarEmoji = avatarEmoji;
    }
    if (avatarEmojiColorValue != null) {
      _avatarEmojiColorValue = avatarEmojiColorValue;
    }
    if (avatarImagePath != null) {
      _avatarImagePath = avatarImagePath;
    }
    _birthday = birthday;
    _zodiac = zodiac;
    _bio = bio;
    _interests = interests;
    _musicInterests = musicInterests;
    notifyListeners();

    await _setSetting('display_name', _displayName);
    await _setSetting('nickname', _nickname);
    await _setSetting('avatar_emoji', _avatarEmoji);
    await _setSetting('avatar_emoji_color', _avatarEmojiColorValue.toString());
    await _setSetting('avatar_image_path', _avatarImagePath);
    await _setSetting('birthday', _birthday);
    await _setSetting('zodiac', _zodiac);
    await _setSetting('bio', _bio);
    await _setSetting('interests', jsonEncode(_interests));
    await _setSetting('hobbies_merged', 'true');
    await _setSetting('music_interests', jsonEncode(_musicInterests));
  }

  Future<void> updateDisplayName(String name) async {
    _displayName = name;
    await _setSetting('display_name', name);
    notifyListeners();
  }

  static String getZodiacFromBirthday(String birthday) {
    final parts = birthday.split('-');
    if (parts.length != 3) return '';
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (month == null || day == null) return '';

    if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) {
      return 'Aries ♈';
    }
    if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) {
      return 'Taurus ♉';
    }
    if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) {
      return 'Gemini ♊';
    }
    if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) {
      return 'Cancer ♋';
    }
    if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) return 'Leo ♌';
    if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) {
      return 'Virgo ♍';
    }
    if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) {
      return 'Libra ♎';
    }
    if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) {
      return 'Scorpio ♏';
    }
    if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) {
      return 'Sagittarius ♐';
    }
    if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) {
      return 'Capricorn ♑';
    }
    if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) {
      return 'Aquarius ♒';
    }
    return 'Pisces ♓';
  }

  Future<void> _setSetting(String key, String value) async {
    final db = await _db.database;
    await db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

