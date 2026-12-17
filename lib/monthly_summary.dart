import 'models.dart';

/// Agregasi Ringkasan Bulanan (2.9.40) — fungsi murni, tanpa akses DB
/// atau state, supaya bisa di-unit-test langsung.
///
/// Aturan hitung:
/// - Hanya jenis 'pemasukan' dan 'pengeluaran' yang dihitung. Jenis lain
///   (bila suatu saat ada, mis. transfer) diabaikan — tidak dianggap
///   pemasukan maupun pengeluaran.
/// - Tanggal tidak valid (tidak bisa di-parse) diabaikan, BUKAN
///   dijatuhkan ke bulan berjalan seperti fallback parseIsoDate di
///   format.dart — grafik tidak boleh mengarang bulan untuk data rusak.
/// - Transaksi yang diteruskan ke sini sudah milik profil aktif
///   (AppState.transactions), jadi profil lain tidak ikut terhitung.

/// Total pemasukan/pengeluaran satu bulan kalender.
class MonthSummary {
  final int year;
  final int month; // 1..12
  final int pemasukan;
  final int pengeluaran;

  const MonthSummary({
    required this.year,
    required this.month,
    this.pemasukan = 0,
    this.pengeluaran = 0,
  });

  int get selisih => pemasukan - pengeluaran;

  @override
  bool operator ==(Object other) =>
      other is MonthSummary &&
      other.year == year &&
      other.month == month &&
      other.pemasukan == pemasukan &&
      other.pengeluaran == pengeluaran;

  @override
  int get hashCode => Object.hash(year, month, pemasukan, pengeluaran);

  @override
  String toString() =>
      'MonthSummary($year-$month, masuk: $pemasukan, keluar: $pengeluaran)';
}

/// Satu baris rincian pengeluaran per kategori dalam satu bulan.
class CategoryExpense {
  final String kategori;
  final int total;

  /// Persentase dari total pengeluaran bulan itu (0..100).
  final double persen;

  const CategoryExpense({
    required this.kategori,
    required this.total,
    required this.persen,
  });

  @override
  String toString() => 'CategoryExpense($kategori, $total, $persen%)';
}

/// Geser (year, month) sebanyak [delta] bulan (boleh negatif, lintas
/// tahun). Contoh: addMonths(2026, 1, -1) -> (2025, 12).
(int, int) addMonths(int year, int month, int delta) {
  final total = year * 12 + (month - 1) + delta;
  return (total ~/ 12, total % 12 + 1);
}

/// Apakah (yearA, monthA) sesudah (yearB, monthB)?
bool isMonthAfter(int yearA, int monthA, int yearB, int monthB) =>
    yearA * 12 + monthA > yearB * 12 + monthB;

/// Ringkasan satu bulan tertentu. Bulan kosong -> semua nol.
MonthSummary summaryForMonth(
  List<AppTransaction> transactions,
  int year,
  int month,
) {
  var pemasukan = 0;
  var pengeluaran = 0;
  for (final t in transactions) {
    if (t.jenis != 'pemasukan' && t.jenis != 'pengeluaran') continue;
    final d = DateTime.tryParse(t.tanggal);
    if (d == null || d.year != year || d.month != month) continue;
    if (t.jenis == 'pemasukan') {
      pemasukan += t.nominal;
    } else {
      pengeluaran += t.nominal;
    }
  }
  return MonthSummary(
    year: year,
    month: month,
    pemasukan: pemasukan,
    pengeluaran: pengeluaran,
  );
}

/// Ringkasan [count] bulan terakhir termasuk bulan [now], urut dari
/// yang paling lama ke bulan berjalan. Bulan tanpa transaksi tetap
/// muncul dengan nilai nol (grafik tidak bolong).
List<MonthSummary> lastMonthsSummary(
  List<AppTransaction> transactions, {
  required DateTime now,
  int count = 6,
}) {
  return [
    for (var i = count - 1; i >= 0; i--)
      () {
        final (y, m) = addMonths(now.year, now.month, -i);
        return summaryForMonth(transactions, y, m);
      }(),
  ];
}

/// Rincian pengeluaran per kategori untuk satu bulan, urut total
/// terbesar ke terkecil (seri: nama kategori A-Z supaya stabil).
/// Bulan tanpa pengeluaran -> daftar kosong (bukan NaN).
List<CategoryExpense> categoryExpensesForMonth(
  List<AppTransaction> transactions,
  int year,
  int month,
) {
  final perKategori = <String, int>{};
  var total = 0;
  for (final t in transactions) {
    if (t.jenis != 'pengeluaran') continue;
    final d = DateTime.tryParse(t.tanggal);
    if (d == null || d.year != year || d.month != month) continue;
    perKategori[t.kategori] = (perKategori[t.kategori] ?? 0) + t.nominal;
    total += t.nominal;
  }
  if (total <= 0) return const [];
  final entries = perKategori.entries.toList()
    ..sort((a, b) {
      final cmp = b.value.compareTo(a.value);
      return cmp != 0 ? cmp : a.key.compareTo(b.key);
    });
  return [
    for (final e in entries)
      CategoryExpense(
        kategori: e.key,
        total: e.value,
        persen: e.value / total * 100,
      ),
  ];
}

/// Singkatan bulan Indonesia untuk label grafik (Jan, Feb, Mar, Apr,
/// Mei, Jun, Jul, Agu, Sep, Okt, Nov, Des).
const List<String> monthShortNamesId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Nama bulan penuh Indonesia (Januari .. Desember).
const List<String> monthFullNamesId = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
