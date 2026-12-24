import 'package:dasboardreport/category_style.dart';
import 'package:dasboardreport/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2.9.48: kategori pengeluaran Investasi + metode pembayaran Gestun
/// (bank hanya BCA/MNC/Danamon), permintaan user 24 Des 2026.
void main() {
  group('kategori pengeluaran', () {
    test('memuat Investasi, Lainnya tetap terakhir', () {
      expect(AppConstants.kategoriPengeluaran, contains('Investasi'));
      expect(AppConstants.kategoriPengeluaran.last, 'Lainnya');
      expect(
        AppConstants.kategoriPengeluaran.indexOf('Investasi'),
        AppConstants.kategoriPengeluaran.length - 2,
      );
    });

    test('Investasi tetap ada juga di kategori pemasukan', () {
      expect(AppConstants.kategoriPemasukan, contains('Investasi'));
    });

    // 2.9.49: kategori pengeluaran Top Up Flazz (permintaan user
    // 24 Des 2026).
    test('memuat Top Up Flazz, Lainnya tetap terakhir', () {
      expect(AppConstants.kategoriPengeluaran, contains('Top Up Flazz'));
      expect(AppConstants.kategoriPengeluaran.last, 'Lainnya');
    });

    test('Top Up Flazz punya ikon contactless sendiri, bukan fallback', () {
      final style = categoryStyleFor('Top Up Flazz');
      expect(style.icon, Icons.contactless_rounded);
      expect(style.color, const Color(0xFF1565C0));
      expect(style.icon, isNot(categoryStyleFor('Kategori XYZ').icon));
      // Biru tua Flazz berbeda dari biru Transportasi.
      expect(style.color, isNot(categoryStyleFor('Transportasi').color));
    });
  });

  group('metode pembayaran Gestun', () {
    test('Gestun ada di daftar metode, sesudah Transfer Bank', () {
      expect(AppConstants.metodePembayaranPengeluaran, contains('Gestun'));
      expect(
        AppConstants.metodePembayaranPengeluaran.indexOf('Gestun'),
        AppConstants.metodePembayaranPengeluaran.indexOf('Transfer Bank') + 1,
      );
    });

    // 2.9.50: Gestun pindah ke Pengeluaran, tidak lagi di
    // Pemasukan (permintaan user 24 Des 2026).
    test('Gestun hanya di metode pengeluaran, bukan pemasukan', () {
      expect(
        AppConstants.metodePembayaranForJenis('pengeluaran'),
        contains('Gestun'),
      );
      expect(
        AppConstants.metodePembayaranForJenis('pemasukan'),
        isNot(contains('Gestun')),
      );
      // Metode lain sama di kedua sisi, urutan terjaga.
      expect(AppConstants.metodePembayaranPemasukan, [
        'Cash',
        'Transfer Bank',
        'Tarik Tunai',
        'QR',
        'Credit Card',
        'Paylater',
      ]);
      expect(
        AppConstants.metodePembayaranPengeluaran,
        containsAll(AppConstants.metodePembayaranPemasukan),
      );
    });

    test('daftar bank Gestun persis BCA, MNC, Danamon', () {
      expect(AppConstants.daftarBankGestun, ['BCA', 'MNC', 'Danamon']);
      expect(AppConstants.bankListForMethod('Gestun'), [
        'BCA',
        'MNC',
        'Danamon',
      ]);
    });

    // 2.9.49: metode pembayaran Tarik Tunai (permintaan user
    // 24 Des 2026) — banknya daftar lengkap seperti Transfer Bank.
    test('Tarik Tunai ada di daftar metode, sesudah Gestun', () {
      expect(AppConstants.metodePembayaranPengeluaran, contains('Tarik Tunai'));
      expect(
        AppConstants.metodePembayaranPengeluaran.indexOf('Tarik Tunai'),
        AppConstants.metodePembayaranPengeluaran.indexOf('Gestun') + 1,
      );
    });

    test('daftar bank Tarik Tunai sama persis dengan bank transfer', () {
      expect(
        AppConstants.bankListForMethod('Tarik Tunai'),
        AppConstants.daftarBankTransfer,
      );
      expect(
        AppConstants.bankListForMethod('Tarik Tunai'),
        AppConstants.bankListForMethod('Transfer Bank'),
      );
      // Bukan tiga bank Gestun.
      expect(
        AppConstants.bankListForMethod('Tarik Tunai'),
        isNot(AppConstants.daftarBankGestun),
      );
    });

    test('metode lain daftar banknya tidak berubah', () {
      expect(
        AppConstants.bankListForMethod('Transfer Bank'),
        AppConstants.daftarBankTransfer,
      );
      expect(
        AppConstants.bankListForMethod('Credit Card'),
        AppConstants.daftarCreditCard,
      );
      expect(
        AppConstants.bankListForMethod('Paylater'),
        AppConstants.daftarPaylater,
      );
      // Metode tak dikenal (QR/QRIS data lama) → daftar bank transfer.
      expect(
        AppConstants.bankListForMethod('QR'),
        AppConstants.daftarBankTransfer,
      );
    });
  });

  group('validBankOrFirst (reset bank tidak valid)', () {
    test('bank valid untuk metodenya dipertahankan', () {
      expect(AppConstants.validBankOrFirst('Gestun', 'MNC'), 'MNC');
      expect(AppConstants.validBankOrFirst('Gestun', 'Danamon'), 'Danamon');
      expect(
        AppConstants.validBankOrFirst('Transfer Bank', 'Mandiri'),
        'Mandiri',
      );
    });

    test('bank di luar daftar Gestun direset ke BCA', () {
      expect(AppConstants.validBankOrFirst('Gestun', 'Mandiri'), 'BCA');
      expect(AppConstants.validBankOrFirst('Gestun', 'OVO'), 'BCA');
      expect(AppConstants.validBankOrFirst('Gestun', ''), 'BCA');
    });

    test('pindah dari Gestun ke metode lain tetap valid', () {
      // Bank Gestun semuanya juga ada di daftar transfer.
      for (final bank in AppConstants.daftarBankGestun) {
        expect(AppConstants.validBankOrFirst('Transfer Bank', bank), bank);
      }
      // Bank Gestun tidak ada di daftar Credit Card → pilihan pertama.
      expect(
        AppConstants.validBankOrFirst('Credit Card', 'BCA'),
        AppConstants.daftarCreditCard.first,
      );
    });

    // 2.9.49: Bank Tujuan Credit Card hanya BCA/MNC/Danamon
    // (permintaan user 24 Des 2026).
    test('daftar bank tujuan per metode', () {
      expect(
        AppConstants.destinationBankListForMethod('Transfer Bank'),
        AppConstants.daftarBankTransfer,
      );
      expect(AppConstants.destinationBankListForMethod('Credit Card'), [
        'BCA',
        'MNC',
        'Danamon',
      ]);
      for (final metode in ['Cash', 'Gestun', 'Tarik Tunai', 'QR', 'Paylater']) {
        expect(
          AppConstants.destinationBankListForMethod(metode),
          isEmpty,
          reason: '$metode tidak punya bank tujuan',
        );
      }
    });

    test('reset bank tujuan tidak valid', () {
      // Tujuan valid dipertahankan.
      expect(
        AppConstants.validDestinationBankOrFirst('Credit Card', 'MNC'),
        'MNC',
      );
      expect(
        AppConstants.validDestinationBankOrFirst('Transfer Bank', 'Mandiri'),
        'Mandiri',
      );
      // Di luar daftar Credit Card / kosong (transaksi lama) → BCA.
      expect(
        AppConstants.validDestinationBankOrFirst('Credit Card', 'Mandiri'),
        'BCA',
      );
      expect(AppConstants.validDestinationBankOrFirst('Credit Card', ''), 'BCA');
      // Metode tanpa bank tujuan → kosong.
      expect(AppConstants.validDestinationBankOrFirst('Gestun', 'BCA'), '');
      expect(AppConstants.validDestinationBankOrFirst('Cash', 'BCA'), '');
    });

    test('pindah dari/ke Tarik Tunai: bank tidak valid direset', () {
      // Bank daftar lengkap dipertahankan di Tarik Tunai.
      expect(AppConstants.validBankOrFirst('Tarik Tunai', 'Mandiri'), 'Mandiri');
      expect(AppConstants.validBankOrFirst('Tarik Tunai', 'BRI'), 'BRI');
      // Bank di luar daftar lengkap direset ke pilihan pertama.
      expect(
        AppConstants.validBankOrFirst('Tarik Tunai', 'Kredivo'),
        AppConstants.daftarBankTransfer.first,
      );
      // Dari Tarik Tunai (Mandiri) ke Gestun → direset ke BCA.
      expect(AppConstants.validBankOrFirst('Gestun', 'Mandiri'), 'BCA');
    });
  });
}
