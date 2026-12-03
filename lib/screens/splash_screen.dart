import 'package:flutter/material.dart';

/// Sisa waktu splash (2.9.36): total 30 detik sejak aplikasi dibuka
/// (termasuk waktu native splash / inisialisasi), seperti splash
/// aplikasi Nihongo Santai. Nol bila sudah lewat.
Duration splashRemaining(
  DateTime startedAt,
  DateTime now, {
  Duration total = const Duration(seconds: 30),
}) {
  final remaining = total - now.difference(startedAt);
  return remaining.isNegative ? Duration.zero : remaining;
}

/// Layar splash DasboardReports (2.9.36) — meniru gaya splash aplikasi
/// Nihongo Santai: latar penuh warna aksen, logo besar membulat, nama
/// aplikasi + subjudul putih, dan petunjuk "Ketuk untuk lanjut".
///
/// Tampil hanya saat aplikasi dibuka (bukan tiap ganti halaman),
/// selama 30 detik sejak aplikasi dibuka, dan bisa dilewati dengan
/// ketukan di mana saja supaya tidak menjebak pengguna.
class SplashScreen extends StatelessWidget {
  /// Warna aksen aktif (latar splash mengikuti aksen).
  final Color accent;

  /// Sisa waktu tampil (untuk bilah progres); 30 detik saat baru dibuka.
  final Duration remaining;

  /// Dipanggil saat pengguna mengetuk layar (skip).
  final VoidCallback onSkip;

  const SplashScreen({
    super.key,
    required this.accent,
    required this.remaining,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSkip,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: accent,
        body: SafeArea(
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.scale(
                    scale: 0.92 + 0.08 * value,
                    child: child,
                  ),
                );
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(80),
                    child: Image.asset(
                      'assets/logo.png',
                      width: 160,
                      height: 160,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 160,
                        height: 160,
                        color: Colors.white,
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 80,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'DasboardReports',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pemasukan, Pengeluaran & Tagihan',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 17,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 64),
                  // Bilah progres sisa waktu splash (30 detik).
                  SizedBox(
                    width: 160,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: remaining,
                      builder: (context, value, _) {
                        return LinearProgressIndicator(
                          value: value,
                          backgroundColor: Colors.white.withValues(
                            alpha: 0.25,
                          ),
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ketuk untuk lanjut',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
