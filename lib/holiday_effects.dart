import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'card_theme.dart';

/// Efek animasi per hari raya (2.9.44) — lapisan dekorasi di atas
/// seluruh aplikasi saat tema hari raya sedang efektif (dipilih
/// manual, atau Otomatis yang sedang musim) dan toggle "Efek Hari
/// Raya" di Lainnya menyala.
///
/// Semua efek digambar [CustomPainter] dengan partikel secukupnya
/// (±40–70; lampion/ketupat lebih sedikit karena bentuknya besar),
/// tanpa aset/dependency baru, posisi awal deterministik dari seed
/// tetap supaya stabil antar-build. Overlay [IgnorePointer] +
/// [RepaintBoundary]: sentuhan/scroll tidak terganggu dan konten di
/// bawahnya tidak ikut repaint. Ticker hanya berjalan selama overlay
/// tampil dan aplikasi di latar depan — di luar itu tidak ada
/// animasi yang berjalan sama sekali (hemat baterai).
enum HolidayEffect {
  /// Natal: salju jatuh perlahan dengan goyangan horizontal halus.
  snow,

  /// Tahun Baru: petasan meledak berkala, titik menyebar lalu pudar.
  fireworks,

  /// Imlek: lampion kecil melayang naik dengan ayunan halus.
  /// (Barongsai tidak digambar — terlalu kompleks tanpa aset.)
  lanterns,

  /// Idul Fitri: bintang emas berkelip + ketupat kecil melayang.
  eidStars,

  /// Kemerdekaan: konfeti merah-putih jatuh berputar perlahan.
  confetti,
}

/// Pemetaan tema kartu efektif -> efeknya. Tema aksen (Polos s.d.
/// Mesh) dan Otomatis yang belum di-resolve tidak punya efek —
/// pemanggil wajib mengoper tema efektif
/// ([effectiveBalanceCardTheme]), sama seperti permukaan kartu.
HolidayEffect? holidayEffectForTheme(BalanceCardTheme theme) => switch (theme) {
  BalanceCardTheme.christmas => HolidayEffect.snow,
  BalanceCardTheme.newYear => HolidayEffect.fireworks,
  BalanceCardTheme.lunarNewYear => HolidayEffect.lanterns,
  BalanceCardTheme.eid => HolidayEffect.eidStars,
  BalanceCardTheme.independence => HolidayEffect.confetti,
  _ => null,
};

/// Overlay efek hari raya. Pasang hanya bila tema hari raya efektif
/// dan toggle menyala (lihat AppState.showHolidayEffects) — widget
/// ini sendiri selalu menganimasi selama terpasang dan aplikasi di
/// latar depan.
class HolidayEffectsOverlay extends StatefulWidget {
  /// Tema kartu efektif (sudah di-resolve dari Otomatis).
  final BalanceCardTheme theme;

  /// Mode gelap aktif — beberapa warna partikel menyesuaikan supaya
  /// tetap terlihat (mis. salju putih di latar terang diganti
  /// biru-abu lembut).
  final bool dark;

  const HolidayEffectsOverlay({
    super.key,
    required this.theme,
    required this.dark,
  });

  @override
  State<HolidayEffectsOverlay> createState() => _HolidayEffectsOverlayState();
}

class _HolidayEffectsOverlayState extends State<HolidayEffectsOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Jam animasi: nilai controller (0..1) x 3600 = detik berjalan.
  /// Berhenti (stop) membekukan nilai, forward melanjutkan dari nilai
  /// yang sama — jeda latar tidak membuat partikel melompat. Setelah
  /// sejam penuh controller diulang dari awal (lompatan sekali sejam,
  /// tidak terasa).
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3600),
  );

  late HolidayEffect _effect;
  late List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _effect = holidayEffectForTheme(widget.theme) ?? HolidayEffect.snow;
    _particles = _generateParticles(_effect);
    _clock.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _clock.forward(from: 0);
      }
    });
    _clock.forward();
  }

  @override
  void didUpdateWidget(HolidayEffectsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final effect = holidayEffectForTheme(widget.theme);
    if (effect != null && effect != _effect) {
      _effect = effect;
      _particles = _generateParticles(_effect);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Hemat baterai: ticker berhenti saat aplikasi tidak di depan.
    if (state == AppLifecycleState.resumed) {
      if (!_clock.isAnimating) _clock.forward();
    } else {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _HolidayEffectPainter(
            effect: _effect,
            particles: _particles,
            dark: widget.dark,
            clock: _clock,
          ),
        ),
      ),
    );
  }
}

/// Parameter satu partikel; field dipakai bergantian antar-efek.
class _Particle {
  /// Posisi awal sebagai fraksi lebar/tinggi layar (0..1).
  final double x;
  final double y;

  /// Kecepatan vertikal (fraksi tinggi layar per detik).
  final double speed;

  /// Ukuran dasar (jari-jari / setengah lebar, px logis).
  final double size;

  /// Amplitudo goyangan horizontal (px) dan frekuensinya (rad/detik).
  final double swayAmp;
  final double swayFreq;

  /// Fase awal goyangan/kedip/putaran.
  final double phase;

  /// Opasitas dasar 0..1.
  final double alpha;

  /// Indeks varian warna/bentuk.
  final int variant;

  /// Kecepatan putaran (rad/detik) untuk konfeti/ketupat.
  final double spin;

  const _Particle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.swayAmp,
    required this.swayFreq,
    required this.phase,
    required this.alpha,
    required this.variant,
    required this.spin,
  });
}

/// Partikel deterministik per efek (seed tetap per efek).
List<_Particle> _generateParticles(HolidayEffect effect) {
  final rng = math.Random(0xDA5B0 + effect.index * 7919);
  double range(double min, double max) => min + rng.nextDouble() * (max - min);

  switch (effect) {
    case HolidayEffect.snow:
      return [
        for (var i = 0; i < 55; i++)
          _Particle(
            x: rng.nextDouble(),
            y: rng.nextDouble(),
            speed: range(0.028, 0.065),
            size: range(1.2, 3.4),
            swayAmp: range(6, 18),
            swayFreq: range(0.5, 1.1),
            phase: range(0, math.pi * 2),
            alpha: range(0.35, 0.8),
            variant: i % 3,
            spin: 0,
          ),
      ];
    case HolidayEffect.fireworks:
      // Satu partikel = satu slot ledakan; titik-titik ledakannya
      // diturunkan dari seed slot + nomor siklus saat menggambar.
      return [
        for (var i = 0; i < 7; i++)
          _Particle(
            x: range(0.12, 0.88),
            y: range(0.10, 0.55),
            speed: range(2.6, 4.4), // periode siklus ledakan (detik)
            size: range(58, 128), // jari-jari sebaran maksimum (px)
            swayAmp: 0,
            swayFreq: 0,
            phase: range(0, 4.4), // jeda awal siklus
            alpha: 1,
            variant: i % 3,
            spin: 0,
          ),
      ];
    case HolidayEffect.lanterns:
      return [
        for (var i = 0; i < 12; i++)
          _Particle(
            x: (i + 0.5) / 12 + range(-0.02, 0.02),
            y: rng.nextDouble(),
            speed: range(0.011, 0.022),
            size: range(9, 15), // setengah lebar badan lampion (px)
            swayAmp: range(8, 20),
            swayFreq: range(0.35, 0.7),
            phase: range(0, math.pi * 2),
            alpha: range(0.7, 0.92),
            variant: i % 2,
            spin: 0,
          ),
      ];
    case HolidayEffect.eidStars:
      return [
        // 44 bintang berkelip (variant 0) ...
        for (var i = 0; i < 44; i++)
          _Particle(
            x: rng.nextDouble(),
            y: rng.nextDouble(),
            speed: 0,
            size: range(2.2, 5.2),
            swayAmp: 0,
            swayFreq: range(0.8, 2.0),
            phase: range(0, math.pi * 2),
            alpha: range(0.35, 0.85),
            variant: 0,
            spin: 0,
          ),
        // ... + 8 ketupat melayang sangat halus (variant 1).
        for (var i = 0; i < 8; i++)
          _Particle(
            x: (i + 0.5) / 8 + range(-0.03, 0.03),
            y: range(0.08, 0.85),
            speed: range(0.004, 0.009),
            size: range(8, 12),
            swayAmp: range(5, 11),
            swayFreq: range(0.3, 0.55),
            phase: range(0, math.pi * 2),
            alpha: range(0.55, 0.8),
            variant: 1,
            spin: range(0.05, 0.14),
          ),
      ];
    case HolidayEffect.confetti:
      return [
        for (var i = 0; i < 60; i++)
          _Particle(
            x: rng.nextDouble(),
            y: rng.nextDouble(),
            speed: range(0.045, 0.105),
            size: range(2.6, 4.4), // setengah lebar potongan (px)
            swayAmp: range(10, 26),
            swayFreq: range(0.7, 1.5),
            phase: range(0, math.pi * 2),
            alpha: range(0.55, 0.9),
            variant: i % 2, // 0 merah, 1 putih/mawar
            spin: range(0.8, 2.2),
          ),
      ];
  }
}

class _HolidayEffectPainter extends CustomPainter {
  final HolidayEffect effect;
  final List<_Particle> particles;
  final bool dark;
  final AnimationController clock;

  _HolidayEffectPainter({
    required this.effect,
    required this.particles,
    required this.dark,
    required this.clock,
  }) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = clock.value * 3600; // detik berjalan
    switch (effect) {
      case HolidayEffect.snow:
        _paintSnow(canvas, size, t);
      case HolidayEffect.fireworks:
        _paintFireworks(canvas, size, t);
      case HolidayEffect.lanterns:
        _paintLanterns(canvas, size, t);
      case HolidayEffect.eidStars:
        _paintEid(canvas, size, t);
      case HolidayEffect.confetti:
        _paintConfetti(canvas, size, t);
    }
  }

  @override
  bool shouldRepaint(_HolidayEffectPainter oldDelegate) =>
      oldDelegate.effect != effect ||
      oldDelegate.dark != dark ||
      oldDelegate.particles != particles;

  // ---------- Natal: salju ----------
  void _paintSnow(Canvas canvas, Size size, double t) {
    // Di latar terang salju putih tak terlihat — pakai biru-abu
    // lembut; di gelap putih seperti biasa.
    final base = dark ? Colors.white : const Color(0xFF9DB8D9);
    final paint = Paint();
    for (final p in particles) {
      final yFrac = ((p.y + t * p.speed) % 1.08) - 0.04;
      final x =
          p.x * size.width + math.sin(t * p.swayFreq + p.phase) * p.swayAmp;
      paint.color = base.withValues(alpha: p.alpha);
      canvas.drawCircle(Offset(x, yFrac * size.height), p.size, paint);
    }
  }

  // ---------- Tahun Baru: petasan ----------
  void _paintFireworks(Canvas canvas, Size size, double t) {
    // Emas / ungu muda / merah muda — selaras palet Tahun Baru dan
    // cukup jenuh untuk terlihat di latar terang maupun gelap.
    const palette = [Color(0xFFF59E0B), Color(0xFF8B5CF6), Color(0xFFEC4899)];
    final paint = Paint();
    for (var slot = 0; slot < particles.length; slot++) {
      final p = particles[slot];
      final cycleTime = (t + p.phase) % p.speed;
      final cycle = ((t + p.phase) / p.speed).floor();
      // Ledakan hidup di 55% pertama siklus, sisanya jeda.
      final progress = cycleTime / (p.speed * 0.55);
      if (progress >= 1) continue;
      // Pusat ledakan deterministik per slot + siklus.
      final rng = math.Random(0xF17E + slot * 131 + cycle * 17);
      final center = Offset(
        (0.10 + rng.nextDouble() * 0.80) * size.width,
        (0.08 + rng.nextDouble() * 0.48) * size.height,
      );
      final color = palette[(p.variant + cycle) % palette.length];
      final eased = 1 - math.pow(1 - progress, 3).toDouble();
      final fade = (1 - progress) * (progress < 0.08 ? progress / 0.08 : 1);
      const sparks = 26;
      for (var i = 0; i < sparks; i++) {
        final angle = (i / sparks) * math.pi * 2 + slot;
        // Variasi jarak per titik, deterministik dari indeksnya.
        final spread = 0.72 + 0.28 * ((i * 37 + slot * 11) % 10) / 9;
        final dist = eased * p.size * spread;
        final pos = Offset(
          center.dx + math.cos(angle) * dist,
          center.dy +
              math.sin(angle) * dist +
              progress * progress * 34, // gravitasi halus
        );
        paint.color = color.withValues(alpha: 0.85 * fade);
        canvas.drawCircle(pos, 2.4 - 1.1 * progress, paint);
      }
      // Kilau pusat di awal ledakan.
      if (progress < 0.25) {
        paint.color = color.withValues(alpha: 0.35 * (1 - progress / 0.25));
        canvas.drawCircle(center, 10 + 26 * progress, paint);
      }
    }
  }

  // ---------- Imlek: lampion ----------
  void _paintLanterns(Canvas canvas, Size size, double t) {
    for (final p in particles) {
      final yFrac = 1.06 - ((p.y + t * p.speed) % 1.16);
      final cx =
          p.x * size.width + math.sin(t * p.swayFreq + p.phase) * p.swayAmp;
      final cy = yFrac * size.height;
      final w = p.size; // setengah lebar
      final h = p.size * 1.18; // setengah tinggi badan
      final body = p.variant == 0
          ? const Color(0xFFD7263D)
          : const Color(0xFFF97316);
      // Cahaya lembut di belakang lampion.
      canvas.drawCircle(
        Offset(cx, cy),
        w * 1.9,
        Paint()
          ..color = const Color(0xFFF59E0B).withValues(alpha: 0.10 * p.alpha),
      );
      // Badan oval.
      final rect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: w * 2,
        height: h * 2,
      );
      canvas.drawOval(rect, Paint()..color = body.withValues(alpha: p.alpha));
      // Rusuk vertikal lampion.
      final rib = Paint()
        ..color = const Color(0xFF7A0C0C).withValues(alpha: 0.35 * p.alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      for (final f in const [-0.55, 0.0, 0.55]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: w * 2 * (1 - f.abs() * 0.72),
            height: h * 2,
          ),
          rib,
        );
      }
      // Tutup atas-bawah emas + tali dan rumbai di bawah.
      final cap = Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: p.alpha);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, cy - h - 1.5),
          width: w * 0.72,
          height: 3.4,
        ),
        cap,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, cy + h + 1.5),
          width: w * 0.72,
          height: 3.4,
        ),
        cap,
      );
      final stringPaint = Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.8 * p.alpha)
        ..strokeWidth = 1.2;
      canvas.drawLine(
        Offset(cx, cy - h - 3),
        Offset(cx, cy - h - 11),
        stringPaint,
      );
      canvas.drawLine(
        Offset(cx, cy + h + 3),
        Offset(cx, cy + h + 13),
        stringPaint,
      );
      canvas.drawCircle(Offset(cx, cy + h + 15), 2.2, cap);
    }
  }

  // ---------- Idul Fitri: bintang berkelip + ketupat ----------
  void _paintEid(Canvas canvas, Size size, double t) {
    const gold = Color(0xFFF59E0B);
    for (final p in particles) {
      if (p.variant == 0) {
        final twinkle = 0.30 + 0.70 * math.sin(t * p.swayFreq + p.phase).abs();
        final center = Offset(p.x * size.width, p.y * size.height);
        final paint = Paint()
          ..color = gold.withValues(alpha: p.alpha * twinkle);
        // Kerlip empat mata: belah ketupat tipis vertikal+horizontal.
        final s = p.size * (0.75 + 0.45 * twinkle);
        final path = Path()
          ..moveTo(center.dx, center.dy - s)
          ..quadraticBezierTo(center.dx, center.dy, center.dx + s, center.dy)
          ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + s)
          ..quadraticBezierTo(center.dx, center.dy, center.dx - s, center.dy)
          ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - s)
          ..close();
        canvas.drawPath(path, paint);
      } else {
        // Ketupat melayang sangat halus (naik amat lambat + bob).
        final yFrac = 1.04 - ((p.y + t * p.speed) % 1.12);
        final cx =
            p.x * size.width + math.sin(t * p.swayFreq + p.phase) * p.swayAmp;
        final cy = yFrac * size.height;
        final angle = math.sin(t * p.spin + p.phase) * 0.35;
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(angle);
        final s = p.size;
        final diamond = Path()
          ..moveTo(0, -s)
          ..lineTo(s * 0.78, 0)
          ..lineTo(0, s)
          ..lineTo(-s * 0.78, 0)
          ..close();
        canvas.drawPath(
          diamond,
          Paint()..color = const Color(0xFF16A34A).withValues(alpha: p.alpha),
        );
        // Garis anyaman sederhana: belah ketupat dalam + silang.
        final weave = Paint()
          ..color = const Color(0xFF064E3B).withValues(alpha: 0.55 * p.alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1;
        final inner = Path()
          ..moveTo(0, -s * 0.55)
          ..lineTo(s * 0.43, 0)
          ..lineTo(0, s * 0.55)
          ..lineTo(-s * 0.43, 0)
          ..close();
        canvas.drawPath(inner, weave);
        canvas.drawLine(Offset(0, -s), Offset(0, s), weave);
        canvas.drawLine(Offset(-s * 0.78, 0), Offset(s * 0.78, 0), weave);
        canvas.restore();
      }
    }
  }

  // ---------- Kemerdekaan: konfeti merah-putih ----------
  void _paintConfetti(Canvas canvas, Size size, double t) {
    // Putih murni tak terlihat di latar terang — di terang dipakai
    // mawar sangat muda, di gelap putih.
    final white = dark ? Colors.white : const Color(0xFFFDA4AF);
    for (final p in particles) {
      final yFrac = ((p.y + t * p.speed) % 1.08) - 0.04;
      final cx =
          p.x * size.width + math.sin(t * p.swayFreq + p.phase) * p.swayAmp;
      final cy = yFrac * size.height;
      final angle = p.phase + t * p.spin;
      // Kepak: lebar tampak menyempit mengikuti cos putaran.
      final flip = math.cos(angle * 1.7).abs().clamp(0.18, 1.0);
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(angle);
      canvas.scale(flip, 1);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: p.size * 2,
          height: p.size * 1.25,
        ),
        Paint()
          ..color = (p.variant == 0 ? const Color(0xFFE62E2E) : white)
              .withValues(alpha: p.alpha),
      );
      canvas.restore();
    }
  }
}
