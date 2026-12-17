import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan ringan — cerminan key localStorage web:
/// `dasboard_active_account`, `dasboard_lang`, `app_pin_<profil>`.
/// v1: 100% lokal. TIDAK ADA key untuk API_URL/API_KEY/GSHEET (scope v1).
class PrefsHelper {
  static const _kActiveProfile = 'active_profile';
  static const _kLang = 'lang';

  static String _pinKey(String profile) => 'pin_$profile';

  static Future<SharedPreferences> get _prefs async =>
      SharedPreferences.getInstance();

  static Future<String?> getActiveProfile() async =>
      (await _prefs).getString(_kActiveProfile);

  static Future<void> setActiveProfile(String name) async =>
      (await _prefs).setString(_kActiveProfile, name);

  static Future<String> getLang() async =>
      (await _prefs).getString(_kLang) ?? 'id';

  static Future<void> setLang(String lang) async =>
      (await _prefs).setString(_kLang, lang);

  // ---------- Tema & warna aksen (2.9.34) ----------
  static const _kThemeMode = 'theme_mode';
  static const _kAccentIndex = 'accent_index';

  /// 'light' / 'dark'. Nilai lain dianggap 'light'.
  static Future<String> getThemeMode() async =>
      (await _prefs).getString(_kThemeMode) ?? 'light';

  static Future<void> setThemeMode(String mode) async =>
      (await _prefs).setString(_kThemeMode, mode);

  /// Indeks warna aksen (0..3, lihat AppAccent.options). Default 0 (Ungu).
  static Future<int> getAccentIndex() async =>
      (await _prefs).getInt(_kAccentIndex) ?? 0;

  static Future<void> setAccentIndex(int index) async =>
      (await _prefs).setInt(_kAccentIndex, index);

  // ---------- Tema kartu saldo (2.9.41) ----------
  static const _kBalanceCardTheme = 'balance_card_theme';

  /// Storage key tema kartu saldo (lihat BalanceCardTheme di
  /// card_theme.dart). null = belum pernah memilih -> Polos.
  /// Nilai tidak dikenal ditangani BalanceCardTheme.parse (jatuh ke
  /// Polos), bukan di sini.
  static Future<String?> getBalanceCardTheme() async =>
      (await _prefs).getString(_kBalanceCardTheme);

  static Future<void> setBalanceCardTheme(String storageKey) async =>
      (await _prefs).setString(_kBalanceCardTheme, storageKey);

  // ---------- Efek animasi hari raya (2.9.44) ----------
  static const _kHolidayEffectsEnabled = 'holiday_effects_enabled';

  /// Efek animasi hari raya menyala? Default MENYALA — belum pernah
  /// memilih berarti true.
  static Future<bool> getHolidayEffectsEnabled() async =>
      (await _prefs).getBool(_kHolidayEffectsEnabled) ?? true;

  static Future<void> setHolidayEffectsEnabled(bool enabled) async =>
      (await _prefs).setBool(_kHolidayEffectsEnabled, enabled);

  static Future<String?> getPin(String profile) async =>
      (await _prefs).getString(_pinKey(profile));

  static Future<void> setPin(String profile, String pin) async =>
      (await _prefs).setString(_pinKey(profile), pin);

  static Future<void> removePin(String profile) async =>
      (await _prefs).remove(_pinKey(profile));

  /// Pindahkan PIN saat profil diganti nama (cerminan web).
  static Future<void> movePin(String oldName, String newName) async {
    final prefs = await _prefs;
    final pin = prefs.getString(_pinKey(oldName));
    if (pin != null) {
      await prefs.setString(_pinKey(newName), pin);
      await prefs.remove(_pinKey(oldName));
    }
  }

  /// Reset preferensi yang terkait DATA (dipakai "Hapus Data", 2.9.35):
  /// profil aktif, waktu sync terakhir, dan SEMUA PIN profil. Bahasa,
  /// tema, warna aksen, tema kartu saldo, dan toggle efek hari raya
  /// BUKAN data — sengaja dipertahankan.
  static Future<void> clearDataPreferences() async {
    final prefs = await _prefs;
    await prefs.remove(_kActiveProfile);
    await prefs.remove(_kLastSyncAt);
    final pinKeys = prefs.getKeys().where((k) => k.startsWith('pin_')).toList();
    for (final key in pinKeys) {
      await prefs.remove(key);
    }
  }

  // ---------- Sinkronisasi cloud ----------
  static const _kLastSyncAt = 'last_sync_at';

  /// Waktu sinkronisasi Supabase terakhir (ms epoch). null = belum pernah.
  static Future<int?> getLastSyncAt() async =>
      (await _prefs).getInt(_kLastSyncAt);

  static Future<void> setLastSyncAt(int value) async =>
      (await _prefs).setInt(_kLastSyncAt, value);
}
