// Keterbacaan teks mode gelap (2.9.45) — laporan user 20 Des 2026:
// "Saat mode dark tulisan angka nya kg kelihatan". Nominal pengeluaran
// TransactionTile dulu AppColors.black tetap sehingga nyaris tak
// terlihat di latar gelap. Sekarang mengikuti primaryTextColor:
// hitam di mode terang (persis seperti sebelumnya), putih di gelap.
// Nominal pemasukan tetap hijau di kedua mode.
import 'package:dasboardreport/app_state.dart';
import 'package:dasboardreport/models.dart';
import 'package:dasboardreport/theme.dart';
import 'package:dasboardreport/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  AppTransaction trx(String jenis) => AppTransaction(
    id: 1,
    profile: 'Test',
    jenis: jenis,
    tanggal: '2026-10-18',
    kategori: jenis == 'pemasukan' ? 'Gaji' : 'Belanja',
    keterangan: jenis == 'pemasukan' ? 'Gaji Oktober' : 'Beli Celana',
    nominal: 450000,
  );

  Future<Color> amountColor(
    WidgetTester tester, {
    required bool isDark,
    required String jenis,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(isDark: isDark),
        home: Scaffold(
          body: TransactionTile(trx: trx(jenis), state: AppState()),
        ),
      ),
    );
    // AnimatedTheme menganimasikan pergantian tema 200ms; tunggu
    // selesai supaya brightness yang terbaca tema tujuan.
    await tester.pump(const Duration(milliseconds: 300));
    final sign = jenis == 'pemasukan' ? '+' : '-';
    final text = tester.widget<Text>(
      find.textContaining('${sign}Rp'),
    );
    return text.style!.color!;
  }

  group('helper warna teks sadar-tema', () {
    testWidgets('terang = hitam/muted lama, gelap = putih/darkMuted', (
      tester,
    ) async {
      late Color primaryLight, mutedLight, primaryDark, mutedDark;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Builder(
            builder: (context) {
              primaryLight = primaryTextColor(context);
              mutedLight = mutedTextColor(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(isDark: true),
          home: Builder(
            builder: (context) {
              primaryDark = primaryTextColor(context);
              mutedDark = mutedTextColor(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      // Mode terang tidak berubah dari sebelum 2.9.45.
      expect(primaryLight, AppColors.black);
      expect(mutedLight, AppColors.muted);
      // Mode gelap terang terbaca.
      expect(primaryDark, AppColors.white);
      expect(primaryDark.computeLuminance(), greaterThan(0.8));
      expect(mutedDark, AppColors.darkMuted);
      expect(
        mutedDark.computeLuminance(),
        greaterThan(AppColors.muted.computeLuminance()),
      );
    });
  });

  group('nominal TransactionTile', () {
    testWidgets('pengeluaran: hitam di terang, putih di gelap', (
      tester,
    ) async {
      expect(
        await amountColor(tester, isDark: false, jenis: 'pengeluaran'),
        AppColors.black,
      );
      final dark = await amountColor(
        tester,
        isDark: true,
        jenis: 'pengeluaran',
      );
      expect(dark, AppColors.white);
      expect(dark.computeLuminance(), greaterThan(0.8));
    });

    testWidgets('pemasukan tetap hijau di kedua mode', (tester) async {
      expect(
        await amountColor(tester, isDark: false, jenis: 'pemasukan'),
        AppColors.green,
      );
      expect(
        await amountColor(tester, isDark: true, jenis: 'pemasukan'),
        AppColors.green,
      );
    });
  });
}
