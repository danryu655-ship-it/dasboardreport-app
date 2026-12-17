import 'package:dasboardreport/app_state.dart';
import 'package:dasboardreport/card_theme.dart';
import 'package:dasboardreport/holiday_effects.dart';
import 'package:dasboardreport/prefs.dart';
import 'package:dasboardreport/screens/more_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Efek animasi per hari raya (2.9.44): pemetaan tema -> efek,
/// toggle default menyala + persistensi, overlay hanya tampil saat
/// hari raya efektif dan toggle menyala, sakelar di Lainnya bekerja,
/// dan kelima painter ter-render tanpa error.
///
/// Catatan: overlay menganimasi terus selama terpasang, jadi test
/// widget di sini memakai pump berdurasi terbatas (bukan
/// pumpAndSettle) dan melepas overlay sebelum test berakhir.
void main() {
  group('holidayEffectForTheme', () {
    test('lima hari raya punya efeknya masing-masing', () {
      expect(
        holidayEffectForTheme(BalanceCardTheme.christmas),
        HolidayEffect.snow,
      );
      expect(
        holidayEffectForTheme(BalanceCardTheme.newYear),
        HolidayEffect.fireworks,
      );
      expect(
        holidayEffectForTheme(BalanceCardTheme.lunarNewYear),
        HolidayEffect.lanterns,
      );
      expect(
        holidayEffectForTheme(BalanceCardTheme.eid),
        HolidayEffect.eidStars,
      );
      expect(
        holidayEffectForTheme(BalanceCardTheme.independence),
        HolidayEffect.confetti,
      );
    });

    test('tema aksen dan Otomatis mentah tidak punya efek', () {
      for (final theme in BalanceCardTheme.accentThemes) {
        expect(holidayEffectForTheme(theme), isNull, reason: '$theme');
      }
      expect(holidayEffectForTheme(BalanceCardTheme.automatic), isNull);
    });
  });

  group('toggle Efek Hari Raya', () {
    test('prefs: default menyala, pilihan tersimpan', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      expect(await PrefsHelper.getHolidayEffectsEnabled(), isTrue);
      await PrefsHelper.setHolidayEffectsEnabled(false);
      expect(await PrefsHelper.getHolidayEffectsEnabled(), isFalse);
      await PrefsHelper.setHolidayEffectsEnabled(true);
      expect(await PrefsHelper.getHolidayEffectsEnabled(), isTrue);
    });

    test('AppState: default menyala, showHolidayEffects mengikuti '
        'tema + toggle', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = AppState();
      expect(state.holidayEffectsEnabled, isTrue);
      // Tema biasa: tidak tampil walau toggle menyala.
      expect(state.showHolidayEffects, isFalse);
      state.balanceCardTheme = BalanceCardTheme.christmas;
      expect(state.showHolidayEffects, isTrue);
      // Matikan: langsung tidak tampil dan tersimpan.
      await state.setHolidayEffectsEnabled(false);
      expect(state.showHolidayEffects, isFalse);
      expect(await PrefsHelper.getHolidayEffectsEnabled(), isFalse);
      await state.setHolidayEffectsEnabled(true);
      expect(state.showHolidayEffects, isTrue);
      expect(await PrefsHelper.getHolidayEffectsEnabled(), isTrue);
    });
  });

  group('overlay', () {
    // Cerminan pemasangan di home_shell: overlay hanya bila
    // showHolidayEffects.
    Widget harness(AppState state) {
      return ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              final s = context.watch<AppState>();
              return Stack(
                children: [
                  const Scaffold(body: SizedBox.expand()),
                  if (s.showHolidayEffects)
                    Positioned.fill(
                      child: HolidayEffectsOverlay(
                        theme: s.effectiveCardTheme,
                        dark: s.isDark,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
    }

    testWidgets('tampil saat hari raya + toggle menyala, hilang saat '
        'dimatikan', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = AppState()..balanceCardTheme = BalanceCardTheme.christmas;
      await tester.pumpWidget(harness(state));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(HolidayEffectsOverlay), findsOneWidget);
      // Animasi berjalan tanpa error selama beberapa detik.
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(HolidayEffectsOverlay), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Matikan toggle: overlay lepas seketika (ticker ikut berhenti).
      await state.setHolidayEffectsEnabled(false);
      await tester.pump();
      expect(find.byType(HolidayEffectsOverlay), findsNothing);
    });

    testWidgets('absen saat tema biasa walau toggle menyala', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = AppState(); // Polos + toggle menyala (default)
      await tester.pumpWidget(harness(state));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(HolidayEffectsOverlay), findsNothing);
      // Ganti ke hari raya manual: overlay muncul.
      await state.setBalanceCardTheme(BalanceCardTheme.eid);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(HolidayEffectsOverlay), findsOneWidget);
      // Balik ke tema biasa: overlay lepas.
      await state.setBalanceCardTheme(BalanceCardTheme.plain);
      await tester.pump();
      expect(find.byType(HolidayEffectsOverlay), findsNothing);
    });

    testWidgets('kelima efek ter-render tanpa error (terang + gelap)', (
      tester,
    ) async {
      for (final theme in [
        BalanceCardTheme.christmas,
        BalanceCardTheme.newYear,
        BalanceCardTheme.lunarNewYear,
        BalanceCardTheme.eid,
        BalanceCardTheme.independence,
      ]) {
        for (final dark in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              home: HolidayEffectsOverlay(theme: theme, dark: dark),
            ),
          );
          // Beberapa langkah waktu supaya fase ledakan petasan dan
          // gerakan partikel lain ikut tergambar.
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 700));
          }
          expect(tester.takeException(), isNull, reason: '$theme dark=$dark');
          // Lepas overlay (dispose ticker) sebelum lanjut.
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }
      }
    });
  });

  testWidgets('sakelar Efek Hari Raya di Lainnya mengganti + menyimpan', (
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
    await tester.ensureVisible(find.text('Efek Hari Raya'));
    await tester.pump();
    expect(find.text('Efek Hari Raya'), findsOneWidget);
    expect(state.holidayEffectsEnabled, isTrue);
    await tester.tap(find.text('Efek Hari Raya'));
    await tester.pump();
    expect(state.holidayEffectsEnabled, isFalse);
    expect(await PrefsHelper.getHolidayEffectsEnabled(), isFalse);
    await tester.tap(find.text('Efek Hari Raya'));
    await tester.pump();
    expect(state.holidayEffectsEnabled, isTrue);
    expect(await PrefsHelper.getHolidayEffectsEnabled(), isTrue);
  });
}
