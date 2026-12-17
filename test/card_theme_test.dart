import 'dart:math' as math;

import 'package:dasboardreport/app_state.dart';
import 'package:dasboardreport/card_theme.dart';
import 'package:dasboardreport/prefs.dart';
import 'package:dasboardreport/screens/more_screen.dart';
import 'package:dasboardreport/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tema kartu saldo (2.9.41 + hari raya/Otomatis 2.9.42 + aksen
/// efektif seluruh aplikasi 2.9.43): parsing/persistensi pilihan,
/// fallback nilai rusak ke Polos, gradasi turunan aksen + palet
/// hari raya, resolusi tanggal mode Otomatis, resolusi aksen
/// efektif, dan pratinjau pemilih di Lainnya bisa diketuk.

double _linearize(double s) =>
    s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();

double _contrast(Color a, Color b) {
  double luminance(Color c) =>
      0.2126 * _linearize(c.r) +
      0.7152 * _linearize(c.g) +
      0.0722 * _linearize(c.b);
  final hi = math.max(luminance(a), luminance(b));
  final lo = math.min(luminance(a), luminance(b));
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('BalanceCardTheme.parse', () {
    test('dua belas pilihan, default pertama Polos', () {
      expect(BalanceCardTheme.values.length, 12);
      expect(BalanceCardTheme.values.first, BalanceCardTheme.plain);
      expect(BalanceCardTheme.accentThemes.length, 6);
      expect(BalanceCardTheme.holidayThemes.length, 6);
    });

    test('storage key lama (2.9.41) tetap terbaca persis', () {
      expect(BalanceCardTheme.parse('plain'), BalanceCardTheme.plain);
      expect(BalanceCardTheme.parse('waves'), BalanceCardTheme.waves);
      expect(BalanceCardTheme.parse('bubbles'), BalanceCardTheme.bubbles);
      expect(BalanceCardTheme.parse('diagonal'), BalanceCardTheme.diagonal);
      expect(BalanceCardTheme.parse('stars'), BalanceCardTheme.stars);
      expect(BalanceCardTheme.parse('mesh'), BalanceCardTheme.mesh);
      expect(BalanceCardTheme.parse('christmas'), BalanceCardTheme.christmas);
      expect(
        BalanceCardTheme.parse('lunar_new_year'),
        BalanceCardTheme.lunarNewYear,
      );
      expect(BalanceCardTheme.parse('eid'), BalanceCardTheme.eid);
      expect(BalanceCardTheme.parse('new_year'), BalanceCardTheme.newYear);
      expect(
        BalanceCardTheme.parse('independence'),
        BalanceCardTheme.independence,
      );
      expect(BalanceCardTheme.parse('automatic'), BalanceCardTheme.automatic);
    });

    test('storage key tiap tema terparse balik ke tema itu', () {
      for (final theme in BalanceCardTheme.values) {
        expect(BalanceCardTheme.parse(theme.storageKey), theme);
      }
    });

    test('nilai kosong/tidak dikenal/rusak jatuh ke Polos', () {
      expect(BalanceCardTheme.parse(null), BalanceCardTheme.plain);
      expect(BalanceCardTheme.parse(''), BalanceCardTheme.plain);
      expect(BalanceCardTheme.parse('tema-aneh'), BalanceCardTheme.plain);
      expect(BalanceCardTheme.parse('WAVES'), BalanceCardTheme.plain);
      expect(BalanceCardTheme.parse('99'), BalanceCardTheme.plain);
    });
  });

  group('balanceCardGradientColors', () {
    test('tema aksen selain Mesh gradasi aksen lama persis', () {
      for (final accent in AppAccent.options) {
        for (final theme in BalanceCardTheme.accentThemes) {
          if (theme == BalanceCardTheme.mesh) continue;
          expect(
            balanceCardGradientColors(theme, accent.color),
            balanceGradientColors(accent.color),
          );
        }
      }
    });

    test('tema hari raya berpalet sendiri, tidak mengikuti aksen', () {
      const holiday = [
        BalanceCardTheme.christmas,
        BalanceCardTheme.lunarNewYear,
        BalanceCardTheme.eid,
        BalanceCardTheme.newYear,
        BalanceCardTheme.independence,
      ];
      final palettes = <String>{};
      for (final theme in holiday) {
        final colors = balanceCardGradientColors(theme, AppColors.purple);
        // Palet sama apa pun aksennya.
        expect(colors, balanceCardGradientColors(theme, AppColors.orange));
        // Bukan gradasi aksen, dan tiap tema paletnya beda.
        expect(colors, isNot(balanceGradientColors(AppColors.purple)));
        palettes.add(colors.map((c) => c.toARGB32()).join(','));
        for (final c in colors) {
          expect(_contrast(Colors.white, c), greaterThanOrEqualTo(4.0));
        }
      }
      expect(palettes.length, holiday.length);
    });

    test('Mesh: 4 warna turunan aksen, teks putih tetap terbaca', () {
      for (final accent in AppAccent.options) {
        final colors = balanceCardGradientColors(
          BalanceCardTheme.mesh,
          accent.color,
        );
        expect(colors.length, 4);
        expect(colors.toSet().length, 4);
        final accentLightness = HSLColor.fromColor(accent.color).lightness;
        for (final c in colors) {
          // Tidak lebih terang dari aksen dasar -> kontras teks putih
          // minimal sama seperti kartu lama.
          expect(
            HSLColor.fromColor(c).lightness,
            lessThanOrEqualTo(accentLightness),
          );
          expect(_contrast(Colors.white, c), greaterThanOrEqualTo(2.5));
        }
      }
    });
  });

  group('PrefsHelper tema kartu saldo', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test(
      'default belum memilih (null -> Polos), tersimpan setelah diubah',
      () async {
        expect(await PrefsHelper.getBalanceCardTheme(), isNull);
        expect(
          BalanceCardTheme.parse(await PrefsHelper.getBalanceCardTheme()),
          BalanceCardTheme.plain,
        );
        await PrefsHelper.setBalanceCardTheme(
          BalanceCardTheme.waves.storageKey,
        );
        expect(
          BalanceCardTheme.parse(await PrefsHelper.getBalanceCardTheme()),
          BalanceCardTheme.waves,
        );
      },
    );

    test('nilai rusak di penyimpanan jatuh ke Polos, tidak crash', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'balance_card_theme': 'rusak-total',
      });
      expect(
        BalanceCardTheme.parse(await PrefsHelper.getBalanceCardTheme()),
        BalanceCardTheme.plain,
      );
    });
  });

  group('resolveAutomaticCardTheme', () {
    BalanceCardTheme at(int y, int m, int d) =>
        resolveAutomaticCardTheme(DateTime(y, m, d));

    test('Natal 1–30 Des, Tahun Baru 31 Des–2 Jan', () {
      expect(at(2026, 11, 30), BalanceCardTheme.plain);
      expect(at(2026, 12, 1), BalanceCardTheme.christmas);
      expect(at(2026, 12, 25), BalanceCardTheme.christmas);
      expect(at(2026, 12, 30), BalanceCardTheme.christmas);
      expect(at(2026, 12, 31), BalanceCardTheme.newYear);
      expect(at(2027, 1, 1), BalanceCardTheme.newYear);
      expect(at(2027, 1, 2), BalanceCardTheme.newYear);
      expect(at(2027, 1, 3), BalanceCardTheme.plain);
    });

    test('Imlek H-7 s.d. H+14 (H 17 Feb 2026)', () {
      expect(at(2026, 2, 9), BalanceCardTheme.plain);
      expect(at(2026, 2, 10), BalanceCardTheme.lunarNewYear);
      expect(at(2026, 2, 17), BalanceCardTheme.lunarNewYear);
      expect(at(2026, 3, 3), BalanceCardTheme.lunarNewYear);
      expect(at(2026, 3, 4), BalanceCardTheme.plain);
    });

    test('Idul Fitri H-7 s.d. H+7 (H 21 Mar 2026)', () {
      expect(at(2026, 3, 13), BalanceCardTheme.plain);
      expect(at(2026, 3, 14), BalanceCardTheme.eid);
      expect(at(2026, 3, 21), BalanceCardTheme.eid);
      expect(at(2026, 3, 28), BalanceCardTheme.eid);
      expect(at(2026, 3, 29), BalanceCardTheme.plain);
    });

    test('Kemerdekaan 10–20 Agu', () {
      expect(at(2026, 8, 9), BalanceCardTheme.plain);
      expect(at(2026, 8, 10), BalanceCardTheme.independence);
      expect(at(2026, 8, 17), BalanceCardTheme.independence);
      expect(at(2026, 8, 20), BalanceCardTheme.independence);
      expect(at(2026, 8, 21), BalanceCardTheme.plain);
    });

    test('tumpang tindih Feb 2029: H terdekat yang menang', () {
      // Imlek H 13 Feb 2029 (jendela 6–27 Feb), Idul Fitri H 14 Feb
      // 2029 (jendela 7–21 Feb).
      expect(at(2029, 2, 5), BalanceCardTheme.plain);
      expect(at(2029, 2, 6), BalanceCardTheme.lunarNewYear);
      expect(at(2029, 2, 7), BalanceCardTheme.lunarNewYear);
      expect(at(2029, 2, 13), BalanceCardTheme.lunarNewYear);
      expect(at(2029, 2, 14), BalanceCardTheme.eid);
      expect(at(2029, 2, 20), BalanceCardTheme.eid);
      expect(at(2029, 2, 21), BalanceCardTheme.eid);
      expect(at(2029, 2, 22), BalanceCardTheme.lunarNewYear);
      expect(at(2029, 2, 27), BalanceCardTheme.lunarNewYear);
      expect(at(2029, 2, 28), BalanceCardTheme.plain);
    });

    test('di luar semua jendela kembali ke Polos', () {
      expect(at(2026, 6, 15), BalanceCardTheme.plain);
      expect(at(2027, 5, 1), BalanceCardTheme.plain);
      expect(at(2030, 2, 17), BalanceCardTheme.plain);
    });

    test('pilihan manual selalu menang atas Otomatis', () {
      final christmasDay = DateTime(2026, 12, 25);
      expect(
        effectiveBalanceCardTheme(BalanceCardTheme.waves, christmasDay),
        BalanceCardTheme.waves,
      );
      expect(
        effectiveBalanceCardTheme(BalanceCardTheme.eid, christmasDay),
        BalanceCardTheme.eid,
      );
      expect(
        effectiveBalanceCardTheme(BalanceCardTheme.automatic, christmasDay),
        BalanceCardTheme.christmas,
      );
      expect(
        effectiveBalanceCardTheme(
          BalanceCardTheme.automatic,
          DateTime(2026, 6, 15),
        ),
        BalanceCardTheme.plain,
      );
    });
  });

  group('aksen efektif seluruh aplikasi (2.9.43)', () {
    const holidays = [
      BalanceCardTheme.christmas,
      BalanceCardTheme.lunarNewYear,
      BalanceCardTheme.eid,
      BalanceCardTheme.newYear,
      BalanceCardTheme.independence,
    ];

    test('hanya lima hari raya yang isHoliday + punya aksen khas', () {
      for (final theme in BalanceCardTheme.values) {
        expect(theme.isHoliday, holidays.contains(theme), reason: '$theme');
        expect(
          holidayAccentColor(theme) != null,
          holidays.contains(theme),
          reason: '$theme',
        );
      }
    });

    test('aksen hari raya berbeda-beda dan kontras aman terang/gelap', () {
      final colors = holidays.map(holidayAccentColor).toSet();
      expect(colors.length, holidays.length);
      for (final theme in holidays) {
        final accent = holidayAccentColor(theme)!;
        // Cukup terbaca sebagai tombol/teks aksen di latar putih
        // maupun latar gelap aplikasi.
        expect(
          _contrast(accent, Colors.white),
          greaterThanOrEqualTo(3.2),
          reason: '$theme vs putih',
        );
        expect(
          _contrast(accent, AppColors.darkBg),
          greaterThanOrEqualTo(3.2),
          reason: '$theme vs gelap',
        );
      }
    });

    test('hari raya manual: aksen efektif warna hari raya itu', () {
      for (final theme in holidays) {
        final state = AppState()
          ..accentIndex =
              1 // Biru pilihan user
          ..balanceCardTheme = theme;
        expect(state.isHolidayThemeActive, isTrue, reason: '$theme');
        expect(state.effectiveAccentColor, holidayAccentColor(theme));
        expect(state.effectiveAccentColor, isNot(AppColors.blue));
        // Elemen ungu-tetap ikut warna hari raya.
        expect(state.themedPurple, holidayAccentColor(theme));
        // Pilihan Warna Kartu user tidak berubah/hilang.
        expect(state.accentColor, AppColors.blue);
      }
    });

    test('tema aksen mempertahankan Warna Kartu user persis', () {
      for (final theme in BalanceCardTheme.accentThemes) {
        final state = AppState()
          ..accentIndex =
              3 // Oranye pilihan user
          ..balanceCardTheme = theme;
        expect(state.isHolidayThemeActive, isFalse, reason: '$theme');
        expect(state.effectiveAccentColor, AppColors.orange);
        // Elemen ungu-tetap tetap ungu seperti 2.9.42.
        expect(state.themedPurple, AppColors.purple);
      }
    });

    test('Otomatis di dalam musim memakai aksen hari raya', () {
      Color at(DateTime date) => effectiveAccentColorFor(
        selected: BalanceCardTheme.automatic,
        userAccent: AppColors.blue,
        now: date,
      );
      expect(
        at(DateTime(2026, 12, 17)),
        holidayAccentColor(BalanceCardTheme.christmas),
      );
      expect(
        at(DateTime(2026, 12, 31)),
        holidayAccentColor(BalanceCardTheme.newYear),
      );
      expect(
        at(DateTime(2027, 2, 6)),
        holidayAccentColor(BalanceCardTheme.lunarNewYear),
      );
      expect(
        at(DateTime(2027, 3, 10)),
        holidayAccentColor(BalanceCardTheme.eid),
      );
      expect(
        at(DateTime(2026, 8, 17)),
        holidayAccentColor(BalanceCardTheme.independence),
      );
    });

    test('Otomatis di luar musim kembali ke Warna Kartu user', () {
      for (final date in [
        DateTime(2026, 6, 15),
        DateTime(2026, 1, 10),
        DateTime(2026, 10, 5),
      ]) {
        expect(
          effectiveAccentColorFor(
            selected: BalanceCardTheme.automatic,
            userAccent: AppColors.blue,
            now: date,
          ),
          AppColors.blue,
          reason: '$date',
        );
      }
    });

    test('tint latar hanya saat diminta, selain itu persis lama', () {
      final natal = holidayAccentColor(BalanceCardTheme.christmas)!;
      // Tanpa tint: latar sama persis dengan 2.9.42.
      expect(scaffoldBackgroundFor(isDark: false, accent: natal), Colors.white);
      expect(
        scaffoldBackgroundFor(isDark: true, accent: natal),
        AppColors.darkBg,
      );
      // Dengan tint: latar bergeser halus ke arah aksen hari raya,
      // tetap sangat muda di terang dan tetap gelap di gelap.
      final tinted = scaffoldBackgroundFor(
        isDark: false,
        accent: natal,
        tintBackground: true,
      );
      expect(tinted, isNot(Colors.white));
      expect(_contrast(tinted, Colors.black), greaterThan(10));
      final tintedDark = scaffoldBackgroundFor(
        isDark: true,
        accent: natal,
        tintBackground: true,
      );
      expect(tintedDark, isNot(AppColors.darkBg));
      expect(_contrast(tintedDark, Colors.white), greaterThan(10));
    });
  });

  group('widget tema kartu saldo', () {
    testWidgets('semua tema ter-render sebagai permukaan kartu', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                for (final theme in BalanceCardTheme.values)
                  SizedBox(
                    height: 36,
                    child: BalanceCardSurface(
                      theme: theme,
                      accent: AppColors.blue,
                      padding: const EdgeInsets.all(12),
                      child: const Text(
                        'Rp 845.795',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(BalanceCardSurface), findsNWidgets(12));
      expect(find.text('Rp 845.795'), findsNWidgets(12));
    });

    testWidgets('pemilih di Lainnya: ketuk pratinjau mengganti tema', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: MoreScreen()),
        ),
      );
      await tester.pump();
      expect(find.text('Tema Kartu Saldo'), findsOneWidget);
      expect(find.text('Tema Hari Raya'), findsOneWidget);
      for (final label in [
        'Polos',
        'Gelombang',
        'Gelembung',
        'Garis Diagonal',
        'Bintang',
        'Mesh Warna',
        'Natal',
        'Imlek',
        'Idul Fitri',
        'Tahun Baru',
        'Kemerdekaan',
        'Otomatis',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(state.balanceCardTheme, BalanceCardTheme.plain);
      await tester.tap(find.text('Gelombang'));
      await tester.pump();
      expect(state.balanceCardTheme, BalanceCardTheme.waves);
      expect(
        BalanceCardTheme.parse(await PrefsHelper.getBalanceCardTheme()),
        BalanceCardTheme.waves,
      );
      // Tema hari raya manual + Otomatis juga bisa dipilih & tersimpan.
      await tester.ensureVisible(find.text('Natal'));
      await tester.tap(find.text('Natal'));
      await tester.pump();
      expect(state.balanceCardTheme, BalanceCardTheme.christmas);
      await tester.ensureVisible(find.text('Otomatis'));
      await tester.tap(find.text('Otomatis'));
      await tester.pump();
      expect(state.balanceCardTheme, BalanceCardTheme.automatic);
      expect(
        BalanceCardTheme.parse(await PrefsHelper.getBalanceCardTheme()),
        BalanceCardTheme.automatic,
      );
    });

    testWidgets('petunjuk Warna Kartu hanya saat hari raya aktif', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = AppState()..balanceCardTheme = BalanceCardTheme.christmas;
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: MoreScreen()),
        ),
      );
      await tester.pump();
      expect(
        find.textContaining('Tema hari raya sedang aktif'),
        findsOneWidget,
      );
      // Ganti ke tema biasa: petunjuk hilang, aksen user berlaku lagi.
      await state.setBalanceCardTheme(BalanceCardTheme.plain);
      await tester.pump();
      expect(find.textContaining('Tema hari raya sedang aktif'), findsNothing);
      expect(state.effectiveAccentColor, state.accentColor);
    });
  });
}
