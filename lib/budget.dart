import 'models.dart';

/// Anggaran bulanan per kategori pengeluaran (2.9.46) — fungsi murni,
/// tanpa akses DB/state/prefs, supaya bisa di-unit-test langsung.
///
/// Aturan:
/// - Anggaran adalah batas pengeluaran per kategori yang berlaku TETAP
///   tiap bulan (bukan per bulan berbeda) dan per profil aktif.
/// - Terpakai = total transaksi 'pengeluaran' kategori itu pada bulan
///   yang dipilih. Pemasukan tidak ikut; tanggal tidak valid diabaikan
///   (sama seperti monthly_summary.dart — tidak mengarang bulan).
/// - Status ambang: aman < 80%, waspada 80–99%, lewat >= 100%.
/// - Nominal anggaran 0/kosong/rusak = belum diatur (null).

/// Status pemakaian anggaran satu kategori.
enum BudgetStatus {
  /// Belum ada batas anggaran untuk kategori ini.
  none,

  /// Terpakai < 80% dari batas.
  safe,

  /// Terpakai 80–99% dari batas.
  warning,

  /// Terpakai >= 100% dari batas.
  over,
}

/// Ambang waspada (persen terpakai).
const double budgetWarningPercent = 80;

/// Ambang lewat anggaran (persen terpakai).
const double budgetOverPercent = 100;

/// Anggaran satu kategori pada satu bulan.
class CategoryBudget {
  final String kategori;

  /// Batas bulanan (Rupiah). null = belum diatur.
  final int? limit;

  /// Total pengeluaran kategori ini pada bulan terpilih (Rupiah).
  final int spent;

  const CategoryBudget({
    required this.kategori,
    required this.limit,
    required this.spent,
  });

  bool get hasLimit => limit != null && limit! > 0;

  /// Persen terpakai dari batas (bisa > 100). null bila belum diatur.
  double? get percent => hasLimit ? spent / limit! * 100 : null;

  /// Sisa anggaran (negatif bila lewat). null bila belum diatur.
  int? get remaining => hasLimit ? limit! - spent : null;

  BudgetStatus get status {
    final p = percent;
    if (p == null) return BudgetStatus.none;
    if (p >= budgetOverPercent) return BudgetStatus.over;
    if (p >= budgetWarningPercent) return BudgetStatus.warning;
    return BudgetStatus.safe;
  }

  @override
  bool operator ==(Object other) =>
      other is CategoryBudget &&
      other.kategori == kategori &&
      other.limit == limit &&
      other.spent == spent;

  @override
  int get hashCode => Object.hash(kategori, limit, spent);

  @override
  String toString() =>
      'CategoryBudget($kategori, batas: $limit, terpakai: $spent)';
}

/// Total terpakai per kategori pada satu bulan (pengeluaran saja).
/// Kategori tanpa pengeluaran bulan itu tidak muncul di map.
Map<String, int> spentByCategoryForMonth(
  List<AppTransaction> transactions,
  int year,
  int month,
) {
  final perKategori = <String, int>{};
  for (final t in transactions) {
    if (t.jenis != 'pengeluaran') continue;
    final d = DateTime.tryParse(t.tanggal);
    if (d == null || d.year != year || d.month != month) continue;
    perKategori[t.kategori] = (perKategori[t.kategori] ?? 0) + t.nominal;
  }
  return perKategori;
}

/// Daftar anggaran semua kategori untuk satu bulan.
///
/// Urutan: kategori standar aplikasi ([AppConstants.kategoriPengeluaran])
/// sesuai urutan daftarnya, lalu kategori lain yang muncul di transaksi
/// bulan itu atau punya batas tersimpan (data lama/impor) urut A-Z —
/// supaya tidak ada pengeluaran/batas yang hilang dari layar.
List<CategoryBudget> budgetsForMonth(
  List<AppTransaction> transactions,
  Map<String, int> limits,
  int year,
  int month,
) {
  final spent = spentByCategoryForMonth(transactions, year, month);
  final standard = AppConstants.kategoriPengeluaran;
  final extras = <String>{
    ...spent.keys.where((k) => !standard.contains(k)),
    ...limits.keys.where((k) => !standard.contains(k)),
  }.toList()..sort();
  return [
    for (final kategori in [...standard, ...extras])
      CategoryBudget(
        kategori: kategori,
        limit: parseBudgetLimit(limits[kategori]),
        spent: spent[kategori] ?? 0,
      ),
  ];
}

/// Ringkasan keseluruhan: total batas vs total terpakai HANYA dari
/// kategori yang punya batas (kategori tanpa batas tidak ikut, supaya
/// persen keseluruhan jujur terhadap anggaran yang diatur).
class BudgetSummary {
  final int totalLimit;
  final int totalSpent;

  /// Jumlah kategori yang punya batas.
  final int budgetedCount;

  const BudgetSummary({
    this.totalLimit = 0,
    this.totalSpent = 0,
    this.budgetedCount = 0,
  });

  bool get hasBudget => budgetedCount > 0 && totalLimit > 0;

  /// Persen terpakai keseluruhan (bisa > 100). null bila belum ada
  /// anggaran sama sekali.
  double? get percent => hasBudget ? totalSpent / totalLimit * 100 : null;

  int? get remaining => hasBudget ? totalLimit - totalSpent : null;

  BudgetStatus get status {
    final p = percent;
    if (p == null) return BudgetStatus.none;
    if (p >= budgetOverPercent) return BudgetStatus.over;
    if (p >= budgetWarningPercent) return BudgetStatus.warning;
    return BudgetStatus.safe;
  }
}

BudgetSummary summarizeBudgets(List<CategoryBudget> budgets) {
  var totalLimit = 0;
  var totalSpent = 0;
  var count = 0;
  for (final b in budgets) {
    if (!b.hasLimit) continue;
    totalLimit += b.limit!;
    totalSpent += b.spent;
    count++;
  }
  return BudgetSummary(
    totalLimit: totalLimit,
    totalSpent: totalSpent,
    budgetedCount: count,
  );
}

/// Kunci SharedPreferences anggaran: ter-namespace per profil +
/// kategori, mis. `budget_Daniel_Makan & Minum`. Anggaran profil A
/// tidak pernah terbaca sebagai anggaran profil B.
String budgetStorageKey(String profile, String kategori) =>
    'budget_${profile}_$kategori';

/// Awalan semua kunci anggaran milik satu profil (untuk memuat &
/// membersihkan anggaran profil itu saja).
String budgetKeyPrefix(String profile) => 'budget_${profile}_';

/// Parsing aman nilai anggaran tersimpan: int/double/string angka
/// positif -> int; null, kosong, bukan angka, nol, atau negatif ->
/// null (dianggap belum diatur, tidak pernah crash).
int? parseBudgetLimit(Object? raw) {
  final value = switch (raw) {
    int v => v,
    double v => v.isFinite ? v.round() : null,
    String v => int.tryParse(v.replaceAll(RegExp(r'[^0-9-]'), '')),
    _ => null,
  };
  if (value == null || value <= 0) return null;
  return value;
}
