import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens — PERSIS dari `:root` di index.html web app.
/// Jangan ubah warna/skema: elegan = presentasi lebih rapi, bukan tema baru.
class AppColors {
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color muted = Color(0xFF8E8E93);
  static const Color gray = Color(0xFFF2F2F7);
  static const Color pageBg = Color(0xFFF5F5F5);
  static const Color navDark = Color(0xFF1C1C1E);
  static const Color purple = Color(0xFF9B65F7);
  static const Color blue = Color(0xFF2A94F6);
  static const Color green = Color(0xFF0DB35C);
  static const Color orange = Color(0xFFF2780C);
  static const Color danger = Color(0xFFFF3B30);
  static const Color border = Color(0xFFE5E5EA);
  static const Color amber = Color(0xFFFBBF24);
  static const Color deepPurple = Color(0xFF4338CA);
  static const Color deepPurpleDark = Color(0xFF1E1B4B);

  /// Warna folder card berurutan seperti web (ungu, biru, hijau, oranye).
  static const List<Color> folderColors = [purple, blue, green, orange];

  // ---------- Palet mode gelap (2.9.34) ----------
  static const Color darkBg = Color(0xFF121214);
  static const Color darkCard = Color(0xFF1E1E22);
  static const Color darkSoft = Color(0xFF26262B);
  static const Color darkBorder = Color(0xFF2E2E33);
  static const Color darkMuted = Color(0xFF9A9AA2);
}

/// Pilihan warna aksen kartu (2.9.34, pola aplikasi Nihongo Santai:
/// aksen dipilih user, tersimpan, dipakai sebagai seed tema + warna
/// folder card / tombol aksen). Urutan SAMA dengan [AppColors.folderColors].
class AppAccent {
  final String labelKey;
  final Color color;

  const AppAccent(this.labelKey, this.color);

  static const List<AppAccent> options = [
    AppAccent('accent_purple', AppColors.purple),
    AppAccent('accent_blue', AppColors.blue),
    AppAccent('accent_green', AppColors.green),
    AppAccent('accent_orange', AppColors.orange),
  ];

  /// Indeks tersimpan -> 0..3 (nilai rusak di luar rentang dijepit).
  static int parseIndex(int? value) {
    if (value == null) return 0;
    return value.clamp(0, options.length - 1);
  }

  static Color colorForIndex(int index) => options[parseIndex(index)].color;
}

/// Warna kartu mengikuti aksen (2.9.36 — laporan user 2 Des 2026:
/// pemilih aksen 2.9.34 hanya mengubah logo/seed, kartunya tetap
/// ungu-biru-hijau-oranye. Sekarang keempat kartu Ringkasan Beranda
/// memakai gradasi warna aksen pilihan user).
///
/// Tangga lightness relatif terhadap aksen (hue nyaris sama, hanya
/// digeser sedikit pada kartu 2-3 supaya tetap terasa berbeda):
/// [0] Pemasukan = aksen utuh, [1] Pengeluaran = −0.10,
/// [2] Tagihan = −0.18 (hue +0.03), [3] Piutang = −0.27 (hue −0.03).
/// Semua turunan lebih gelap dari aksen dasar — aksen dasar sendiri
/// sudah dipakai dengan teks putih di desain lama — jadi teks putih
/// tetap terbaca di mode terang maupun gelap.
List<Color> summaryCardColors(Color accent) {
  return [
    _accentShade(accent),
    _accentShade(accent, lightnessDelta: -0.10),
    _accentShade(accent, lightnessDelta: -0.18, hueDelta: 0.03),
    _accentShade(accent, lightnessDelta: -0.27, hueDelta: -0.03),
  ];
}

/// Gradasi kartu saldo utama (Main balance): aksen -> aksen digelapkan.
List<Color> balanceGradientColors(Color accent) => [
  accent,
  _accentShade(accent, lightnessDelta: -0.18),
];

/// Aksen digeser lightness (dan sedikit hue). Lightness dijepit
/// 0.12..0.85 supaya tidak jadi hitam pekat atau terlalu pucat
/// untuk teks putih.
Color _accentShade(
  Color base, {
  double lightnessDelta = 0,
  double hueDelta = 0,
}) {
  final hsl = HSLColor.fromColor(base);
  final lightness = (hsl.lightness + lightnessDelta).clamp(0.12, 0.85);
  final hue = (hsl.hue + hueDelta * 360) % 360;
  return hsl.withLightness(lightness).withHue(hue).toColor();
}

class AppRadius {
  static const double card = 20.0;
  static const double panel = 20.0;
  static const double sheet = 28.0;
  static const double pill = 36.0;
  static const double input = 14.0;
  static const double chip = 14.0;
}

class AppShadows {
  static List<BoxShadow> get soft => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
  static List<BoxShadow> get nav => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.20),
      blurRadius: 25,
      offset: const Offset(0, 10),
    ),
  ];
  static List<BoxShadow> get fab => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.20),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
}

/// Dekorasi kartu standar (terang): putih, radius 20, border abu,
/// shadow lembut. Untuk kartu yang harus ikut mode gelap pakai
/// [cardDecorationFor] — jangan pakai ini di layar utama.
BoxDecoration cardDecoration({double radius = AppRadius.card}) {
  return BoxDecoration(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: AppColors.border),
    boxShadow: AppShadows.soft,
  );
}

/// Apakah tema aktif sedang gelap — dipakai widget untuk memilih warna
/// permukaan / ikon yang tidak bisa diambil dari ThemeData.
bool isDarkMode(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Warna permukaan kartu sesuai tema aktif (putih / abu gelap).
Color cardSurface(BuildContext context) =>
    isDarkMode(context) ? AppColors.darkCard : AppColors.white;

/// Warna permukaan lembut (chip, baris pengaturan, container abu)
/// sesuai tema aktif.
Color softSurface(BuildContext context) =>
    isDarkMode(context) ? AppColors.darkSoft : AppColors.gray;

/// Warna border sesuai tema aktif.
Color borderColorOf(BuildContext context) =>
    isDarkMode(context) ? AppColors.darkBorder : AppColors.border;

/// Warna teks utama sesuai tema aktif (2.9.45 — laporan user 20 Des
/// 2026: nominal pengeluaran & label chip hitam hardcoded tidak
/// terbaca di mode gelap). Nilai sama persis dengan titleColor di
/// [buildAppTheme]: hitam di terang, putih di gelap — mode terang
/// tidak berubah sama sekali.
Color primaryTextColor(BuildContext context) =>
    isDarkMode(context) ? AppColors.white : AppColors.black;

/// Warna teks sekunder (muted) sesuai tema aktif (2.9.45): sama
/// persis dengan mutedColor di [buildAppTheme] — [AppColors.muted]
/// di terang, [AppColors.darkMuted] yang sedikit lebih terang di
/// gelap supaya subjudul tetap terbaca.
Color mutedTextColor(BuildContext context) =>
    isDarkMode(context) ? AppColors.darkMuted : AppColors.muted;

/// Dekorasi kartu standar yang ikut tema aktif.
BoxDecoration cardDecorationFor(
  BuildContext context, {
  double radius = AppRadius.card,
}) {
  final dark = isDarkMode(context);
  return BoxDecoration(
    color: dark ? AppColors.darkCard : AppColors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: dark ? AppColors.darkBorder : AppColors.border),
    boxShadow: dark ? null : AppShadows.soft,
  );
}

/// Warna latar scaffold/app bar. Tanpa [tintBackground] sama persis
/// dengan 2.9.42 (putih / [AppColors.darkBg]). Dengan tint (2.9.43,
/// tema hari raya aktif): tint halus turunan [accent] — sangat muda
/// di mode terang, gelap bertint di mode gelap — supaya perubahan
/// terasa di seluruh layar tanpa mengorbankan keterbacaan teks.
/// Kartu tetap putih/abu gelap di atasnya.
Color scaffoldBackgroundFor({
  required bool isDark,
  required Color accent,
  bool tintBackground = false,
}) {
  final base = isDark ? AppColors.darkBg : AppColors.white;
  if (!tintBackground) return base;
  return Color.alphaBlend(accent.withValues(alpha: isDark ? 0.10 : 0.07), base);
}

/// Tema aplikasi. [isDark] = mode gelap (2.9.34), [accent] = aksen
/// efektif (seed color + folder card; sejak 2.9.43 bisa warna khas
/// hari raya). [tintBackground] = beri tint latar halus turunan
/// [accent] (2.9.43, hanya saat tema hari raya aktif — di luar itu
/// latar persis seperti sebelumnya). Default: terang + ungu.
ThemeData buildAppTheme({
  bool isDark = false,
  Color accent = AppColors.purple,
  bool tintBackground = false,
}) {
  final titleColor = isDark ? AppColors.white : AppColors.black;
  final mutedColor = isDark ? AppColors.darkMuted : AppColors.muted;
  final border = isDark ? AppColors.darkBorder : AppColors.border;
  final scaffoldBg = scaffoldBackgroundFor(
    isDark: isDark,
    accent: accent,
    tintBackground: tintBackground,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      brightness: isDark ? Brightness.dark : Brightness.light,
    ),
    scaffoldBackgroundColor: scaffoldBg,
    cardColor: isDark ? AppColors.darkCard : AppColors.white,
    dividerColor: border,
    appBarTheme: AppBarTheme(
      backgroundColor: scaffoldBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: titleColor,
    ),
  );

  final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
      .copyWith(
        // Judul besar (saldo utama): 32, extra-bold, letter-spacing -1.
        displayLarge: GoogleFonts.plusJakartaSans(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
          color: titleColor,
        ),
        headlineMedium: GoogleFonts.plusJakartaSans(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: titleColor,
        ),
        titleLarge: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: titleColor,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: titleColor,
        ),
        titleSmall: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: titleColor,
        ),
        bodyMedium: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: titleColor,
        ),
        bodySmall: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: mutedColor,
        ),
        labelSmall: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: mutedColor,
        ),
      );

  return base.copyWith(
    textTheme: textTheme,
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: isDark ? AppColors.white : AppColors.black,
        foregroundColor: isDark ? AppColors.black : AppColors.white,
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? AppColors.darkSoft : AppColors.gray,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: titleColor),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );
}
