import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Tema visual kartu saldo utama (Main balance) — 2.9.41, tema hari
/// raya + mode Otomatis ditambah 2.9.42.
///
/// Enam tema pertama diturunkan dari warna aksen aktif user: gradasi
/// dasarnya sama persis dengan kartu lama ([balanceGradientColors]),
/// pola dekorasinya digambar [CustomPainter] dengan putih tembus
/// pandang ber-alpha rendah, dan Mesh Warna menggeser hue aksen.
/// Lima tema hari raya (Natal, Imlek, Idul Fitri, Tahun Baru,
/// Kemerdekaan) justru punya palet warnanya sendiri — tidak mengikuti
/// aksen, itu intinya. Pilihan Otomatis mengikuti tanggal hari ini
/// (lihat [resolveAutomaticCardTheme]); di luar musim hari raya ia
/// kembali ke Polos. Semua tanpa aset gambar / dependency baru, pola
/// murni dekorasi latar di belakang teks — teks putih tetap terbaca
/// di mode terang maupun gelap.
///
/// Sejak 2.9.43 tema hari raya yang aktif (manual maupun Otomatis
/// yang sedang musim) juga mewarnai SELURUH aplikasi lewat
/// [holidayAccentColor] — aksen efektif di AppState. Tema aksen
/// (Polos s.d. Mesh) tetap hanya mengubah kartu saldo seperti
/// sebelumnya; kartu ringkasan tidak berpola, hanya warnanya
/// mengikuti aksen efektif.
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
  mesh('mesh', 'card_theme_mesh'),

  /// Natal (2.9.42): hijau tua, salju, kerlip + ornamen emas/merah.
  /// Palet sendiri, tidak mengikuti aksen.
  christmas('christmas', 'card_theme_christmas'),

  /// Imlek (2.9.42): merah tua, lentera + awan emas.
  lunarNewYear('lunar_new_year', 'card_theme_lunar_new_year'),

  /// Idul Fitri (2.9.42): hijau zamrud/teal, bulan sabit + kubah.
  eid('eid', 'card_theme_eid'),

  /// Tahun Baru (2.9.42): navy ke ungu, kembang api emas/perak.
  newYear('new_year', 'card_theme_new_year'),

  /// Kemerdekaan (2.9.42): merah tua, gelombang + bintang putih.
  independence('independence', 'card_theme_independence'),

  /// Otomatis (2.9.42): tema mengikuti tanggal hari ini — hari raya
  /// yang sedang musim, selain itu Polos. Bukan tema visual sendiri;
  /// selalu di-resolve dulu lewat [effectiveBalanceCardTheme] sebelum
  /// digambar. Pilihan manual lain selalu menang atas mode ini.
  automatic('automatic', 'card_theme_automatic');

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

  /// Enam tema turunan warna aksen (2.9.41), urutan tampil di pemilih.
  static const accentThemes = [
    BalanceCardTheme.plain,
    BalanceCardTheme.waves,
    BalanceCardTheme.bubbles,
    BalanceCardTheme.diagonal,
    BalanceCardTheme.stars,
    BalanceCardTheme.mesh,
  ];

  /// Lima tema hari raya berpalet sendiri + Otomatis (2.9.42),
  /// ditampilkan berkelompok di bawah subjudul "Tema Hari Raya".
  static const holidayThemes = [
    BalanceCardTheme.christmas,
    BalanceCardTheme.lunarNewYear,
    BalanceCardTheme.eid,
    BalanceCardTheme.newYear,
    BalanceCardTheme.independence,
    BalanceCardTheme.automatic,
  ];
}

/// Warna gradasi latar kartu untuk [theme] dari [accent].
///
/// Tema aksen selain Mesh memakai gradasi aksen lama persis. Mesh
/// memakai empat turunan aksen dengan hue digeser (-45°, 0°, +40°,
/// +80°). Lightness Mesh dijepit maks 0.36: hue hasil geseran (mis.
/// biru -> teal) jauh lebih terang di mata daripada aksen asalnya,
/// jadi tanpa jepitan ini teks putih kalah kontras. Dengan jepitan,
/// kontras teks putih di semua aksen >= 2.5 (dites di
/// card_theme_test.dart).
///
/// Tema hari raya mengabaikan [accent] dan memakai paletnya sendiri —
/// semua stop cukup gelap sehingga kontras teks putih >= 4 (dites).
/// [BalanceCardTheme.automatic] bukan tema visual: ia harus di-resolve
/// dulu lewat [effectiveBalanceCardTheme]; di sini ia jatuh ke gradasi
/// Polos sebagai pengaman.
List<Color> balanceCardGradientColors(BalanceCardTheme theme, Color accent) {
  switch (theme) {
    case BalanceCardTheme.christmas:
      // Hijau tua pohon natal, makin terang ke kanan bawah.
      return const [Color(0xFF06281D), Color(0xFF0E5138), Color(0xFF146B4A)];
    case BalanceCardTheme.lunarNewYear:
      // Merah tua khas Imlek.
      return const [Color(0xFF7A0C0C), Color(0xFF9E1414), Color(0xFFB91C1C)];
    case BalanceCardTheme.eid:
      // Hijau zamrud ke teal.
      return const [Color(0xFF064E3B), Color(0xFF0B5F56), Color(0xFF0F766E)];
    case BalanceCardTheme.newYear:
      // Langit malam navy ke ungu.
      return const [Color(0xFF0F172A), Color(0xFF312E81), Color(0xFF5B21B6)];
    case BalanceCardTheme.independence:
      // Merah bendera, lebih terang dari merah Imlek.
      return const [Color(0xFF7F1D1D), Color(0xFFB91C1C), Color(0xFFDC2626)];
    case BalanceCardTheme.mesh:
      return [
        _shifted(
          accent,
          hueDelta: -45,
          lightnessDelta: -0.12,
          maxLightness: 0.36,
        ),
        _shifted(accent, lightnessDelta: -0.10, maxLightness: 0.36),
        _shifted(
          accent,
          hueDelta: 40,
          lightnessDelta: -0.18,
          maxLightness: 0.36,
        ),
        _shifted(
          accent,
          hueDelta: 80,
          lightnessDelta: -0.24,
          maxLightness: 0.36,
        ),
      ];
    case BalanceCardTheme.plain:
    case BalanceCardTheme.waves:
    case BalanceCardTheme.bubbles:
    case BalanceCardTheme.diagonal:
    case BalanceCardTheme.stars:
    case BalanceCardTheme.automatic:
      return balanceGradientColors(accent);
  }
}

/// Tanggal hari raya (H) Imlek 2026–2029. Jendela tema: H-7 s.d.
/// H+14 (sampai Cap Go Meh). Di luar tabel ini mode Otomatis tidak
/// menampilkan tema Imlek (tema manualnya tetap bisa dipilih).
const _lunarNewYearDates = [
  (2026, 2, 17),
  (2027, 2, 6),
  (2028, 1, 26),
  (2029, 2, 13),
];

/// Tanggal hari raya (H) Idul Fitri 2026–2029 menurut SKB Indonesia
/// (2028 ke atas masih perkiraan). Jendela tema: H-7 s.d. H+7.
const _eidDates = [(2026, 3, 21), (2027, 3, 10), (2028, 2, 26), (2029, 2, 14)];

/// Tema hari raya yang sedang musim pada [date] untuk mode Otomatis.
///
/// Jendela (inklusif): Tahun Baru 31 Des–2 Jan, Natal 1–30 Des,
/// Imlek H-7..H+14, Idul Fitri H-7..H+7, Kemerdekaan 10–20 Agu.
/// Di luar semua jendela hasilnya [BalanceCardTheme.plain]. Bila dua
/// jendela tumpang tindih (mis. Feb 2029: Imlek 13 Feb dan Idul
/// Fitri 14 Feb), yang dipilih adalah yang tanggal H-nya paling
/// dekat dengan [date]. Fungsi murni — tanggal diberikan sebagai
/// parameter, tidak membaca jam sistem, jadi bisa dites.
BalanceCardTheme resolveAutomaticCardTheme(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);
  // Kandidat: (tema, tanggal H, awal jendela relatif H, akhir jendela).
  final candidates = <(BalanceCardTheme, DateTime, int, int)>[];
  // Hari raya bertanggal tetap, dicek untuk tahun sekitar [date]
  // supaya jendela yang menyeberang tahun (31 Des–2 Jan) tertangkap.
  for (var year = date.year - 1; year <= date.year + 1; year++) {
    candidates.addAll([
      // Natal 1–30 Des = H(25 Des) -24 .. +5.
      (BalanceCardTheme.christmas, DateTime.utc(year, 12, 25), -24, 5),
      // Tahun Baru 31 Des–2 Jan = H(1 Jan) -1 .. +1.
      (BalanceCardTheme.newYear, DateTime.utc(year, 1, 1), -1, 1),
      // Kemerdekaan 10–20 Agu = H(17 Agu) -7 .. +3.
      (BalanceCardTheme.independence, DateTime.utc(year, 8, 17), -7, 3),
    ]);
  }
  for (final (y, m, d) in _lunarNewYearDates) {
    candidates.add((
      BalanceCardTheme.lunarNewYear,
      DateTime.utc(y, m, d),
      -7,
      14,
    ));
  }
  for (final (y, m, d) in _eidDates) {
    candidates.add((BalanceCardTheme.eid, DateTime.utc(y, m, d), -7, 7));
  }

  BalanceCardTheme? best;
  var bestDistance = 1 << 30;
  for (final (theme, hDay, from, to) in candidates) {
    final offset = day.difference(hDay).inDays;
    if (offset < from || offset > to) continue;
    if (offset.abs() < bestDistance) {
      bestDistance = offset.abs();
      best = theme;
    }
  }
  return best ?? BalanceCardTheme.plain;
}

/// Tema yang benar-benar digambar untuk pilihan user [selected]:
/// pilihan manual selalu menang; hanya [BalanceCardTheme.automatic]
/// yang mengikuti tanggal ([now], default hari ini).
BalanceCardTheme effectiveBalanceCardTheme(
  BalanceCardTheme selected, [
  DateTime? now,
]) {
  if (selected != BalanceCardTheme.automatic) return selected;
  return resolveAutomaticCardTheme(now ?? DateTime.now());
}

/// Apakah tema ini tema hari raya berpalet sendiri (2.9.42).
/// [BalanceCardTheme.automatic] bukan hari raya — ia harus
/// di-resolve dulu lewat [effectiveBalanceCardTheme].
extension BalanceCardThemeHoliday on BalanceCardTheme {
  bool get isHoliday => switch (this) {
    BalanceCardTheme.christmas ||
    BalanceCardTheme.lunarNewYear ||
    BalanceCardTheme.eid ||
    BalanceCardTheme.newYear ||
    BalanceCardTheme.independence => true,
    _ => false,
  };
}

/// Warna aksen khas hari raya (2.9.43): dipakai mewarnai seluruh
/// aplikasi — kartu ringkasan, tombol/FAB, ikon/tab terpilih, chip,
/// grafik, seed tema, tint latar — bila tema hari raya sedang aktif,
/// bukan hanya kartu saldo. Turunan terang dari palet kartu di
/// [balanceCardGradientColors] (satu sumber kebenaran di file ini):
/// cukup terang untuk tombol/teks aksen, kontras >= 3,2 terhadap
/// putih maupun latar gelap (dites di card_theme_test.dart).
///
/// Mengembalikan null untuk tema aksen + Otomatis (yang belum
/// di-resolve): pemanggil memakai warna aksen pilihan user.
Color? holidayAccentColor(BalanceCardTheme theme) {
  switch (theme) {
    case BalanceCardTheme.christmas:
      // Hijau natal (palet kartu #06281D -> #146B4A).
      return const Color(0xFF159947);
    case BalanceCardTheme.lunarNewYear:
      // Merah crimson Imlek (palet kartu #7A0C0C -> #B91C1C).
      return const Color(0xFFD7263D);
    case BalanceCardTheme.eid:
      // Hijau zamrud/teal (palet kartu #064E3B -> #0F766E).
      return const Color(0xFF0D9488);
    case BalanceCardTheme.newYear:
      // Ungu Tahun Baru (palet kartu #0F172A -> #5B21B6).
      return const Color(0xFF7C3AED);
    case BalanceCardTheme.independence:
      // Merah bendera, lebih terang dari merah Imlek
      // (palet kartu #7F1D1D -> #DC2626).
      return const Color(0xFFE62E2E);
    case BalanceCardTheme.plain:
    case BalanceCardTheme.waves:
    case BalanceCardTheme.bubbles:
    case BalanceCardTheme.diagonal:
    case BalanceCardTheme.stars:
    case BalanceCardTheme.mesh:
    case BalanceCardTheme.automatic:
      return null;
  }
}

/// Aksen efektif untuk pilihan tema [selected] dan Warna Kartu user
/// [userAccent] (2.9.43): warna khas hari raya bila tema efektifnya
/// hari raya (manual, atau Otomatis yang sedang musim pada [now]),
/// selain itu [userAccent] persis. Fungsi murni berparameter tanggal
/// supaya resolusi Otomatis bisa dites; AppState memakainya dengan
/// tanggal hari ini.
Color effectiveAccentColorFor({
  required BalanceCardTheme selected,
  required Color userAccent,
  DateTime? now,
}) {
  return holidayAccentColor(effectiveBalanceCardTheme(selected, now)) ??
      userAccent;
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
      case BalanceCardTheme.automatic:
        // Otomatis sudah di-resolve sebelum digambar; tanpa pola.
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
      case BalanceCardTheme.christmas:
        _paintChristmas(canvas, size);
      case BalanceCardTheme.lunarNewYear:
        _paintLunarNewYear(canvas, size);
      case BalanceCardTheme.eid:
        _paintEid(canvas, size);
      case BalanceCardTheme.newYear:
        _paintNewYear(canvas, size);
      case BalanceCardTheme.independence:
        _paintIndependence(canvas, size);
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

  /// Satu kerlip bintang empat-sudut di [center] berjari-jari [r].
  void _sparkle(Canvas canvas, Offset center, double r, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  /// Kerlip bintang empat-sudut + titik kecil, posisi deterministik
  /// (fraksi tetap) supaya tidak berubah-ubah tiap rebuild.
  void _paintStars(Canvas canvas, Size size, {Color color = Colors.white}) {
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
      _sparkle(
        canvas,
        Offset(size.width * fx, size.height * fy),
        unit * fr,
        color.withValues(alpha: alpha),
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
        Paint()..color = color.withValues(alpha: 0.45),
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

  /// Emas dekorasi tema hari raya.
  static const _gold = Color(0xFFF5C542);

  /// Natal: salju putih, kerlip emas, ornamen bola merah/emas
  /// bergelantungan dari tepi atas kanan.
  void _paintChristmas(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    // Salju: titik putih deterministik, ukuran + alpha bervariasi.
    const snow = [
      (0.06, 0.18, 0.020, 0.55),
      (0.16, 0.52, 0.014, 0.40),
      (0.24, 0.28, 0.026, 0.65),
      (0.34, 0.74, 0.016, 0.45),
      (0.42, 0.14, 0.018, 0.50),
      (0.50, 0.46, 0.012, 0.35),
      (0.58, 0.82, 0.022, 0.55),
      (0.64, 0.30, 0.014, 0.40),
      (0.72, 0.64, 0.018, 0.50),
      (0.84, 0.86, 0.024, 0.60),
      (0.94, 0.58, 0.014, 0.42),
      (0.12, 0.86, 0.016, 0.45),
      (0.46, 0.62, 0.020, 0.48),
    ];
    for (final (fx, fy, fr, alpha) in snow) {
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        math.max(1.2, unit * fr),
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
    // Kerlip emas kecil.
    for (final (fx, fy, fr) in [
      (0.20, 0.36, 0.040),
      (0.54, 0.20, 0.034),
      (0.70, 0.84, 0.038),
    ]) {
      _sparkle(
        canvas,
        Offset(size.width * fx, size.height * fy),
        unit * fr,
        _gold.withValues(alpha: 0.75),
      );
    }
    // Ornamen: tali dari tepi atas, tutup emas kecil, bola berwarna
    // dengan titik kilau putih.
    const ornaments = [
      (0.68, 0.30, 0.085, Color(0xFFF5C542)),
      (0.80, 0.46, 0.115, Color(0xFFDC2626)),
      (0.92, 0.28, 0.095, Color(0xFFF5C542)),
    ];
    for (final (fx, fy, fr, color) in ornaments) {
      final center = Offset(size.width * fx, size.height * fy);
      final r = unit * fr;
      canvas.drawLine(
        Offset(center.dx, 0),
        Offset(center.dx, center.dy - r),
        Paint()
          ..color = _gold.withValues(alpha: 0.55)
          ..strokeWidth = math.max(1, unit * 0.008),
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy - r),
          width: r * 0.55,
          height: r * 0.32,
        ),
        Paint()..color = _gold.withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()..color = color.withValues(alpha: 0.92),
      );
      canvas.drawCircle(
        center + Offset(-r * 0.35, -r * 0.35),
        r * 0.22,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
  }

  /// Imlek: lingkaran/awan emas tembus pandang + lentera emas
  /// bergelantungan dari tepi atas kanan.
  void _paintLunarNewYear(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    // Awan/lingkaran emas tembus pandang.
    const clouds = [
      (0.10, 0.82, 0.30),
      (0.26, 0.92, 0.22),
      (0.52, 0.16, 0.18),
      (0.64, 0.88, 0.26),
    ];
    for (final (fx, fy, fr) in clouds) {
      final center = Offset(size.width * fx, size.height * fy);
      canvas.drawCircle(
        center,
        unit * fr,
        Paint()..color = _gold.withValues(alpha: 0.07),
      );
      canvas.drawCircle(
        center,
        unit * fr,
        Paint()
          ..color = _gold.withValues(alpha: 0.20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, unit * 0.012),
      );
    }
    // Titik emas kecil.
    for (final (fx, fy) in [(0.14, 0.24), (0.36, 0.52), (0.58, 0.36)]) {
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        math.max(1.2, unit * 0.016),
        Paint()..color = _gold.withValues(alpha: 0.65),
      );
    }
    // Lentera: tali, tutup, badan lonjong berusuk, rumbai di bawah.
    const lanterns = [
      (0.78, 0.38, 0.150),
      (0.93, 0.26, 0.110),
      (0.64, 0.20, 0.085),
    ];
    for (final (fx, fy, fr) in lanterns) {
      final center = Offset(size.width * fx, size.height * fy);
      final ry = unit * fr;
      final rx = ry * 0.82;
      canvas.drawLine(
        Offset(center.dx, 0),
        Offset(center.dx, center.dy - ry),
        Paint()
          ..color = _gold.withValues(alpha: 0.55)
          ..strokeWidth = math.max(1, unit * 0.008),
      );
      // Badan lentera.
      canvas.drawOval(
        Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
        Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.92),
      );
      // Rusuk vertikal melengkung.
      final ribPaint = Paint()
        ..color = const Color(0xFFB45309).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, unit * 0.010);
      for (final t in [-0.62, -0.32, 0.0, 0.32, 0.62]) {
        final path = Path()
          ..moveTo(center.dx, center.dy - ry)
          ..quadraticBezierTo(
            center.dx + rx * t * 1.7,
            center.dy,
            center.dx,
            center.dy + ry,
          );
        canvas.drawPath(path, ribPaint);
      }
      // Tutup atas + bawah.
      for (final dy in [-ry, ry]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(center.dx, center.dy + dy),
            width: rx * 0.72,
            height: ry * 0.20,
          ),
          Paint()..color = const Color(0xFF991B1B).withValues(alpha: 0.95),
        );
      }
      // Rumbai: tiga garis pendek di bawah lentera.
      final tasselPaint = Paint()
        ..color = _gold.withValues(alpha: 0.85)
        ..strokeWidth = math.max(1, unit * 0.010)
        ..strokeCap = StrokeCap.round;
      for (final t in [-0.30, 0.0, 0.30]) {
        canvas.drawLine(
          Offset(center.dx + rx * t, center.dy + ry * 1.10),
          Offset(center.dx + rx * t * 1.5, center.dy + ry * 1.62),
          tasselPaint,
        );
      }
    }
  }

  /// Idul Fitri: bulan sabit + bintang emas di kanan atas, siluet
  /// kubah masjid halus di sepanjang bagian bawah kartu.
  void _paintEid(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    // Bulan sabit: lingkaran besar dikurangi lingkaran bergeser
    // (even-odd), jadi tidak perlu menebak warna latar gradasi.
    final crescentCenter = Offset(size.width * 0.86, size.height * 0.30);
    final crescentR = unit * 0.20;
    final crescent = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: crescentCenter, radius: crescentR))
      ..addOval(
        Rect.fromCircle(
          center: crescentCenter + Offset(crescentR * 0.45, -crescentR * 0.30),
          radius: crescentR * 0.82,
        ),
      );
    canvas.drawPath(crescent, Paint()..color = _gold.withValues(alpha: 0.92));
    _sparkle(
      canvas,
      Offset(size.width * 0.74, size.height * 0.18),
      unit * 0.045,
      _gold.withValues(alpha: 0.85),
    );
    _sparkle(
      canvas,
      Offset(size.width * 0.60, size.height * 0.34),
      unit * 0.032,
      Colors.white.withValues(alpha: 0.55),
    );
    for (final (fx, fy) in [(0.16, 0.20), (0.36, 0.12), (0.50, 0.26)]) {
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        math.max(1.2, unit * 0.014),
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
    // Siluet masjid: tanah, kubah tengah + samping, dua menara.
    final silhouette = Paint()..color = Colors.black.withValues(alpha: 0.18);
    final baseY = size.height;
    final groundY = size.height * 0.90;
    canvas.drawRect(Rect.fromLTRB(0, groundY, size.width, baseY), silhouette);
    void dome(double fx, double r) {
      final cx = size.width * fx;
      final path = Path()
        ..moveTo(cx - r, groundY)
        ..arcToPoint(
          Offset(cx + r, groundY),
          radius: Radius.circular(r),
          clockwise: true,
        )
        ..close();
      canvas.drawPath(path, silhouette);
      // Puncak kubah: garis kecil + titik.
      canvas.drawLine(
        Offset(cx, groundY - r),
        Offset(cx, groundY - r * 1.28),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.18)
          ..strokeWidth = math.max(1.2, unit * 0.014),
      );
      canvas.drawCircle(
        Offset(cx, groundY - r * 1.36),
        math.max(1.4, unit * 0.020),
        silhouette,
      );
    }

    dome(0.50, unit * 0.30);
    dome(0.30, unit * 0.19);
    dome(0.70, unit * 0.19);
    void minaret(double fx) {
      final cx = size.width * fx;
      final w = unit * 0.055;
      final topY = size.height * 0.52;
      canvas.drawRect(
        Rect.fromLTRB(cx - w / 2, topY, cx + w / 2, groundY),
        silhouette,
      );
      // Balkon menara.
      canvas.drawRect(
        Rect.fromLTRB(cx - w, size.height * 0.64, cx + w, size.height * 0.69),
        silhouette,
      );
      // Atap kerucut menara.
      final roof = Path()
        ..moveTo(cx - w * 0.95, topY)
        ..lineTo(cx, topY - unit * 0.16)
        ..lineTo(cx + w * 0.95, topY)
        ..close();
      canvas.drawPath(roof, silhouette);
    }

    minaret(0.12);
    minaret(0.88);
  }

  /// Tahun Baru: kembang api emas/perak/ungu muda menyebar dari
  /// beberapa titik, plus titik bintang kecil.
  void _paintNewYear(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    void burst(double fx, double fy, double fr, Color color, int rays) {
      final center = Offset(size.width * fx, size.height * fy);
      final r = unit * fr;
      final paint = Paint()
        ..color = color.withValues(alpha: 0.85)
        ..strokeWidth = math.max(1.4, unit * 0.018)
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < rays; i++) {
        final angle = i / rays * math.pi * 2 + fx * 3;
        final dir = Offset(math.cos(angle), math.sin(angle));
        final outer = r * (i.isEven ? 1.0 : 0.68);
        canvas.drawLine(center + dir * (r * 0.22), center + dir * outer, paint);
        canvas.drawCircle(
          center + dir * (outer + r * 0.10),
          math.max(1.2, unit * 0.016),
          Paint()..color = color.withValues(alpha: 0.9),
        );
      }
      canvas.drawCircle(
        center,
        math.max(1.6, unit * 0.024),
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }

    burst(0.78, 0.32, 0.34, _gold, 12);
    burst(0.56, 0.64, 0.24, const Color(0xFFE5E7EB), 10);
    burst(0.94, 0.74, 0.20, const Color(0xFFC4B5FD), 10);
    for (final (fx, fy) in [
      (0.10, 0.20),
      (0.24, 0.62),
      (0.38, 0.16),
      (0.66, 0.14),
      (0.88, 0.52),
    ]) {
      canvas.drawCircle(
        Offset(size.width * fx, size.height * fy),
        math.max(1.2, unit * 0.013),
        Paint()..color = Colors.white.withValues(alpha: 0.60),
      );
    }
  }

  /// Kemerdekaan: gelombang putih tembus pandang di bawah + bintang
  /// putih, di atas gradasi merah bendera.
  void _paintIndependence(Canvas canvas, Size size) {
    _paintWaves(canvas, size);
    _paintStars(canvas, size);
  }

  @override
  bool shouldRepaint(BalanceCardPatternPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.accent != accent;
}
