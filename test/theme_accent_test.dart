import 'package:dasboardreport/prefs.dart';
import 'package:dasboardreport/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Logika tema & warna aksen (2.9.34): pemetaan indeks aksen dan
/// persistensi pilihan gelap/aksen. Tidak menyentuh widget — murni logika.
void main() {
  group('AppAccent', () {
    test('punya 4 pilihan sesuai folderColors', () {
      expect(AppAccent.options.length, 4);
      expect(AppAccent.options.length, AppColors.folderColors.length);
      for (var i = 0; i < AppAccent.options.length; i++) {
        expect(AppAccent.options[i].color, AppColors.folderColors[i]);
      }
    });

    test('parseIndex menjepit nilai rusak ke 0..3', () {
      expect(AppAccent.parseIndex(null), 0);
      expect(AppAccent.parseIndex(0), 0);
      expect(AppAccent.parseIndex(3), 3);
      expect(AppAccent.parseIndex(-1), 0);
      expect(AppAccent.parseIndex(99), 3);
    });

    test('colorForIndex memetakan indeks ke warna aksen', () {
      expect(AppAccent.colorForIndex(0), AppColors.purple);
      expect(AppAccent.colorForIndex(1), AppColors.blue);
      expect(AppAccent.colorForIndex(2), AppColors.green);
      expect(AppAccent.colorForIndex(3), AppColors.orange);
      // Nilai rusak tidak throw — dijepit.
      expect(AppAccent.colorForIndex(99), AppColors.orange);
    });

    test('default aksen adalah Ungu (indeks 0)', () {
      expect(AppAccent.options[0].labelKey, 'accent_purple');
    });
  });

  group('PrefsHelper tema & aksen', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('mode tema default terang, tersimpan setelah diubah', () async {
      expect(await PrefsHelper.getThemeMode(), 'light');
      await PrefsHelper.setThemeMode('dark');
      expect(await PrefsHelper.getThemeMode(), 'dark');
      await PrefsHelper.setThemeMode('light');
      expect(await PrefsHelper.getThemeMode(), 'light');
    });

    test('indeks aksen default 0, tersimpan setelah diubah', () async {
      expect(await PrefsHelper.getAccentIndex(), 0);
      await PrefsHelper.setAccentIndex(2);
      expect(await PrefsHelper.getAccentIndex(), 2);
    });
  });
}
