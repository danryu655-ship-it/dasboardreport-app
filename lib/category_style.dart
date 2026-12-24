import 'package:flutter/material.dart';

import 'theme.dart' show isDarkMode;

/// Gaya visual per kategori (2.9.47) — ikon Material + warna khas,
/// gaya Rolly: tiap kategori mudah dikenali sekilas dari ikon
/// berwarna dalam lingkaran lembut.
///
/// Sumber tunggal untuk semua layar (Anggaran, baris transaksi,
/// Ringkasan Bulanan, form transaksi). Kategori standar dari
/// AppConstants; kategori tak dikenal (data lama/impor/nama bebas)
/// jatuh ke gaya fallback netral. Pencocokan nama tidak peka huruf
/// besar/kecil dan spasi tepi.
class CategoryStyle {
  final IconData icon;
  final Color color;

  const CategoryStyle(this.icon, this.color);
}

const CategoryStyle _fallbackStyle = CategoryStyle(
  Icons.label_rounded,
  Color(0xFF8E8E93),
);

/// Kunci = nama kategori huruf kecil tanpa spasi tepi.
const Map<String, CategoryStyle> _styles = {
  // Pengeluaran.
  'makan & minum': CategoryStyle(Icons.restaurant_rounded, Color(0xFFF2780C)),
  'transportasi': CategoryStyle(
    Icons.directions_car_rounded,
    Color(0xFF2A94F6),
  ),
  'tagihan bulanan': CategoryStyle(
    Icons.receipt_long_rounded,
    Color(0xFF9B65F7),
  ),
  'belanja': CategoryStyle(Icons.shopping_bag_rounded, Color(0xFFEC4899)),
  'hiburan': CategoryStyle(Icons.movie_rounded, Color(0xFF6366F1)),
  'kesehatan': CategoryStyle(Icons.medical_services_rounded, Color(0xFFE11D48)),
  // Biru tua khas kartu Flazz BCA — lebih gelap dari biru
  // Transportasi (0xFF2A94F6) supaya tetap bisa dibedakan.
  'top up flazz': CategoryStyle(Icons.contactless_rounded, Color(0xFF1565C0)),
  // Pemasukan.
  'gaji': CategoryStyle(Icons.payments_rounded, Color(0xFF0DB35C)),
  'bonus': CategoryStyle(Icons.card_giftcard_rounded, Color(0xFFEAB308)),
  'hasil usaha': CategoryStyle(Icons.storefront_rounded, Color(0xFF00B8A9)),
  'investasi': CategoryStyle(Icons.trending_up_rounded, Color(0xFF65A30D)),
  // Gesek tunai kartu kredit — ungu, berbeda dari hijau Gaji,
  // kuning Bonus, teal Hasil Usaha, dan lime Investasi.
  'gestun': CategoryStyle(Icons.credit_card_rounded, Color(0xFF7C3AED)),
  // Muncul di pemasukan & pengeluaran — satu gaya yang sama.
  'lainnya': CategoryStyle(Icons.category_rounded, Color(0xFF64748B)),
};

/// Gaya untuk [kategori]; tak dikenal → fallback netral.
CategoryStyle categoryStyleFor(String kategori) =>
    _styles[kategori.trim().toLowerCase()] ?? _fallbackStyle;

/// Chip ikon kategori: lingkaran berlatar lembut (alpha warna
/// kategori) dengan ikon berwarna kategori di tengah. Terbaca di
/// mode terang & gelap (alpha latar lebih kuat di gelap).
///
/// [colorOverride] untuk layar yang sudah punya palet sendiri
/// (mis. rincian Ringkasan Bulanan yang warnanya mengikuti donut
/// Laporan) supaya chip dan batangnya tetap sewarna.
class CategoryIconChip extends StatelessWidget {
  final String kategori;
  final double size;
  final Color? colorOverride;

  const CategoryIconChip({
    super.key,
    required this.kategori,
    this.size = 44,
    this.colorOverride,
  });

  @override
  Widget build(BuildContext context) {
    final style = categoryStyleFor(kategori);
    final color = colorOverride ?? style.color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDarkMode(context) ? 0.22 : 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(style.icon, size: size * 0.5, color: color),
    );
  }
}
