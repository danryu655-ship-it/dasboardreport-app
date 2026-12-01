import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fase tombol animasi cairan — cerminan Reel "Download and Invoice
/// animation" (InfiWeb Craft, 9 detik, loop):
/// idle -> running -> done.
///
/// - idle: pill lebar penuh dengan label + ikon.
/// - running: pill menyusut jadi lingkaran (350ms, ease-in-out), cairan
///   naik dari bawah dengan permukaan bergelombang mengikuti [progress]
///   NYATA dari parent (0..1) — bukan timer palsu — plus tetes kecil
///   (amber) di puncak gelombang.
/// - done: saat progress mencapai 1, centang muncul (scale-in) di dalam
///   lingkaran, ditahan sebentar, lalu lingkaran mengembang lagi jadi pill
///   dengan [doneLabel] (Export -> "Buka File", Import -> "Lihat Data").
///
/// Latar dan UI lain diam; hanya tombol yang bergerak, seperti di video.
enum LiquidPhase { idle, running, done }

class LiquidMorphButton extends StatefulWidget {
  /// Label saat idle, mis. "Ekspor Data" / "Impor 12 Baris".
  final String label;

  /// Label setelah selesai, mis. "Buka File" / "Lihat Data".
  final String doneLabel;

  /// Ikon di samping label saat idle (mis. panah unduh).
  final IconData icon;

  /// Warna aksen: teal untuk Export, lime untuk Import.
  final Color accent;

  /// Warna tetes di puncak gelombang (amber, seperti di video).
  final Color dropletColor;

  final LiquidPhase phase;

  /// Progres NYATA 0..1 dari parent (per baris yang diproses).
  /// Widget ini TIDAK PERNAH menebak progres sendiri.
  final double progress;

  /// Dipanggil saat tombol ditekan dalam fase idle.
  final VoidCallback? onPressed;

  /// Dipanggil saat tombol (fase done) ditekan, mis. buka/share file
  /// hasil export, atau kembali ke dashboard setelah import.
  final VoidCallback? onDonePressed;

  const LiquidMorphButton({
    super.key,
    required this.label,
    required this.doneLabel,
    required this.icon,
    required this.accent,
    this.dropletColor = const Color(0xFFFBBF24),
    required this.phase,
    this.progress = 0,
    this.onPressed,
    this.onDonePressed,
  });

  @override
  State<LiquidMorphButton> createState() => _LiquidMorphButtonState();
}

class _LiquidMorphButtonState extends State<LiquidMorphButton>
    with SingleTickerProviderStateMixin {
  /// Ombak bergerak terus selama fase running (controller repeat).
  late final AnimationController _waveController;

  /// Saat fase baru masuk done, lingkaran + centang ditahan sebentar
  /// (~650ms) sebelum mengembang lagi jadi pill.
  bool _checkHold = false;
  Timer? _holdTimer;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void didUpdateWidget(LiquidMorphButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.phase == LiquidPhase.done &&
        oldWidget.phase != LiquidPhase.done) {
      _holdTimer?.cancel();
      _checkHold = true;
      _holdTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) setState(() => _checkHold = false);
      });
    }
    if (widget.phase != LiquidPhase.done) {
      _holdTimer?.cancel();
      if (_checkHold) _checkHold = false;
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCircle =
        widget.phase == LiquidPhase.running ||
        (widget.phase == LiquidPhase.done && _checkHold);
    final progress = widget.progress.clamp(0.0, 1.0);
    // Centang: hitam di aksen terang (lime), putih di aksen gelap (teal).
    final checkColor = widget.accent.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;
    final onAccent = widget.accent.computeLuminance() > 0.5
        ? const Color(0xFF1A2E05)
        : Colors.white;

    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        const circleSize = 64.0;
        return Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
            width: isCircle ? circleSize : fullWidth,
            height: 56,
            decoration: BoxDecoration(
              color: isCircle
                  ? const Color(0xFF1C1C1E)
                  : widget.accent,
              borderRadius: BorderRadius.circular(isCircle ? 32 : 16),
              border: isCircle
                  ? Border.all(color: widget.accent, width: 1.5)
                  : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.phase == LiquidPhase.done
                    ? widget.onDonePressed
                    : widget.phase == LiquidPhase.idle
                        ? widget.onPressed
                        : null,
                borderRadius: BorderRadius.circular(isCircle ? 32 : 16),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Cairan bergelombang — hanya saat lingkaran.
                    if (isCircle)
                      AnimatedBuilder(
                        animation: _waveController,
                        builder: (context, child) {
                          return CustomPaint(
                            size: const Size(circleSize, 56),
                            painter: _WavePainter(
                              progress: progress,
                              wavePhase: _waveController.value,
                              color: widget.accent,
                            ),
                          );
                        },
                      ),
                    // Tetes amber di puncak gelombang.
                    if (widget.phase == LiquidPhase.running &&
                        progress > 0 &&
                        progress < 1)
                      Positioned(
                        top: 56 * (1 - progress) - 5,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: widget.dropletColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: widget.dropletColor.withValues(
                                  alpha: 0.6,
                                ),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ),
                    // Centang scale-in saat progres penuh / fase done.
                    if ((widget.phase == LiquidPhase.running &&
                            progress >= 1) ||
                        (widget.phase == LiquidPhase.done && _checkHold))
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.4, end: 1.0),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        builder: (context, scale, child) {
                          return Transform.scale(
                            scale: scale,
                            child: Icon(
                              Icons.check_rounded,
                              size: 30,
                              color: checkColor,
                            ),
                          );
                        },
                      ),
                    // Label pill — fade out saat menyusut, fade in saat
                    // mengembang lagi (label sudah berganti ke doneLabel).
                    if (!isCircle)
                      AnimatedOpacity(
                        opacity: 1,
                        duration: const Duration(milliseconds: 200),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.phase == LiquidPhase.done)
                              Icon(
                                Icons.check_rounded,
                                size: 20,
                                color: onAccent,
                              )
                            else
                              Icon(
                                widget.icon,
                                size: 20,
                                color: onAccent,
                              ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                widget.phase == LiquidPhase.done
                                    ? widget.doneLabel
                                    : widget.label,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: onAccent,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Permukaan cairan: garis sinus yang bergerak (wavePhase) di ketinggian
/// yang ditentukan progress, lalu diisi ke bawah sampai dasar lingkaran.
class _WavePainter extends CustomPainter {
  final double progress;
  final double wavePhase;
  final Color color;

  _WavePainter({
    required this.progress,
    required this.wavePhase,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final paint = Paint()..color = color;
    final baseY = size.height * (1 - progress);
    final path = Path();
    path.moveTo(0, baseY + _waveY(0, size.width));
    for (var x = 0.0; x <= size.width; x += 2) {
      path.lineTo(x, baseY + _waveY(x, size.width));
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  double _waveY(double x, double width) {
    // Dua sinus bertumpuk: ombak utama + riak kecil, seperti di video.
    final t = (x / width) * math.pi * 2 + wavePhase * math.pi * 2;
    return math.sin(t) * 3.5 + math.sin(t * 2.3 + 1.2) * 1.5;
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress ||
      old.wavePhase != wavePhase ||
      old.color != color;
}
