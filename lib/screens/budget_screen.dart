import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../budget.dart';
import '../format.dart';
import '../monthly_summary.dart' show addMonths, isMonthAfter, monthFullNamesId;
import '../theme.dart';
import '../widgets.dart';
import 'transaction_form_screen.dart' show ThousandsInputFormatter;

/// Warna progress anggaran mengikuti status (2.9.46): aman memakai
/// aksen efektif aplikasi (ikut tema hari raya), waspada oranye,
/// lewat merah, belum diatur abu muted.
Color budgetStatusColor(
  BuildContext context,
  BudgetStatus status,
  Color accent,
) {
  return switch (status) {
    BudgetStatus.safe => accent,
    BudgetStatus.warning => AppColors.orange,
    BudgetStatus.over => AppColors.danger,
    BudgetStatus.none => mutedTextColor(context),
  };
}

/// Progress bar anggaran: terisi sebanding persen terpakai, dijepit
/// 0..100% (lewat anggaran bar penuh berwarna merah).
class BudgetProgressBar extends StatelessWidget {
  final double? percent;
  final Color color;

  const BudgetProgressBar({
    super.key,
    required this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = ((percent ?? 0) / 100).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 10,
        color: softSurface(context),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: fraction,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ),
    );
  }
}

/// Layar Anggaran (2.9.46) — dibuka dari kartu Anggaran Bulanan di
/// tab Laporan.
///
/// - Batas bulanan per kategori pengeluaran, berlaku tetap tiap bulan
///   dan per profil aktif (tersimpan lokal, tidak ikut sinkronisasi).
/// - Pemilih bulan (mundur/maju, tidak bisa melewati bulan berjalan)
///   hanya mengubah bulan terpakai yang ditampilkan; batasnya sama.
/// - Ketuk kategori untuk mengatur/menghapus batasnya.
/// - Nominal mengikuti mode privasi (•••); warna teks sadar mode gelap.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  late int _year;
  late int _month;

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
    final budgets = budgetsForMonth(
      state.transactions,
      state.budgets,
      _year,
      _month,
    );
    final summary = summarizeBudgets(budgets);
    final fullNames = state.lang == 'id' ? monthFullNamesId : _monthFullEn;

    String amount(int value) =>
        state.isPrivacyMode ? '•••' : formatRupiah(value);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          state.t('budget_title'),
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
              // ---------- Pemilih bulan + ringkasan keseluruhan ----------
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: summary.hasBudget
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        state.t('budget_used_of', {
                                          'used': amount(summary.totalSpent),
                                          'limit': amount(summary.totalLimit),
                                        }),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: primaryTextColor(context),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${summary.percent!.toStringAsFixed(0)}%',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: budgetStatusColor(
                                          context,
                                          summary.status,
                                          state.effectiveAccentColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                BudgetProgressBar(
                                  percent: summary.percent,
                                  color: budgetStatusColor(
                                    context,
                                    summary.status,
                                    state.effectiveAccentColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  summary.remaining! >= 0
                                      ? state.t('budget_remaining', {
                                          'amount': amount(summary.remaining!),
                                        })
                                      : state.t('budget_over_by', {
                                          'amount': amount(-summary.remaining!),
                                        }),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: summary.remaining! >= 0
                                        ? mutedTextColor(context)
                                        : AppColors.danger,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              state.t('budget_card_empty'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: mutedTextColor(context),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Daftar kategori ----------
              for (final budget in budgets) ...[
                _categoryCard(context, state, budget, amount),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryCard(
    BuildContext context,
    AppState state,
    CategoryBudget budget,
    String Function(int) amount,
  ) {
    final color = budgetStatusColor(
      context,
      budget.status,
      state.effectiveAccentColor,
    );
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: () => _showBudgetDialog(context, state, budget),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: cardDecorationFor(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: state.effectiveAccentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    categoryIcon(budget.kategori),
                    color: state.effectiveAccentColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.kategori,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: primaryTextColor(context),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        budget.hasLimit
                            ? state.t('budget_used_of', {
                                'used': amount(budget.spent),
                                'limit': amount(budget.limit!),
                              })
                            : '${state.t('budget_spent', {'amount': amount(budget.spent)})} · ${state.t('budget_not_set')}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: mutedTextColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                if (budget.hasLimit)
                  Text(
                    '${budget.percent!.toStringAsFixed(0)}%',
                    style: TextStyle(fontWeight: FontWeight.w800, color: color),
                  )
                else
                  Icon(Icons.chevron_right, color: mutedTextColor(context)),
              ],
            ),
            if (budget.hasLimit) ...[
              const SizedBox(height: 10),
              BudgetProgressBar(percent: budget.percent, color: color),
              const SizedBox(height: 6),
              Text(
                budget.remaining! >= 0
                    ? state.t('budget_remaining', {
                        'amount': amount(budget.remaining!),
                      })
                    : state.t('budget_over_by', {
                        'amount': amount(-budget.remaining!),
                      }),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: budget.remaining! >= 0
                      ? mutedTextColor(context)
                      : AppColors.danger,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showBudgetDialog(
    BuildContext context,
    AppState state,
    CategoryBudget budget,
  ) async {
    final controller = TextEditingController(
      text: budget.hasLimit ? formatThousands(budget.limit!) : '',
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          state.t('budget_set_title', {'category': budget.kategori}),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: primaryTextColor(ctx),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsInputFormatter(),
              ],
              autofocus: true,
              style: TextStyle(color: primaryTextColor(ctx)),
              decoration: InputDecoration(
                labelText: state.t('budget_limit_label'),
                hintText: state.t('budget_limit_hint'),
                prefixText: 'Rp ',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              state.t('budget_note'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: mutedTextColor(ctx),
              ),
            ),
          ],
        ),
        actions: [
          if (budget.hasLimit)
            TextButton(
              onPressed: () async {
                await state.setBudget(budget.kategori, 0);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(
                state.t('budget_delete'),
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(state.t('cancel')),
          ),
          TextButton(
            onPressed: () async {
              // Nominal 0/kosong = tidak ada anggaran.
              await state.setBudget(
                budget.kategori,
                parseNominal(controller.text),
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(state.t('save')),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}
