import 'package:dasboardreport/screens/splash_screen.dart';
import 'package:dasboardreport/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Splash screen (2.9.36, meniru aplikasi Nihongo Santai): tampil
/// 30 detik sejak aplikasi dibuka, bisa di-skip dengan ketukan.
void main() {
  group('splashRemaining', () {
    test('baru dibuka: sisa 30 detik', () {
      final startedAt = DateTime(2026, 12, 2, 0, 0, 0);
      expect(
        splashRemaining(startedAt, startedAt),
        const Duration(seconds: 30),
      );
    });

    test('10 detik berlalu: sisa 20 detik', () {
      final startedAt = DateTime(2026, 12, 2, 0, 0, 0);
      expect(
        splashRemaining(startedAt, startedAt.add(const Duration(seconds: 10))),
        const Duration(seconds: 20),
      );
    });

    test('sudah lewat 30 detik: sisa nol (tidak negatif)', () {
      final startedAt = DateTime(2026, 12, 2, 0, 0, 0);
      expect(
        splashRemaining(startedAt, startedAt.add(const Duration(seconds: 40))),
        Duration.zero,
      );
    });
  });

  group('SplashScreen widget', () {
    testWidgets('menampilkan logo, nama, subjudul, dan petunjuk skip',
        (tester) async {
      var skipped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            accent: AppColors.purple,
            remaining: const Duration(seconds: 30),
            onSkip: () => skipped = true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('DasboardReports'), findsOneWidget);
      expect(find.text('Pemasukan, Pengeluaran & Tagihan'), findsOneWidget);
      expect(find.text('Ketuk untuk lanjut'), findsOneWidget);
      // Latar splash memakai warna aksen.
      final scaffold =
          tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppColors.purple);

      // Ketukan di mana saja memanggil onSkip.
      await tester.tap(find.text('DasboardReports'));
      expect(skipped, isTrue);
    });

    testWidgets('latar mengikuti aksen yang dipilih', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            accent: AppColors.green,
            remaining: const Duration(seconds: 30),
            onSkip: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final scaffold =
          tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppColors.green);
    });
  });
}
