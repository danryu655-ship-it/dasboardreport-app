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

/// Tema kartu saldo (2.9.41): parsing/persistensi pilihan, fallback
/// nilai rusak ke Polos, gradasi turunan aksen, dan pratinjau pemilih
/// di Lainnya bisa diketuk.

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
    test('enam tema, default pertama Polos', () {
      expect(BalanceCardTheme.values.length, 6);
      expect(BalanceCardTheme.values.first, BalanceCardTheme.plain);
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
    test('selain Mesh gradasi aksen lama persis', () {
      for (final accent in AppAccent.options) {
        for (final theme in BalanceCardTheme.values) {
          if (theme == BalanceCardTheme.mesh) continue;
          expect(
            balanceCardGradientColors(theme, accent.color),
            balanceGradientColors(accent.color),
          );
        }
      }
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
                    height: 60,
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
      expect(find.byType(BalanceCardSurface), findsNWidgets(6));
      expect(find.text('Rp 845.795'), findsNWidgets(6));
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
      for (final label in [
        'Polos',
        'Gelombang',
        'Gelembung',
        'Garis Diagonal',
        'Bintang',
        'Mesh Warna',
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
    });
  });
}
