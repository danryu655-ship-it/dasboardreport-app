import 'package:shared_preferences/shared_preferences.dart';

import 'budget.dart';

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

  // ---------- Anggaran per kategori (2.9.46) ----------
  /// Semua batas anggaran milik satu profil: kategori -> nominal.
  /// Kunci `budget_<profil>_<kategori>` (lihat budget.dart); nilai
  /// rusak/kosong dilewati (dianggap belum diatur). Lokal saja —
  /// TIDAK ikut sinkronisasi Supabase/Google Sheets.
  static Future<Map<String, int>> getBudgets(String profile) async {
    final prefs = await _prefs;
    final prefix = budgetKeyPrefix(profile);
    final result = <String, int>{};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(prefix)) continue;
      final limit = parseBudgetLimit(prefs.get(key));
      if (limit != null) result[key.substring(prefix.length)] = limit;
    }
    return result;
  }

  /// Simpan batas anggaran satu kategori. Nominal <= 0 = hapus
  /// pengaturan anggaran kategori itu (kembali belum diatur).
  static Future<void> setBudget(
    String profile,
    String kategori,
    int limit,
  ) async {
    final prefs = await _prefs;
    final key = budgetStorageKey(profile, kategori);
    if (limit <= 0) {
      await prefs.remove(key);
    } else {
      await prefs.setInt(key, limit);
    }
  }

  /// Hapus semua anggaran milik satu profil (profil dihapus).
  static Future<void> removeBudgets(String profile) async {
    final prefs = await _prefs;
    final prefix = budgetKeyPrefix(profile);
    for (final key in prefs.getKeys().where((k) => k.startsWith(prefix))) {
      await prefs.remove(key);
    }
  }

  /// Pindahkan anggaran saat profil diganti nama (seperti PIN).
  static Future<void> moveBudgets(String oldName, String newName) async {
    final budgets = await getBudgets(oldName);
    if (budgets.isEmpty) return;
    for (final e in budgets.entries) {
      await setBudget(newName, e.key, e.value);
    }
    await removeBudgets(oldName);
  }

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

  // ---------- ID profil (2.9.52) ----------
  static String _profileIdKey(String profile) => 'profile_id_$profile';

  /// ID pendek profil (4 karakter, lihat profile_id.dart). null =
  /// profil lama yang belum diberi ID. Lokal saja — TIDAK ikut
  /// sinkronisasi Supabase/Google Sheets.
  static Future<String?> getProfileId(String profile) async =>
      (await _prefs).getString(_profileIdKey(profile));

  static Future<void> setProfileId(String profile, String id) async =>
      (await _prefs).setString(_profileIdKey(profile), id);

  /// Semua ID profil yang tersimpan: nama profil -> ID.
  static Future<Map<String, String>> getAllProfileIds() async {
    final prefs = await _prefs;
    final result = <String, String>{};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith('profile_id_')) continue;
      final id = prefs.getString(key);
      if (id != null) result[key.substring('profile_id_'.length)] = id;
    }
    return result;
  }

  /// Hapus ID satu profil (profil dihapus).
  static Future<void> removeProfileId(String profile) async =>
      (await _prefs).remove(_profileIdKey(profile));

  /// Pindahkan ID saat profil diganti nama (seperti PIN/anggaran) —
  /// ID tidak berubah walau nama berubah.
  static Future<void> moveProfileId(String oldName, String newName) async {
    final prefs = await _prefs;
    final id = prefs.getString(_profileIdKey(oldName));
    if (id != null) {
      await prefs.setString(_profileIdKey(newName), id);
      await prefs.remove(_profileIdKey(oldName));
    }
  }

  /// Reset preferensi yang terkait DATA (dipakai "Hapus Data", 2.9.35):
  /// profil aktif, waktu sync terakhir, SEMUA PIN profil, dan semua
  /// anggaran per kategori (2.9.46). Bahasa,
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
    final budgetKeys = prefs
        .getKeys()
        .where((k) => k.startsWith('budget_'))
        .toList();
    for (final key in budgetKeys) {
      await prefs.remove(key);
    }
    // ID profil (2.9.52) ikut ter-reset bersama data.
    final profileIdKeys = prefs
        .getKeys()
        .where((k) => k.startsWith('profile_id_'))
        .toList();
    for (final key in profileIdKeys) {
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

  // ---------- Kunci backup Sheets (2.9.52) ----------
  static const _kSheetsBackupKey = 'sheets_backup_key';

  /// Kunci bersama backup Google Sheets, diisi pengguna di layar Ekspor.
  /// Nilai benarnya hanya ada di Script Properties Apps Script
  /// (KUNCI_BACKUP) dan di perangkat ini — tidak tertanam di APK/repo.
  static Future<String> getSheetsBackupKey() async =>
      (await _prefs).getString(_kSheetsBackupKey) ?? '';

  static Future<void> setSheetsBackupKey(String key) async =>
      (await _prefs).setString(_kSheetsBackupKey, key.trim());
}
