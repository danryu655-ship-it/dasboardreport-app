import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../format.dart';
import '../models.dart';

/// Export lokal — cerminan `exportPDF()` / `exportExcel()` di web:
/// PDF format neraca (judul "LAPORAN KEUANGAN KELOMPOK", profil, periode,
/// tabel tanggal/keterangan/kategori/metode/pemasukan/pengeluaran + kotak
/// total); Excel = CSV (kolom Tanggal,Keterangan,Kategori,Metode,Jenis,
/// Nominal + baris TOTAL; jenis 'utang' mengekspor daftar utang).
/// Semua file ditulis ke direktori dokumen aplikasi, lalu (sejak 2026-12-01)
/// JUGA disalin ke folder Download HP lewat [copyToDownloads] supaya file
/// kelihatan di Files walau lembar berbagi ditutup — laporan user 1 Des
/// 2026: export lama "tidak ada hasil" karena file hanya ada di folder
/// privat aplikasi dan hanya bisa keluar lewat share sheet.
class ExportService {
  /// Header CSV ekspor — SATU-SATUNYA sumber kebenaran untuk format CSV.
  /// Dipakai exportCsv() DAN template Impor Excel (ImportService), supaya
  /// kolom template sama persis dengan kolom ekspor (laporan user 2026-11-06).
  static const transactionCsvHeader =
      'Tanggal,Keterangan,Kategori,Metode,Jenis,Nominal';
  static const debtCsvHeader =
      'Tanggal,Partner,Jenis,Nominal,Keterangan,Status';

  /// Melaporkan progres nyata ke [onProgress] (0..1). Nilai berasal dari
  /// tahapan/baris yang benar-benar diproses, bukan dari timer — pemanggil
  /// (ExportScreen) meneruskannya ke LiquidMorphButton sehingga cairan
  /// naik mengikuti pekerjaan yang sesungguhnya. [Future.delayed] nol
  /// memberi kesempatan UI me-repaint di antara laporan.
  static Future<void> _report(
    void Function(double)? onProgress,
    double value,
  ) async {
    onProgress?.call(value.clamp(0.0, 1.0));
    await Future<void>.delayed(Duration.zero);
  }

  static Future<File> exportPdf({
    required String profile,
    required String jenis,
    required DateTime from,
    required DateTime to,
    required List<AppTransaction> transactions,
    required List<Debt> debts,
    void Function(double)? onProgress,
  }) async {
    await _report(onProgress, 0.05);
    final rows = _filtered(transactions, debts, jenis, from, to);
    await _report(onProgress, 0.15);
    // Susun data tabel dulu per baris (progres nyata i/total), karena
    // pembuatan PDF (doc.save) memanggil builder secara malas dan tidak
    // bisa dilaporkan per baris dari dalam builder.
    final tableData = <List<String>>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      tableData.add([
        _fmtDate(parseIsoDate(r.$2.tanggal)),
        r.$2.keterangan,
        r.$2.kategori,
        r.$2.metodePembayaran,
        r.$1 == 'pemasukan' ? formatRupiah(r.$2.nominal) : '',
        r.$1 == 'pengeluaran' ? formatRupiah(r.$2.nominal) : '',
      ]);
      if (rows.length > 1 && i % 10 == 9) {
        await _report(onProgress, 0.15 + 0.45 * (i + 1) / rows.length);
      }
    }
    if (rows.isNotEmpty) {
      await _report(onProgress, 0.6);
    }
    final totalMasuk = rows
        .where((r) => r.$1 == 'pemasukan')
        .fold<int>(0, (s, r) => s + r.$2.nominal);
    final totalKeluar = rows
        .where((r) => r.$1 == 'pengeluaran')
        .fold<int>(0, (s, r) => s + r.$2.nominal);

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => [
          pw.Center(
            child: pw.Text(
              'LAPORAN KEUANGAN KELOMPOK',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Center(child: pw.Text('Profil: $profile')),
          pw.Center(
            child: pw.Text('Periode: ${_fmtDate(from)} s/d ${_fmtDate(to)}'),
          ),
          pw.Center(child: pw.Text('Jenis: ${_jenisLabel(jenis)}')),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Tanggal',
              'Keterangan',
              'Kategori',
              'Metode',
              'Pemasukan',
              'Pengeluaran',
            ],
            data: tableData,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellAlignment: pw.Alignment.centerLeft,
            headerAlignment: pw.Alignment.center,
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Total Pemasukan: ${formatRupiah(totalMasuk)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  'Total Pengeluaran: ${formatRupiah(totalKeluar)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  'Selisih: ${formatRupiah(totalMasuk - totalKeluar)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/laporan-${toIsoDate(DateTime.now())}.pdf');
    await _report(onProgress, 0.7);
    final bytes = await doc.save();
    await _report(onProgress, 0.9);
    await file.writeAsBytes(bytes);
    await _report(onProgress, 1.0);
    return file;
  }

  static Future<File> exportCsv({
    required String profile,
    required String jenis,
    required DateTime from,
    required DateTime to,
    required List<AppTransaction> transactions,
    required List<Debt> debts,
    void Function(double)? onProgress,
  }) async {
    await _report(onProgress, 0.05);
    final buf = StringBuffer();
    if (jenis == 'utang') {
      buf.writeln(debtCsvHeader);
      final list =
          debts
              .where((d) => _inRange(parseIsoDate(d.tanggal), from, to))
              .toList()
            ..sort((a, b) => a.tanggal.compareTo(b.tanggal));
      var total = 0;
      for (var i = 0; i < list.length; i++) {
        final d = list[i];
        total += d.nominal;
        buf.writeln(
          _csvRow([
            d.tanggal,
            d.partnerName,
            d.jenis,
            d.nominal.toString(),
            d.keterangan,
            d.status,
          ]),
        );
        if (list.length > 1 && i % 10 == 9) {
          await _report(onProgress, 0.1 + 0.8 * (i + 1) / list.length);
        }
      }
      buf.writeln(_csvRow(['TOTAL', '', '', total.toString(), '', '']));
    } else {
      buf.writeln(transactionCsvHeader);
      final rows = _filtered(transactions, debts, jenis, from, to);
      var total = 0;
      for (var i = 0; i < rows.length; i++) {
        final r = rows[i];
        total += r.$2.nominal;
        buf.writeln(
          _csvRow([
            r.$2.tanggal,
            r.$2.keterangan,
            r.$2.kategori,
            r.$2.metodePembayaran,
            r.$1,
            r.$2.nominal.toString(),
          ]),
        );
        if (rows.length > 1 && i % 10 == 9) {
          await _report(onProgress, 0.1 + 0.8 * (i + 1) / rows.length);
        }
      }
      buf.writeln(_csvRow(['TOTAL', '', '', '', '', total.toString()]));
    }
    await _report(onProgress, 0.95);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/laporan-${toIsoDate(DateTime.now())}.csv');
    await file.writeAsString(buf.toString());
    await _report(onProgress, 1.0);
    return file;
  }

  /// Baris terfilter + terurut (tanggal naik) untuk jenis yang dipilih.
  /// Mengembalikan pasangan (jenis, transaksi) agar utang/piutang tidak
  /// tercampur — untuk PDF/CSV transaksi saja.
  static List<(String, AppTransaction)> _filtered(
    List<AppTransaction> transactions,
    List<Debt> debts,
    String jenis,
    DateTime from,
    DateTime to,
  ) {
    final rows =
        transactions
            .where((t) {
              if (jenis != 'semua' && t.jenis != jenis) return false;
              return _inRange(parseIsoDate(t.tanggal), from, to);
            })
            .map((t) => (t.jenis, t))
            .toList()
          ..sort((a, b) => a.$2.tanggal.compareTo(b.$2.tanggal));
    return rows;
  }

  static bool _inRange(DateTime d, DateTime from, DateTime to) {
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(DateTime(from.year, from.month, from.day)) &&
        !day.isAfter(DateTime(to.year, to.month, to.day));
  }

  static String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String _jenisLabel(String jenis) {
    switch (jenis) {
      case 'pemasukan':
        return 'Pemasukan';
      case 'pengeluaran':
        return 'Pengeluaran';
      case 'utang':
        return 'Utang / Piutang';
      default:
        return 'Semua';
    }
  }

  static String _csvRow(List<String> cells) {
    return cells.map((c) => '"${c.replaceAll('"', '""')}"').join(',');
  }

  /// Salin file hasil ekspor ke folder Download HP (publik, kelihatan di
  /// Files) dan kembalikan path tujuannya, atau null bila tidak bisa
  /// (mis. folder Download tidak tersedia / ditolak sistem).
  /// TIDAK PERNAH throw — kegagalan di sini tidak boleh menggagalkan
  /// ekspor, karena share sheet tetap bisa dipakai sebagai jalan keluar.
  /// [downloadsDirOverride] hanya untuk tes.
  static Future<String?> copyToDownloads(
    File source, {
    Directory? downloadsDirOverride,
  }) async {
    try {
      final dir = downloadsDirOverride ?? await getDownloadsDirectory();
      if (dir == null) return null;
      final name = source.uri.pathSegments.isEmpty
          ? 'laporan-dasboardreport'
          : source.uri.pathSegments.last;
      final dest = File('${dir.path}/$name');
      await source.copy(dest.path);
      return dest.path;
    } catch (_) {
      return null;
    }
  }
}
