import 'package:dasboardreport/category_style.dart';
import 'package:dasboardreport/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kategori Investasi/Top Up Flazz/Gestun + metode Tarik Tunai dan
/// Bank Tujuan Credit Card (permintaan user 24 Des 2026).
/// 2.9.51: Gestun adalah kategori Pemasukan, BUKAN metode pembayaran
/// (koreksi user 24 Des 2026).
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

  group('kategori pemasukan Gestun', () {
    test('memuat Gestun sebelum Lainnya, Lainnya tetap terakhir', () {
      expect(AppConstants.kategoriPemasukan, [
        'Gaji',
        'Bonus',
        'Hasil Usaha',
        'Investasi',
        'Gestun',
        'Lainnya',
      ]);
      expect(AppConstants.kategoriPemasukan.last, 'Lainnya');
      // Gestun bukan kategori pengeluaran.
      expect(AppConstants.kategoriPengeluaran, isNot(contains('Gestun')));
    });

    test('Gestun punya ikon kartu kredit ungu, bukan fallback', () {
      final style = categoryStyleFor('Gestun');
      expect(style.icon, Icons.credit_card_rounded);
      expect(style.color, const Color(0xFF7C3AED));
      expect(style.icon, isNot(categoryStyleFor('Kategori XYZ').icon));
      // Berbeda dari kategori pemasukan lain.
      for (final kategori in ['Gaji', 'Bonus', 'Hasil Usaha', 'Investasi']) {
        expect(style.color, isNot(categoryStyleFor(kategori).color));
      }
    });
  });

  group('metode pembayaran (Gestun bukan metode)', () {
    // 2.9.51: Gestun dihapus dari metode pembayaran kedua sisi —
    // Gestun adalah kategori Pemasukan (koreksi user 24 Des 2026).
    test('Gestun tidak ada di daftar metode kedua sisi', () {
      expect(
        AppConstants.metodePembayaranForJenis('pengeluaran'),
        isNot(contains('Gestun')),
      );
      expect(
        AppConstants.metodePembayaranForJenis('pemasukan'),
        isNot(contains('Gestun')),
      );
      const metode = [
        'Cash',
        'Transfer Bank',
        'Tarik Tunai',
        'QR',
        'Credit Card',
        'Paylater',
      ];
      expect(AppConstants.metodePembayaranPengeluaran, metode);
      expect(AppConstants.metodePembayaranPemasukan, metode);
    });

    test('bank tujuan Credit Card persis BCA, MNC, Danamon', () {
      expect(AppConstants.daftarBankTujuanCreditCard, [
        'BCA',
        'MNC',
        'Danamon',
      ]);
    });

    // 2.9.49: metode pembayaran Tarik Tunai (permintaan user
    // 24 Des 2026) — banknya daftar lengkap seperti Transfer Bank.
    test('Tarik Tunai ada di daftar metode, sesudah Transfer Bank', () {
      expect(AppConstants.metodePembayaranPengeluaran, contains('Tarik Tunai'));
      expect(
        AppConstants.metodePembayaranPengeluaran.indexOf('Tarik Tunai'),
        AppConstants.metodePembayaranPengeluaran.indexOf('Transfer Bank') + 1,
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
      // Bukan tiga bank tujuan Credit Card.
      expect(
        AppConstants.bankListForMethod('Tarik Tunai'),
        isNot(AppConstants.daftarBankTujuanCreditCard),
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
      expect(
        AppConstants.validBankOrFirst('Transfer Bank', 'Mandiri'),
        'Mandiri',
      );
      // Pemasukan kategori Gestun dicatat lewat Transfer Bank:
      // Bank Asal daftar lengkap seperti yang lain.
      expect(AppConstants.bankListForMethod('Transfer Bank'), [
        'Danamon',
        'BCA',
        'Mandiri',
        'MNC',
        'SeaBank',
        'BRI',
        'OVO',
        'Dana',
        'GoPay',
      ]);
    });

    // Transaksi lama bermetode Gestun (2.9.48–2.9.50): metode tak
    // dikenal memakai daftar bank transfer, jadi bank asal tersimpan
    // tetap valid saat dibuka edit.
    test('bank asal transaksi lama bermetode Gestun tetap valid', () {
      for (final bank in ['BCA', 'MNC', 'Danamon']) {
        expect(AppConstants.validBankOrFirst('Gestun', bank), bank);
      }
      expect(
        AppConstants.bankListForMethod('Gestun'),
        AppConstants.daftarBankTransfer,
      );
      // Nilai di luar daftar lengkap direset ke pilihan pertama.
      expect(
        AppConstants.validBankOrFirst('Gestun', 'Kredivo'),
        AppConstants.daftarBankTransfer.first,
      );
      expect(
        AppConstants.validBankOrFirst('Gestun', ''),
        AppConstants.daftarBankTransfer.first,
      );
    });

    test('pindah dari metode lama Gestun ke metode lain tetap valid', () {
      for (final bank in AppConstants.daftarBankTujuanCreditCard) {
        expect(AppConstants.validBankOrFirst('Transfer Bank', bank), bank);
      }
      // Bank asal lama tidak ada di daftar Credit Card → pilihan pertama.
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
      for (final metode in [
        'Cash',
        'Gestun',
        'Tarik Tunai',
        'QR',
        'Paylater',
      ]) {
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
      expect(
        AppConstants.validDestinationBankOrFirst('Credit Card', ''),
        'BCA',
      );
      // Metode tanpa bank tujuan → kosong.
      expect(AppConstants.validDestinationBankOrFirst('Gestun', 'BCA'), '');
      expect(AppConstants.validDestinationBankOrFirst('Cash', 'BCA'), '');
    });

    test('pindah dari/ke Tarik Tunai: bank tidak valid direset', () {
      // Bank daftar lengkap dipertahankan di Tarik Tunai.
      expect(
        AppConstants.validBankOrFirst('Tarik Tunai', 'Mandiri'),
        'Mandiri',
      );
      expect(AppConstants.validBankOrFirst('Tarik Tunai', 'BRI'), 'BRI');
      // Bank di luar daftar lengkap direset ke pilihan pertama.
      expect(
        AppConstants.validBankOrFirst('Tarik Tunai', 'Kredivo'),
        AppConstants.daftarBankTransfer.first,
      );
      // Bank asal lama Gestun (Mandiri tidak pernah valid di metode
      // Gestun, tapi kini daftar lengkap) dipertahankan apa adanya.
      expect(AppConstants.validBankOrFirst('Gestun', 'Mandiri'), 'Mandiri');
    });
  });
}
