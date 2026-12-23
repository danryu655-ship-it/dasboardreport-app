import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../category_style.dart';
import '../format.dart';
import '../monthly_summary.dart';
import '../theme.dart';
import '../widgets.dart';

/// Layar Ringkasan Bulanan (2.9.40) — dibuka dari kartu di layar Laporan.
///
/// Isi:
/// - Grafik batang pemasukan vs pengeluaran 6 bulan terakhir (termasuk
///   bulan berjalan), digambar CustomPainter (tanpa package chart).
///   Ketuk satu kelompok batang untuk memilih bulan itu.
/// - Pemilih bulan (mundur/maju, tidak bisa melewati bulan berjalan)
///   dengan detail total pemasukan, pengeluaran, dan selisih.
/// - Rincian pengeluaran per kategori bulan terpilih (batang horizontal
///   + nominal + persentase, terbesar ke terkecil).
///
/// Data dari AppState.transactions = transaksi profil aktif saja.
/// Warna: pemasukan mengikuti warna aksen pilihan user, pengeluaran
/// merah (AppColors.danger) — jelas beda di mode terang/gelap dan
/// legenda selalu tampil. Nominal mengikuti mode privasi (•••) sama
/// seperti donut di layar Laporan.
class MonthlySummaryScreen extends StatefulWidget {
  const MonthlySummaryScreen({super.key});

  @override
  State<MonthlySummaryScreen> createState() => _MonthlySummaryScreenState();
}

class _MonthlySummaryScreenState extends State<MonthlySummaryScreen> {
  late int _year;
  late int _month;

  // Palet kategori — sama dengan donut di report_screen.dart.
  static const _palette = [
    Color(0xFF9B65F7),
    Color(0xFF2A94F6),
    Color(0xFF0DB35C),
    Color(0xFFF2780C),
    Color(0xFFFF3B30),
    Color(0xFF00B8A9),
    Color(0xFFEC4899),
    Color(0xFF8D6E63),
    Color(0xFF6366F1),
    Color(0xFFF59E0B),
  ];

  static const _monthShortEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _monthFullEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
  }

  void _shiftMonth(int delta) {
    final now = DateTime.now();
    final (y, m) = addMonths(_year, _month, delta);
    if (isMonthAfter(y, m, now.year, now.month)) return;
    setState(() {
      _year = y;
      _month = m;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watchAppState();
    final now = DateTime.now();
    final isCurrentMonth = _year == now.year && _month == now.month;
    final months = lastMonthsSummary(state.transactions, now: now);
    final selectedIndex = months.indexWhere(
      (s) => s.year == _year && s.month == _month,
    );
    final detail = summaryForMonth(state.transactions, _year, _month);
    final categories = categoryExpensesForMonth(
      state.transactions,
      _year,
      _month,
    );
    final hasChartData = months.any(
      (s) => s.pemasukan > 0 || s.pengeluaran > 0,
    );
    final fullNames = state.lang == 'id' ? monthFullNamesId : _monthFullEn;
    final shortNames = state.lang == 'id' ? monthShortNamesId : _monthShortEn;

    String amount(int value) =>
        state.isPrivacyMode ? '•••' : formatRupiah(value);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          state.t('monthly_summary_title'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------- Grafik 6 bulan terakhir ----------
              Container(
                padding: const EdgeInsets.all(16),
                decoration: cardDecorationFor(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            state.t('monthly_summary_chart'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          state.t('monthly_summary_last6'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Legenda.
                    Row(
                      children: [
                        _legendDot(state.effectiveAccentColor),
                        const SizedBox(width: 6),
                        Text(
                          state.t('income'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(width: 16),
                        _legendDot(AppColors.danger),
                        const SizedBox(width: 6),
                        Text(
                          state.t('expense'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Stack(
                      children: [
                        SizedBox(
                          height: 180,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _GroupedBarPainter(
                              months: months,
                              incomeColor: state.effectiveAccentColor,
                              expenseColor: AppColors.danger,
                              baselineColor: borderColorOf(context),
                              selectedBg: softSurface(context),
                              selectedIndex: selectedIndex,
                            ),
                          ),
                        ),
                        // Area ketuk per bulan (selaras kolom grafik).
                        Row(
                          children: [
                            for (final s in months)
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => setState(() {
                                    _year = s.year;
                                    _month = s.month;
                                  }),
                                  child: const SizedBox(height: 180),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Label bulan (kolom sama lebar dengan grafik).
                    Row(
                      children: [
                        for (var i = 0; i < months.length; i++)
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  shortNames[months[i].month - 1],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: i == selectedIndex
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: i == selectedIndex
                                        ? Theme.of(
                                            context,
                                          ).colorScheme.onSurface
                                        : Theme.of(
                                            context,
                                          ).textTheme.bodySmall?.color,
                                  ),
                                ),
                                Text(
                                  // Tahun hanya di kolom pertama dan
                                  // setiap Januari (lintas tahun).
                                  (i == 0 || months[i].month == 1)
                                      ? '${months[i].year}'
                                      : '',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Theme.of(
                                      context,
                                    ).textTheme.bodySmall?.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (!hasChartData) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          state.t('monthly_summary_no_data'),
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Pemilih bulan + detail ----------
              Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                decoration: cardDecorationFor(context),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => _shiftMonth(-1),
                        ),
                        Expanded(
                          child: Text(
                            '${fullNames[_month - 1]} $_year',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          // Tidak bisa melewati bulan berjalan.
                          onPressed: isCurrentMonth
                              ? null
                              : () => _shiftMonth(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        children: [
                          _detailRow(
                            context,
                            dotColor: state.effectiveAccentColor,
                            label: state.t('income'),
                            value: amount(detail.pemasukan),
                          ),
                          const SizedBox(height: 10),
                          _detailRow(
                            context,
                            dotColor: AppColors.danger,
                            label: state.t('expense'),
                            value: amount(detail.pengeluaran),
                          ),
                          const SizedBox(height: 12),
                          Divider(height: 1, color: borderColorOf(context)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  state.t('monthly_summary_balance'),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              Text(
                                amount(detail.selisih),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: detail.selisih > 0
                                      ? AppColors.green
                                      : detail.selisih < 0
                                      ? AppColors.danger
                                      : Theme.of(
                                          context,
                                        ).textTheme.bodySmall?.color,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Pengeluaran per kategori ----------
              Container(
                padding: const EdgeInsets.all(16),
                decoration: cardDecorationFor(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.t('monthly_summary_by_category'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 14),
                    if (categories.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 36,
                                color: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.color,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                state.t('monthly_summary_empty'),
                                style: Theme.of(context).textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...categories.asMap().entries.map((e) {
                        final i = e.key;
                        final c = e.value;
                        final fraction = categories.first.total == 0
                            ? 0.0
                            : c.total / categories.first.total;
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: i == categories.length - 1 ? 0 : 14,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  // Ikon per kategori (2.9.47); warna
                                  // mengikuti palet batang/donut layar
                                  // ini supaya chip dan batang sewarna.
                                  CategoryIconChip(
                                    kategori: c.kategori,
                                    size: 36,
                                    colorOverride:
                                        _palette[i % _palette.length],
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      c.kategori,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '${c.persen.toStringAsFixed(1)}%',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    amount(c.total),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  height: 10,
                                  color: softSurface(context),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: fraction.clamp(0.0, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: _palette[i % _palette.length],
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legendDot(Color color) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  Widget _detailRow(
    BuildContext context, {
    required Color dotColor,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        _legendDot(dotColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

/// Grafik batang berkelompok: dua batang per bulan (pemasukan di kiri,
/// pengeluaran di kanan), skala dari nilai terbesar di 6 bulan.
/// Bulan terpilih diberi latar lembut + batang penuh; bulan lain
/// sedikit diredupkan supaya fokus jelas. Nilai nol = tidak ada batang
/// (garis dasar tetap tampil, tidak ada NaN).
class _GroupedBarPainter extends CustomPainter {
  final List<MonthSummary> months;
  final Color incomeColor;
  final Color expenseColor;
  final Color baselineColor;
  final Color selectedBg;
  final int selectedIndex; // -1 bila bulan terpilih di luar jendela

  const _GroupedBarPainter({
    required this.months,
    required this.incomeColor,
    required this.expenseColor,
    required this.baselineColor,
    required this.selectedBg,
    required this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (months.isEmpty) return;
    final slotW = size.width / months.length;
    final chartH = size.height - 2; // ruang garis dasar
    var maxVal = 0;
    for (final s in months) {
      maxVal = math.max(maxVal, math.max(s.pemasukan, s.pengeluaran));
    }

    // Latar bulan terpilih.
    if (selectedIndex >= 0 && selectedIndex < months.length) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(slotW * selectedIndex + 2, 0, slotW - 4, size.height),
        const Radius.circular(12),
      );
      canvas.drawRRect(rect, Paint()..color = selectedBg);
    }

    final barW = math.min(14.0, slotW * 0.28);
    const gap = 4.0;
    for (var i = 0; i < months.length; i++) {
      final cx = slotW * i + slotW / 2;
      final alpha = (selectedIndex == -1 || i == selectedIndex) ? 1.0 : 0.45;
      _bar(
        canvas,
        x: cx - gap / 2 - barW,
        width: barW,
        value: months[i].pemasukan,
        maxVal: maxVal,
        chartH: chartH,
        color: incomeColor.withValues(alpha: alpha),
      );
      _bar(
        canvas,
        x: cx + gap / 2,
        width: barW,
        value: months[i].pengeluaran,
        maxVal: maxVal,
        chartH: chartH,
        color: expenseColor.withValues(alpha: alpha),
      );
    }

    // Garis dasar.
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      Paint()
        ..color = baselineColor
        ..strokeWidth = 1,
    );
  }

  void _bar(
    Canvas canvas, {
    required double x,
    required double width,
    required int value,
    required int maxVal,
    required double chartH,
    required Color color,
  }) {
    if (value <= 0 || maxVal <= 0) return;
    // Batang kecil tetap terlihat (min 3px) walau nilainya jauh lebih
    // kecil dari nilai terbesar.
    final h = math.max(3.0, value / maxVal * (chartH - 8));
    final rect = RRect.fromRectAndCorners(
      Rect.fromLTWH(x, chartH - h, width, h),
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
    );
    canvas.drawRRect(rect, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _GroupedBarPainter oldDelegate) {
    return !listEquals(oldDelegate.months, months) ||
        oldDelegate.incomeColor != incomeColor ||
        oldDelegate.expenseColor != expenseColor ||
        oldDelegate.baselineColor != baselineColor ||
        oldDelegate.selectedBg != selectedBg ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
