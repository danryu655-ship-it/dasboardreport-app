import 'package:dasboardreport/category_style.dart';
import 'package:dasboardreport/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit test gaya ikon per kategori (2.9.47) — pemetaan murni di
/// lib/category_style.dart.
void main() {
  group('categoryStyleFor kategori standar', () {
    test('semua kategori pengeluaran & pemasukan punya gaya sendiri', () {
      final fallback = categoryStyleFor('Kategori Tidak Dikenal XYZ');
      final standar = {
        ...AppConstants.kategoriPengeluaran,
        ...AppConstants.kategoriPemasukan,
      };
      for (final kategori in standar) {
        final style = categoryStyleFor(kategori);
        expect(
          style.icon,
          isNot(fallback.icon),
          reason: '$kategori harus punya ikon sendiri, bukan fallback',
        );
        expect(
          style.color,
          isNot(fallback.color),
          reason: '$kategori harus punya warna sendiri, bukan fallback',
        );
      }
    });

    test('ikon sesuai pemetaan yang dirancang', () {
      expect(categoryStyleFor('Makan & Minum').icon, Icons.restaurant_rounded);
      expect(
        categoryStyleFor('Transportasi').icon,
        Icons.directions_car_rounded,
      );
      expect(
        categoryStyleFor('Tagihan Bulanan').icon,
        Icons.receipt_long_rounded,
      );
      expect(categoryStyleFor('Belanja').icon, Icons.shopping_bag_rounded);
      expect(categoryStyleFor('Hiburan').icon, Icons.movie_rounded);
      expect(
        categoryStyleFor('Kesehatan').icon,
        Icons.medical_services_rounded,
      );
      expect(categoryStyleFor('Gaji').icon, Icons.payments_rounded);
      expect(categoryStyleFor('Bonus').icon, Icons.card_giftcard_rounded);
      expect(categoryStyleFor('Hasil Usaha').icon, Icons.storefront_rounded);
      expect(categoryStyleFor('Investasi').icon, Icons.trending_up_rounded);
      expect(categoryStyleFor('Lainnya').icon, Icons.category_rounded);
    });

    test('warna tiap kategori standar berbeda-beda', () {
      final standar = {
        ...AppConstants.kategoriPengeluaran,
        ...AppConstants.kategoriPemasukan,
      };
      final colors = standar.map((k) => categoryStyleFor(k).color).toSet();
      expect(colors.length, standar.length);
    });
  });

  group('categoryStyleFor fallback & pencocokan', () {
    test('kategori tak dikenal jatuh ke fallback netral', () {
      final style = categoryStyleFor('Kopi Kekinian');
      expect(style.icon, Icons.label_rounded);
      expect(style.color, const Color(0xFF8E8E93));
      expect(categoryStyleFor('').icon, Icons.label_rounded);
    });

    test('tidak peka huruf besar/kecil dan spasi tepi', () {
      final asli = categoryStyleFor('Makan & Minum');
      for (final varian in [
        'makan & minum',
        'MAKAN & MINUM',
        '  Makan & Minum  ',
      ]) {
        final style = categoryStyleFor(varian);
        expect(style.icon, asli.icon, reason: varian);
        expect(style.color, asli.color, reason: varian);
      }
    });
  });

  group('CategoryIconChip', () {
    testWidgets('menampilkan ikon kategori dengan ukuran diminta', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CategoryIconChip(kategori: 'Transportasi', size: 36),
          ),
        ),
      );
      expect(find.byIcon(Icons.directions_car_rounded), findsOneWidget);
      final chip = tester.getSize(find.byType(CategoryIconChip));
      expect(chip.width, 36);
      expect(chip.height, 36);
    });

    testWidgets('colorOverride mengganti warna ikon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CategoryIconChip(
              kategori: 'Belanja',
              colorOverride: Color(0xFF123456),
            ),
          ),
        ),
      );
      final icon = tester.widget<Icon>(find.byIcon(Icons.shopping_bag_rounded));
      expect(icon.color, const Color(0xFF123456));
    });
  });
}
