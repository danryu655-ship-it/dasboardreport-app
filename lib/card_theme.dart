import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Tema visual kartu saldo utama (Main balance) — 2.9.41.
///
/// Semua tema diturunkan dari warna aksen aktif user: gradasi dasarnya
/// sama persis dengan kartu lama ([balanceGradientColors]), pola
/// dekorasinya digambar [CustomPainter] dengan putih tembus pandang
/// ber-alpha rendah, dan Mesh Warna menggeser hue aksen. Jadi tema
/// selalu nyambung dengan pemilih Warna Kartu yang sudah ada, tanpa
/// aset gambar / dependency baru. Pola murni dekorasi latar di belakang
/// teks — teks putih tetap terbaca di mode terang maupun gelap.
///
/// Hanya kartu saldo utama yang memakai tema ini; kartu ringkasan
/// (Pemasukan/Pengeluaran/Tagihan/Piutang) tidak berubah.
enum BalanceCardTheme {
  /// Tampilan lama persis: gradasi aksen tanpa pola. Ini default —
  /// user yang tidak mengubah apa pun tidak melihat perbedaan.
  plain('plain', 'card_theme_plain'),

  /// Lapisan gelombang tembus pandang di bagian bawah kartu.
  waves('waves', 'card_theme_waves'),

  /// Lingkaran-lingkaran tembus pandang di sudut kanan atas.
  bubbles('bubbles', 'card_theme_bubbles'),

  /// Garis-garis diagonal halus dengan kilau miring.
  diagonal('diagonal', 'card_theme_diagonal'),

  /// Taburan bintang/kerlip kecil tembus pandang.
  stars('stars', 'card_theme_stars'),

  /// Gradient mesh multi-warna turunan aksen (hue digeser).
  mesh('mesh', 'card_theme_mesh');

  const BalanceCardTheme(this.storageKey, this.labelKey);

  /// Nilai stabil yang disimpan di SharedPreferences.
  final String storageKey;

  /// Key label di strings.dart (id + en).
  final String labelKey;

  /// Nilai tersimpan -> tema. Nilai kosong/tidak dikenal/rusak jatuh
  /// ke [plain], tidak pernah crash.
  static BalanceCardTheme parse(String? value) {
    for (final theme in values) {
      if (theme.storageKey == value) return theme;
    }
    return BalanceCardTheme.plain;
  }
}

/// Warna gradasi latar kartu untuk [theme] dari [accent].
///
/// Selain Mesh, semuanya gradasi aksen lama persis. Mesh memakai empat
/// turunan aksen dengan hue digeser (-45°, 0°, +40°, +80°). Lightness
/// Mesh dijepit maks 0.36: hue hasil geseran (mis. biru -> teal) jauh
/// lebih terang di mata daripada aksen asalnya, jadi tanpa jepitan ini
/// teks putih kalah kontras. Dengan jepitan, kontras teks putih di
/// semua aksen >= 2.5 (dites di card_theme_test.dart).
List<Color> balanceCardGradientColors(BalanceCardTheme theme, Color accent) {
  if (theme != BalanceCardTheme.mesh) {
    return balanceGradientColors(accent);
  }
  return [
    _shifted(accent, hueDelta: -45, lightnessDelta: -0.12, maxLightness: 0.36),
    _shifted(accent, lightnessDelta: -0.10, maxLightness: 0.36),
    _shifted(accent, hueDelta: 40, lightnessDelta: -0.18, maxLightness: 0.36),
    _shifted(accent, hueDelta: 80, lightnessDelta: -0.24, maxLightness: 0.36),
  ];
}

/// Aksen digeser hue (derajat) + lightness, dijepit seperti turunan
/// aksen di theme.dart (0.12..0.85) agar tidak hitam pekat / pucat.
/// [maxLightness] membatasi kecerahan maksimum (dipakai Mesh).
Color _shifted(
  Color base, {
  double hueDelta = 0,
  double lightnessDelta = 0,
  double maxLightness = 0.85,
}) {
  final hsl = HSLColor.fromColor(base);
  final lightness = (hsl.lightness + lightnessDelta).clamp(0.12, maxLightness);
  final hue = (hsl.hue + hueDelta) % 360;
  return hsl.withLightness(lightness).withHue(hue).toColor();
}

/// Permukaan kartu saldo bertema: gradasi + pola dekorasi di belakang
/// [child]. Dipakai kartu saldo utama di Beranda dan pratinjau mini di
/// Pengaturan, jadi yang dipilih user persis yang tampil.
class BalanceCardSurface extends StatelessWidget {
  final BalanceCardTheme theme;
  final Color accent;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  const BalanceCardSurface({
    super.key,
    required this.theme,
    required this.accent,
    this.borderRadius = 20,
    this.padding,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: balanceCardGradientColors(theme, accent),
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: radius,
        ),
        child: Stack(
          children: [
            if (theme != BalanceCardTheme.plain)
              Positioned.fill(
                child: CustomPaint(
                  painter: BalanceCardPatternPainter(
                    theme: theme,
                    accent: accent,
                  ),
                ),
              ),
            Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ],
        ),
      ),
    );
  }
}

/// Painter pola dekorasi tiap tema. Semua pola putih tembus pandang
/// ber-alpha rendah (Mesh: gumpalan warna hue-geser ter-blur) dan
/// digambar relatif terhadap ukuran kartu, jadi pratinjau mini dan
/// kartu asli terlihat sama.
class BalanceCardPatternPainter extends CustomPainter {
  final BalanceCardTheme theme;
  final Color accent;

  const BalanceCardPatternPainter({required this.theme, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    switch (theme) {
      case BalanceCardTheme.plain:
        break;
      case BalanceCardTheme.waves:
        _paintWaves(canvas, size);
      case BalanceCardTheme.bubbles:
        _paintBubbles(canvas, size);
      case BalanceCardTheme.diagonal:
        _paintDiagonal(canvas, size);
      case BalanceCardTheme.stars:
        _paintStars(canvas, size);
      case BalanceCardTheme.mesh:
        _paintMeshBlobs(canvas, size);
    }
  }

  /// Tiga lapisan gelombang mengisi bagian bawah kartu, makin ke bawah
  /// makin pekat. Puncak gelombang tertinggi tetap di bawah area teks
  /// saldo, jadi tidak menutupi teks/ikon mata.
  void _paintWaves(Canvas canvas, Size size) {
    const layers = [(0.62, 0.10, 0.0), (0.74, 0.14, 0.35), (0.86, 0.18, 0.7)];
    for (final (baseY, alpha, phase) in layers) {
      final path = Path()..moveTo(0, size.height);
      const steps = 24;
      for (var i = 0; i <= steps; i++) {
        final x = size.width * i / steps;
        final y =
            size.height * baseY +
            math.sin((i / steps + phase) * math.pi * 2) * size.height * 0.07;
        if (i == 0) {
          path.lineTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  /// Lingkaran tembus pandang menumpuk di sudut kanan atas; sebagian
  /// keluar kartu (terpotong ClipRRect permukaan).
  void _paintBubbles(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    const bubbles = [
      (0.92, 0.05, 0.62, 0.10),
      (0.80, 0.28, 0.42, 0.13),
      (0.97, 0.45, 0.30, 0.16),
      (0.68, 0.08, 0.22, 0.12),
      (0.86, 0.62, 0.16, 0.18),
      (0.60, 0.38, 0.10, 0.20),
    ];
    for (final (fx, fy, fr, alpha) in bubbles) {
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        unit * fr,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  /// Garis diagonal halus sejajar + satu kilau miring lebar. Alpha
  /// sangat rendah supaya teks di atasnya tetap jelas.
  void _paintDiagonal(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = math.max(2, size.height * 0.045);
    final spacing = size.height * 0.34;
    // Garis miring -35°: mulai dari tepi atas, keluar di tepi bawah.
    final dx = size.height * 0.7;
    for (var x = -dx; x < size.width + spacing; x += spacing) {
      canvas.drawLine(Offset(x, size.height), Offset(x + dx, 0), linePaint);
    }
    // Kilau miring: pita lebar tembus pandang di sepertiga kanan.
    final shine = Path()
      ..moveTo(size.width * 0.58, size.height)
      ..lineTo(size.width * 0.86, 0)
      ..lineTo(size.width * 1.02, 0)
      ..lineTo(size.width * 0.74, size.height)
      ..close();
    canvas.drawPath(
      shine,
      Paint()..color = Colors.white.withValues(alpha: 0.10),
    );
  }

  /// Kerlip bintang empat-sudut + titik kecil, posisi deterministik
  /// (fraksi tetap) supaya tidak berubah-ubah tiap rebuild.
  void _paintStars(Canvas canvas, Size size) {
    const sparkles = [
      (0.12, 0.22, 0.055, 0.45),
      (0.30, 0.68, 0.040, 0.35),
      (0.46, 0.18, 0.034, 0.40),
      (0.62, 0.55, 0.050, 0.38),
      (0.78, 0.24, 0.042, 0.45),
      (0.90, 0.66, 0.056, 0.40),
      (0.20, 0.85, 0.030, 0.30),
      (0.54, 0.84, 0.036, 0.32),
      (0.96, 0.14, 0.030, 0.42),
    ];
    final unit = math.min(size.width, size.height);
    for (final (fx, fy, fr, alpha) in sparkles) {
      final center = Offset(size.width * fx, size.height * fy);
      final r = unit * fr;
      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
        ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
        ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
        ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
    const dots = [
      (0.06, 0.55),
      (0.38, 0.40),
      (0.70, 0.82),
      (0.84, 0.44),
      (0.26, 0.10),
      (0.58, 0.30),
    ];
    for (final (fx, fy) in dots) {
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        math.max(1.2, unit * 0.012),
        Paint()..color = Colors.white.withValues(alpha: 0.45),
      );
    }
  }

  /// Gumpalan warna hue-geser ter-blur di atas gradasi mesh, memberi
  /// kesan gradient mesh lembut. Alpha sedang + lightness dijepit
  /// sama seperti gradasi Mesh, teks putih tetap terbaca.
  void _paintMeshBlobs(Canvas canvas, Size size) {
    final unit = math.max(size.width, size.height);
    final blobs = [
      (0.12, 0.05, 0.55, -45.0),
      (0.88, 0.15, 0.50, 55.0),
      (0.55, 1.05, 0.60, 95.0),
    ];
    for (final (fx, fy, fr, hueDelta) in blobs) {
      final paint = Paint()
        ..color = _shifted(
          accent,
          hueDelta: hueDelta,
          lightnessDelta: -0.14,
          maxLightness: 0.36,
        ).withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.16);
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        unit * fr * 0.5,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(BalanceCardPatternPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.accent != accent;
}
