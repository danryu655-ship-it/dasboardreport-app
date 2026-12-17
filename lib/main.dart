import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'screens/home_shell.dart';
import 'screens/lock_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Waktu aplikasi mulai dibuka (untuk menghitung durasi splash
  // 30 detik, seperti aplikasi Nihongo Santai).
  final startedAt = DateTime.now();
  // Locale id-ID untuk format tanggal/Rupiah (cerminan Intl web).
  await initializeDateFormatting('id_ID', null);
  runApp(DasboardReportApp(startedAt: startedAt));
}

class DasboardReportApp extends StatelessWidget {
  const DasboardReportApp({super.key, required this.startedAt});

  /// Waktu aplikasi mulai dibuka (untuk durasi splash).
  final DateTime startedAt;

  @override
  Widget build(BuildContext context) {
    // Provider dibuat di sini (bukan di main) agar setiap entry point
    // — aplikasi maupun widget test — selalu punya AppState di atas RootGate.
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: Consumer<AppState>(
        builder: (context, state, _) => MaterialApp(
          title: 'DasboardReports',
          debugShowCheckedModeBanner: false,
          // Tema ikut pilihan user (2.9.34): terang/gelap + warna aksen,
          // tersimpan di SharedPreferences dan dimuat di AppState.init.
          // 2.9.43: aksen yang dipakai adalah aksen EFEKTIF — tema
          // hari raya aktif mewarnai seluruh aplikasi (seed + tint
          // latar), di luar itu aksen pilihan user seperti biasa.
          theme: buildAppTheme(
            accent: state.effectiveAccentColor,
            tintBackground: state.isHolidayThemeActive,
          ),
          darkTheme: buildAppTheme(
            isDark: true,
            accent: state.effectiveAccentColor,
            tintBackground: state.isHolidayThemeActive,
          ),
          themeMode: state.isDark ? ThemeMode.dark : ThemeMode.light,
          home: RootGate(startedAt: startedAt),
        ),
      ),
    );
  }
}

/// Gerbang awal: splash (saat dibuka) → inisialisasi state → welcome
/// (tanpa profil) → kunci PIN (bila ada) → shell utama.
/// Listener di root mereset timer idle di setiap interaksi (cerminan web).
class RootGate extends StatefulWidget {
  const RootGate({super.key, required this.startedAt});

  /// Waktu aplikasi mulai dibuka (untuk durasi splash).
  final DateTime startedAt;

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  late final Future<void> _initFuture;
  bool _showSplash = true;
  Timer? _splashTimer;
  Duration _splashRemaining = const Duration(seconds: 30);

  /// Splash tampil total 30 detik sejak aplikasi dibuka (2.9.36,
  /// seperti aplikasi Nihongo Santai), bisa di-skip dengan ketukan.
  /// Inisialisasi state tetap jalan di belakang splash — splash tidak
  /// menunda sinkronisasi/import, dan kunci PIN (bila ada) muncul
  /// setelah splash selesai/di-skip.
  static const _splashTotal = Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    _initFuture = context.read<AppState>().init().then((_) {
      if (mounted) {
        context.read<AppState>().startIdleTimer();
      }
    });
    final remaining = splashRemaining(
      widget.startedAt,
      DateTime.now(),
      total: _splashTotal,
    );
    if (remaining == Duration.zero) {
      _showSplash = false;
    } else {
      _splashRemaining = remaining;
      _splashTimer = Timer(remaining, () {
        if (mounted) setState(() => _showSplash = false);
      });
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  void _skipSplash() {
    _splashTimer?.cancel();
    if (_showSplash) setState(() => _showSplash = false);
  }

  @override
  Widget build(BuildContext context) {
    // Splash hanya saat aplikasi dibuka (bukan tiap ganti halaman):
    // _showSplash hanya benar sekali per proses, dan kunci PIN /
    // idle-lock sesudahnya tidak memunculkan splash lagi.
    if (_showSplash) {
      return SplashScreen(
        accent: context.watch<AppState>().effectiveAccentColor,
        remaining: _splashRemaining,
        onSkip: _skipSplash,
      );
    }
    return FutureBuilder<void>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: Center(
              child: CircularProgressIndicator(
                color: context.watch<AppState>().effectiveAccentColor,
              ),
            ),
          );
        }
        return Consumer<AppState>(
          builder: (context, state, _) {
            Widget child;
            if (state.profiles.isEmpty || state.activeProfile == null) {
              child = const WelcomeScreen();
            } else if (state.isLocked) {
              child = const LockScreen(mode: 'verify');
            } else {
              child = const HomeShell();
            }
            return Listener(
              onPointerDown: (_) => state.touch(),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: child,
              ),
            );
          },
        );
      },
    );
  }
}
