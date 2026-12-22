import 'package:dasboardreport/budget.dart';
import 'package:dasboardreport/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit test Anggaran per Kategori (2.9.46) — fungsi murni di
/// lib/budget.dart.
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

  group('spentByCategoryForMonth', () {
    test('menjumlah pengeluaran per kategori pada bulan terpilih', () {
      final spent = spentByCategoryForMonth(
        [
          trx(tanggal: '2026-12-01', nominal: 50000),
          trx(tanggal: '2026-12-20', nominal: 25000),
          trx(tanggal: '2026-12-05', kategori: 'Transportasi', nominal: 100000),
        ],
        2026,
        12,
      );
      expect(spent, {'Makan & Minum': 75000, 'Transportasi': 100000});
    });

    test('bulan lain, pemasukan, dan tanggal rusak tidak ikut', () {
      final spent = spentByCategoryForMonth(
        [
          trx(tanggal: '2026-11-30', nominal: 999000),
          trx(tanggal: '2027-01-01', nominal: 888000),
          trx(jenis: 'pemasukan', tanggal: '2026-12-01', nominal: 5000000),
          trx(tanggal: 'bukan-tanggal', nominal: 777000),
          trx(tanggal: '2026-12-10', nominal: 10000),
        ],
        2026,
        12,
      );
      expect(spent, {'Makan & Minum': 10000});
    });

    test('bulan kosong -> map kosong', () {
      expect(spentByCategoryForMonth([], 2026, 12), isEmpty);
    });
  });

  group('budgetsForMonth', () {
    test('semua kategori standar tampil urut daftar aplikasi', () {
      final budgets = budgetsForMonth([], {}, 2026, 12);
      expect(
        budgets.map((b) => b.kategori).toList(),
        AppConstants.kategoriPengeluaran,
      );
      expect(budgets.every((b) => !b.hasLimit && b.spent == 0), isTrue);
    });

    test('batas + terpakai + persen + sisa terhitung', () {
      final budgets = budgetsForMonth(
        [trx(tanggal: '2026-12-03', nominal: 300000)],
        {'Makan & Minum': 1000000},
        2026,
        12,
      );
      final makan = budgets.firstWhere((b) => b.kategori == 'Makan & Minum');
      expect(makan.limit, 1000000);
      expect(makan.spent, 300000);
      expect(makan.percent, 30);
      expect(makan.remaining, 700000);
      expect(makan.status, BudgetStatus.safe);
    });

    test('kategori non-standar dari transaksi/batas ikut tampil', () {
      final budgets = budgetsForMonth(
        [trx(tanggal: '2026-12-03', kategori: 'Hobi', nominal: 50000)],
        {'Sedekah': 200000},
        2026,
        12,
      );
      final names = budgets.map((b) => b.kategori).toList();
      expect(
        names.sublist(0, AppConstants.kategoriPengeluaran.length),
        AppConstants.kategoriPengeluaran,
      );
      expect(names.sublist(AppConstants.kategoriPengeluaran.length), [
        'Hobi',
        'Sedekah',
      ]);
    });

    test('batas tidak valid di map dianggap belum diatur', () {
      final budgets = budgetsForMonth(
        [],
        {'Belanja': 0, 'Hiburan': -5000},
        2026,
        12,
      );
      for (final name in ['Belanja', 'Hiburan']) {
        final b = budgets.firstWhere((e) => e.kategori == name);
        expect(b.hasLimit, isFalse);
        expect(b.percent, isNull);
        expect(b.remaining, isNull);
        expect(b.status, BudgetStatus.none);
      }
    });
  });

  group('ambang status', () {
    CategoryBudget at(int spent, {int limit = 1000000}) =>
        CategoryBudget(kategori: 'Belanja', limit: limit, spent: spent);

    test('di bawah 80% aman, tepat 80% waspada', () {
      expect(at(799999).status, BudgetStatus.safe);
      expect(at(800000).status, BudgetStatus.warning);
      expect(at(800000).percent, 80);
    });

    test('99% waspada, tepat 100% lewat, di atasnya lewat + sisa negatif', () {
      expect(at(990000).status, BudgetStatus.warning);
      expect(at(1000000).status, BudgetStatus.over);
      expect(at(1000000).remaining, 0);
      expect(at(1250000).status, BudgetStatus.over);
      expect(at(1250000).percent, 125);
      expect(at(1250000).remaining, -250000);
    });
  });

  group('summarizeBudgets', () {
    test('total hanya dari kategori berbatas', () {
      final summary = summarizeBudgets([
        const CategoryBudget(
          kategori: 'Makan & Minum',
          limit: 1000000,
          spent: 900000,
        ),
        const CategoryBudget(
          kategori: 'Transportasi',
          limit: 500000,
          spent: 100000,
        ),
        // Tanpa batas: terpakainya tidak ikut total keseluruhan.
        const CategoryBudget(kategori: 'Hiburan', limit: null, spent: 999000),
      ]);
      expect(summary.totalLimit, 1500000);
      expect(summary.totalSpent, 1000000);
      expect(summary.budgetedCount, 2);
      expect(summary.remaining, 500000);
      expect(summary.status, BudgetStatus.safe);
    });

    test('belum ada anggaran -> hasBudget false, persen null', () {
      final summary = summarizeBudgets([
        const CategoryBudget(kategori: 'Belanja', limit: null, spent: 1000),
      ]);
      expect(summary.hasBudget, isFalse);
      expect(summary.percent, isNull);
      expect(summary.remaining, isNull);
      expect(summary.status, BudgetStatus.none);
    });
  });

  group('penyimpanan', () {
    test('kunci ter-namespace per profil + kategori', () {
      expect(
        budgetStorageKey('Daniel', 'Makan & Minum'),
        'budget_Daniel_Makan & Minum',
      );
      expect(
        budgetStorageKey('Daniel', 'Belanja'),
        isNot(budgetStorageKey('Keren', 'Belanja')),
      );
      expect(budgetKeyPrefix('Daniel'), 'budget_Daniel_');
    });

    test('parseBudgetLimit aman untuk nilai rusak/kosong', () {
      expect(parseBudgetLimit(1500000), 1500000);
      expect(parseBudgetLimit(1500000.0), 1500000);
      expect(parseBudgetLimit('1500000'), 1500000);
      expect(parseBudgetLimit('1.500.000'), 1500000);
      expect(parseBudgetLimit(null), isNull);
      expect(parseBudgetLimit(''), isNull);
      expect(parseBudgetLimit('abc'), isNull);
      expect(parseBudgetLimit(0), isNull);
      expect(parseBudgetLimit(-1000), isNull);
      expect(parseBudgetLimit(double.nan), isNull);
      expect(parseBudgetLimit(true), isNull);
    });
  });
}
