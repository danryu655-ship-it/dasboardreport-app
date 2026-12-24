import 'package:dasboardreport/models.dart';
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
  });

  group('metode pembayaran Gestun', () {
    test('Gestun ada di daftar metode, sesudah Transfer Bank', () {
      expect(AppConstants.metodePembayaran, contains('Gestun'));
      expect(
        AppConstants.metodePembayaran.indexOf('Gestun'),
        AppConstants.metodePembayaran.indexOf('Transfer Bank') + 1,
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
  });
}
