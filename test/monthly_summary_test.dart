import 'package:dasboardreport/app_state.dart';
import 'package:dasboardreport/models.dart';
import 'package:dasboardreport/monthly_summary.dart';
import 'package:dasboardreport/screens/monthly_summary_screen.dart';
import 'package:dasboardreport/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Unit test agregasi Ringkasan Bulanan (2.9.40) — fungsi murni di
/// lib/monthly_summary.dart.
void main() {
  var nextId = 1;
  AppTransaction trx({
    String jenis = 'pengeluaran',
    required String tanggal,
    String kategori = 'Makan & Minum',
    required int nominal,
  }) {
    return AppTransaction(
      id: nextId++,
      profile: 'Daniel',
      jenis: jenis,
      tanggal: tanggal,
      kategori: kategori,
      keterangan: 'test',
      nominal: nominal,
    );
  }

  group('addMonths / isMonthAfter', () {
    test('mundur lintas tahun', () {
      expect(addMonths(2026, 1, -1), (2025, 12));
      expect(addMonths(2026, 3, -5), (2025, 10));
    });

    test('maju lintas tahun', () {
      expect(addMonths(2026, 12, 1), (2027, 1));
      expect(addMonths(2026, 7, 6), (2027, 1));
    });

    test('isMonthAfter', () {
      expect(isMonthAfter(2027, 1, 2026, 12), isTrue);
      expect(isMonthAfter(2026, 12, 2026, 12), isFalse);
      expect(isMonthAfter(2026, 11, 2026, 12), isFalse);
    });
  });

  group('summaryForMonth', () {
    test('menjumlah pemasukan dan pengeluaran bulan itu saja', () {
      final data = [
        trx(jenis: 'pemasukan', tanggal: '2026-12-01', nominal: 5000000),
        trx(jenis: 'pemasukan', tanggal: '2026-12-15', nominal: 500000),
        trx(tanggal: '2026-12-02', nominal: 200000),
        trx(tanggal: '2026-11-30', nominal: 999000), // bulan lain
        trx(jenis: 'pemasukan', tanggal: '2027-01-01', nominal: 7000000),
      ];
      final s = summaryForMonth(data, 2026, 12);
      expect(s.pemasukan, 5500000);
      expect(s.pengeluaran, 200000);
      expect(s.selisih, 5300000);
    });

    test('bulan kosong = semua nol', () {
      final s = summaryForMonth(const [], 2026, 12);
      expect(s, const MonthSummary(year: 2026, month: 12));
      expect(s.selisih, 0);
    });

    test('jenis selain pemasukan/pengeluaran diabaikan', () {
      final data = [
        trx(jenis: 'transfer', tanggal: '2026-12-10', nominal: 1000000),
        trx(jenis: 'split', tanggal: '2026-12-10', nominal: 50000),
        trx(tanggal: '2026-12-10', nominal: 25000),
      ];
      final s = summaryForMonth(data, 2026, 12);
      expect(s.pemasukan, 0);
      expect(s.pengeluaran, 25000);
    });

    test('tanggal rusak diabaikan, tidak jatuh ke bulan berjalan', () {
      final data = [
        trx(jenis: 'pemasukan', tanggal: 'bukan-tanggal', nominal: 123000),
        trx(tanggal: '', nominal: 45000),
      ];
      final s = summaryForMonth(data, 2026, 12);
      expect(s.pemasukan, 0);
      expect(s.pengeluaran, 0);
    });
  });

  group('lastMonthsSummary', () {
    test('6 bulan termasuk bulan berjalan, urut lama ke baru', () {
      final data = [
        trx(jenis: 'pemasukan', tanggal: '2026-07-05', nominal: 100000),
        trx(tanggal: '2026-12-20', nominal: 30000),
      ];
      final months = lastMonthsSummary(data, now: DateTime(2026, 12, 17));
      expect(months.length, 6);
      expect(months.map((s) => (s.year, s.month)).toList(), [
        (2026, 7),
        (2026, 8),
        (2026, 9),
        (2026, 10),
        (2026, 11),
        (2026, 12),
      ]);
      expect(months.first.pemasukan, 100000);
      expect(months.last.pengeluaran, 30000);
      // Bulan di tengah tanpa transaksi tetap muncul dengan nol.
      expect(months[2], const MonthSummary(year: 2026, month: 9));
    });

    test('lintas tahun: jendela Agu 2026 - Jan 2027', () {
      final data = [
        trx(jenis: 'pemasukan', tanggal: '2026-08-01', nominal: 111000),
        trx(jenis: 'pemasukan', tanggal: '2027-01-01', nominal: 222000),
        trx(jenis: 'pemasukan', tanggal: '2026-07-31', nominal: 999000),
      ];
      final months = lastMonthsSummary(data, now: DateTime(2027, 1, 15));
      expect(months.map((s) => (s.year, s.month)).toList(), [
        (2026, 8),
        (2026, 9),
        (2026, 10),
        (2026, 11),
        (2026, 12),
        (2027, 1),
      ]);
      expect(months.first.pemasukan, 111000);
      expect(months.last.pemasukan, 222000);
      // Juli 2026 di luar jendela, tidak ikut terhitung di mana pun.
      expect(months.fold<int>(0, (s, m) => s + m.pemasukan), 333000);
    });

    test('tanpa transaksi sama sekali: 6 bulan nol', () {
      final months = lastMonthsSummary(const [], now: DateTime(2026, 12, 17));
      expect(months.length, 6);
      expect(
        months.every((s) => s.pemasukan == 0 && s.pengeluaran == 0),
        isTrue,
      );
    });
  });

  group('categoryExpensesForMonth', () {
    test('urut terbesar ke terkecil + persentase', () {
      final data = [
        trx(tanggal: '2026-12-01', kategori: 'Belanja', nominal: 300000),
        trx(tanggal: '2026-12-02', kategori: 'Makan & Minum', nominal: 100000),
        trx(tanggal: '2026-12-03', kategori: 'Makan & Minum', nominal: 100000),
        trx(tanggal: '2026-12-04', kategori: 'Transportasi', nominal: 500000),
        // Pemasukan dan bulan lain tidak ikut.
        trx(
          jenis: 'pemasukan',
          tanggal: '2026-12-05',
          kategori: 'Gaji',
          nominal: 9000000,
        ),
        trx(tanggal: '2026-11-04', kategori: 'Belanja', nominal: 777000),
      ];
      final result = categoryExpensesForMonth(data, 2026, 12);
      expect(result.map((c) => c.kategori).toList(), [
        'Transportasi',
        'Belanja',
        'Makan & Minum',
      ]);
      expect(result.map((c) => c.total).toList(), [500000, 300000, 200000]);
      expect(result[0].persen, closeTo(50.0, 0.001));
      expect(result[1].persen, closeTo(30.0, 0.001));
      expect(result[2].persen, closeTo(20.0, 0.001));
    });

    test('bulan kosong = daftar kosong (bukan NaN)', () {
      expect(categoryExpensesForMonth(const [], 2026, 12), isEmpty);
      final data = [
        trx(jenis: 'pemasukan', tanggal: '2026-12-01', nominal: 100000),
      ];
      expect(categoryExpensesForMonth(data, 2026, 12), isEmpty);
    });

    test('seri total sama: urut nama kategori A-Z', () {
      final data = [
        trx(tanggal: '2026-12-01', kategori: 'Transportasi', nominal: 100000),
        trx(tanggal: '2026-12-02', kategori: 'Belanja', nominal: 100000),
      ];
      final result = categoryExpensesForMonth(data, 2026, 12);
      expect(result.map((c) => c.kategori).toList(), [
        'Belanja',
        'Transportasi',
      ]);
    });
  });

  group('MonthlySummaryScreen (widget)', () {
    Future<void> pumpScreen(WidgetTester tester, AppState state) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const MonthlySummaryScreen(),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('data kosong: tampil rapi, tombol maju nonaktif', (
      tester,
    ) async {
      await pumpScreen(tester, AppState());
      expect(find.text('Ringkasan Bulanan'), findsOneWidget);
      expect(find.text('Belum ada pengeluaran di bulan ini.'), findsOneWidget);
      expect(
        find.text('Belum ada transaksi dalam 6 bulan terakhir.'),
        findsOneWidget,
      );
      // Bulan terpilih = bulan berjalan -> chevron kanan nonaktif.
      final next = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );
      expect(next.onPressed, isNull);
    });

    testWidgets('ada data bulan berjalan: kategori + selisih tampil', (
      tester,
    ) async {
      final now = DateTime.now();
      final iso = '${now.year}-${now.month.toString().padLeft(2, '0')}-10';
      final state = AppState()
        ..transactions = [
          trx(jenis: 'pemasukan', tanggal: iso, nominal: 1000000),
          trx(tanggal: iso, kategori: 'Belanja', nominal: 250000),
        ];
      await pumpScreen(tester, state);
      expect(find.text('Belanja'), findsOneWidget);
      expect(find.text('100.0%'), findsOneWidget);
      expect(find.text('Selisih'), findsOneWidget);
    });
  });
}
