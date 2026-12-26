import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../db.dart';
import '../format.dart';
import '../prefs.dart';
import '../services/export_service.dart';
import '../sync/sheets_backup.dart';
import '../theme.dart';
import '../widgets.dart';
import '../widgets/liquid_morph_button.dart';

/// Layar Ekspor — cerminan `exportPDF()` / `exportExcel()` di web:
/// filter jenis laporan (semua/pemasukan/pengeluaran/utang) + rentang tanggal.
/// PDF format neraca, Excel = CSV. Ditambah tombol Backup ke Google Sheets
/// (manual, hanya bila URL Web App sudah dikonfigurasi via --dart-define).
///
/// Tombol ekspor memakai [LiquidMorphButton] (teal) ala Reel "Download and
/// Invoice animation": pill menyusut jadi lingkaran, cairan naik mengikuti
/// progres NYATA penyiapan file, centang, lalu pill mengembang lagi dengan
/// label "Buka File" — ketuk untuk membuka/share file hasil ekspor.
/// Export TIDAK PERNAH menghapus data: ini operasi baca saja.
///
/// Perbaikan rentang (laporan user 2026-12-01, screenshot Ekspor Dokumen):
/// "Dari" tidak lagi selalu tanggal 1 bulan berjalan. Kalau ada data
/// (transaksi/tagihan/utang), "Dari" diset ke tanggal paling awal dari data
/// itu, jadi data lama tidak lagi "hilang" dari hasil ekspor karena
/// rentangnya sempit. Di bawah tanggal ditampilkan jumlah data dalam
/// rentang, supaya pengguna langsung tahu ada berapa yang akan diekspor.
class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  String _jenis = 'semua';
  late DateTime _from;
  late DateTime _to;
  bool _busy = false;
  final TextEditingController _backupKeyController = TextEditingController();
  bool _backupKeyLoaded = false;
  bool _dialogShown = false;

  // --- Animasi ekspor (LiquidMorphButton, teal) ---
  LiquidPhase _phase = LiquidPhase.idle;
  double _progress = 0;
  File? _exportedFile;
  bool _isPdf = false;
  String? _downloadPath;

  bool _rangeInit = false;

  @override
  void dispose() {
    _backupKeyController.dispose();
    super.dispose();
  }

  /// Dialog progres modal — sekarang HANYA untuk Backup ke Google Sheets.
  /// Ekspor memakai LiquidMorphButton di tempat tombol, bukan dialog.
  void _showProgress(String message) {
    if (_dialogShown) return;
    _dialogShown = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }

  void _hideProgress() {
    if (!_dialogShown) return;
    _dialogShown = false;
    if (mounted) Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  void initState() {
    super.initState();
    PrefsHelper.getSheetsBackupKey().then((key) {
      if (!mounted || _backupKeyLoaded) return;
      _backupKeyLoaded = true;
      _backupKeyController.text = key;
    });
    final now = DateTime.now();
    _from = DateTime(now.year, now.month, 1);
    _to = now;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rangeInit) return;
    _rangeInit = true;
    // "Dari" = tanggal paling awal dari semua data yang ada (fallback:
    // tanggal 1 bulan berjalan bila belum ada data sama sekali).
    final state = context.read<AppState>();
    final earliest = _earliestDate(state);
    if (earliest != null && earliest.isBefore(_from)) {
      _from = earliest;
    }
  }

  /// Tanggal paling awal di antara transaksi, tagihan, dan utang/piutang.
  DateTime? _earliestDate(AppState state) {
    DateTime? earliest;
    void consider(String iso) {
      final d = parseIsoDate(iso);
      if (earliest == null || d.isBefore(earliest!)) earliest = d;
    }

    for (final t in state.transactions) {
      consider(t.tanggal);
    }
    for (final b in state.bills) {
      consider(b.tanggal);
    }
    for (final d in state.debts) {
      consider(d.tanggal);
    }
    return earliest;
  }

  /// (jumlah baris, total nominal) dalam rentang untuk jenis saat ini.
  (int, int) _rangeSummary(AppState state) {
    if (_jenis == 'utang') {
      final list = state.debts.where((d) {
        final day = parseIsoDate(d.tanggal);
        return !day.isBefore(_from) && !day.isAfter(_to);
      }).toList();
      return (
        list.length,
        list.fold<int>(0, (s, d) => s + d.nominal),
      );
    }
    final list = state.transactions.where((t) {
      final day = parseIsoDate(t.tanggal);
      return (_jenis == 'semua' || t.jenis == _jenis) &&
          !day.isBefore(_from) &&
          !day.isAfter(_to);
    }).toList();
    return (
      list.length,
      list.fold<int>(0, (s, t) => s + t.nominal),
    );
  }

  Future<void> _pickDate(BuildContext context, bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _from = picked;
        } else {
          _to = picked;
        }
        _resetExportButton();
      });
    }
  }

  /// File hasil ekspor lama tidak berlaku lagi bila filter berubah.
  void _resetExportButton() {
    _phase = LiquidPhase.idle;
    _progress = 0;
    _exportedFile = null;
    _downloadPath = null;
  }

  bool _hasDataFor(AppState state) {
    if (_jenis == 'utang') {
      return state.debts.any((d) {
        final day = parseIsoDate(d.tanggal);
        return !day.isBefore(_from) && !day.isAfter(_to);
      });
    }
    return state.transactions.any((t) {
      final day = parseIsoDate(t.tanggal);
      return (_jenis == 'semua' || t.jenis == _jenis) &&
          !day.isBefore(_from) &&
          !day.isAfter(_to);
    });
  }

  /// Dialog "tidak ada data" — sengaja dialog, bukan snackbar: sebelumnya
  /// ekspor yang tidak ada datanya hanya menampilkan snackbar singkat
  /// sehingga terasa "diam" (laporan user 2026-11-07). Dialog menyebut
  /// periode yang dicek supaya pengguna tahu harus mengubah apa.
  Future<void> _showNoDataDialog(AppState state) async {
    final fromStr = DateFormat('d MMM yyyy', 'id_ID').format(_from);
    final toStr = DateFormat('d MMM yyyy', 'id_ID').format(_to);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(state.t('export_no_data_title')),
        content: Text(
          state.t('export_no_data', {'from': fromStr, 'to': toStr}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(state.t('ok')),
          ),
        ],
      ),
    );
  }

  /// SATU tombol ekspor: pengguna memilih format (PDF / Excel) di dialog,
  /// lalu [_export] menjalankan format yang dipilih dengan animasi cairan.
  Future<void> _pickFormatAndExport(AppState state) async {
    if (_phase == LiquidPhase.running || _busy) return;
    final choice = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(state.t('export_choose_format')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded),
              title: Text(state.t('export_title_pdf')),
              subtitle: Text(state.t('export_format_pdf_hint')),
              onTap: () => Navigator.of(ctx).pop(true),
            ),
            ListTile(
              leading: const Icon(Icons.table_chart_rounded),
              title: Text(state.t('export_title_excel')),
              subtitle: Text(state.t('export_format_excel_hint')),
              onTap: () => Navigator.of(ctx).pop(false),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    await _export(state, choice);
  }

  Future<void> _export(AppState state, bool isPdf) async {
    if (_phase == LiquidPhase.running) return;
    if (!_hasDataFor(state)) {
      await _showNoDataDialog(state);
      return;
    }
    setState(() {
      _phase = LiquidPhase.running;
      _progress = 0;
      _isPdf = isPdf;
      _exportedFile = null;
    });
    try {
      final file = isPdf
          ? await ExportService.exportPdf(
              profile: state.activeProfile ?? '',
              jenis: _jenis,
              from: _from,
              to: _to,
              transactions: state.transactions,
              debts: state.debts,
              onProgress: (p) {
                if (mounted) setState(() => _progress = p);
              },
            )
          : await ExportService.exportCsv(
              profile: state.activeProfile ?? '',
              jenis: _jenis,
              from: _from,
              to: _to,
              transactions: state.transactions,
              debts: state.debts,
              onProgress: (p) {
                if (mounted) setState(() => _progress = p);
              },
            );
      if (!mounted) return;
      // Download langsung: salin juga ke folder Download HP supaya file
      // kelihatan di Files walau lembar berbagi ditutup (laporan user
      // 1 Des 2026: tidak ada download langsung). Gagal menyalin tidak
      // menggagalkan ekspor — share sheet tetap bisa dipakai.
      final downloadPath = await ExportService.copyToDownloads(file);
      if (!mounted) return;
      setState(() {
        _exportedFile = file;
        _downloadPath = downloadPath;
        _progress = 1;
        // Centang tampil di lingkaran, lalu widget mengembang jadi pill
        // "Buka File" dengan sendirinya.
        _phase = LiquidPhase.done;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = LiquidPhase.idle;
        _progress = 0;
        _exportedFile = null;
        _downloadPath = null;
      });
      showAppSnack(context, 'Gagal mengekspor: $e', isError: true);
    }
  }

  /// Ketuk tombol fase done ("Buka File"): buka/share file hasil ekspor,
  /// lalu tombol kembali idle supaya bisa ekspor lagi. File juga sudah
  /// disalin ke Download (lihat [_downloadPath]) jadi tetap bisa dibuka
  /// dari Files walau share sheet ditutup.
  Future<void> _openExportedFile(AppState state) async {
    final file = _exportedFile;
    if (file == null) return;
    final saved = _downloadPath;
    await Share.shareXFiles([
      XFile(file.path),
    ], subject: state.t(_isPdf ? 'export_title_pdf' : 'export_title_excel'));
    if (!mounted) return;
    showAppSnack(
      context,
      saved != null
          ? 'File tersimpan di Download: ${saved.split('/').last}'
          : state.t(_isPdf ? 'export_pdf_ok' : 'export_excel_ok', {
              'type': _jenis,
            }),
    );
    setState(() => _resetExportButton());
  }

  Future<void> _backupSheets(AppState state) async {
    if (_busy) return;
    setState(() => _busy = true);
    _showProgress(state.t('sheets_backup_preparing'));
    try {
      // Payload WAJIB memuat SEMUA baris yang masih ada di SEMUA profil
      // (2.9.35): Apps Script menghapus baris yang kuncinya tidak ada di
      // payload. Mengirim hanya data profil aktif (state.transactions dkk.)
      // akan menghapus data profil lain dari Sheet.
      final db = DatabaseHelper.instance;
      final allTrx = await db.getAllTransactions();
      final allBills = await db.getAllBills();
      final allDebts = await db.getAllDebts();
      final allLogs = await db.getAllLogs();
      final payload = SheetsBackup.buildPayload(
        kunci: _backupKeyController.text,
        profile: state.activeProfile ?? '',
        profiles: state.profiles,
        transactions: allTrx.map((t) => t.toMap()).toList(),
        bills: allBills.map((b) => b.toMap()).toList(),
        debts: allDebts.map((d) => d.toMap()).toList(),
        logs: allLogs
            .map(
              (l) => {
                'id': l.id,
                'profile': l.profile,
                'waktu': l.waktu,
                'deskripsi': l.deskripsi,
              },
            )
            .toList(),
      );
      final result = await SheetsBackup.backup(payload);
      _hideProgress();
      if (!mounted) return;
      if (result.ok) {
        showAppSnack(context, state.t('sheets_backup_ok'));
      } else if (result.isNotConfigured) {
        showAppSnack(
          context,
          state.t('sheets_backup_not_configured'),
          isError: true,
        );
      } else {
        showAppSnack(
          context,
          state.t('sheets_backup_failed', {'reason': result.message}),
          isError: true,
        );
      }
    } finally {
      // Idempotent: menutup dialog bila masih terbuka (mis. backup throw).
      _hideProgress();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watchAppState();
    final (rangeCount, rangeTotal) = _rangeSummary(state);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          state.t('export_title'),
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                state.t('export_type'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: mutedTextColor(context),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: borderColorOf(context)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _jenis,
                    isExpanded: true,
                    items:
                        [
                              ('semua', state.t('all_label')),
                              ('pemasukan', state.t('income')),
                              ('pengeluaran', state.t('expense')),
                              ('utang', state.t('debt_label')),
                            ]
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.$1,
                                child: Text(e.$2),
                              ),
                            )
                            .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _jenis = v;
                        _resetExportButton();
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _dateField(
                      context,
                      state.t('export_from'),
                      _from,
                      () => _pickDate(context, true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _dateField(
                      context,
                      state.t('export_to'),
                      _to,
                      () => _pickDate(context, false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Jumlah data dalam rentang — supaya ekspor yang "tidak
              // terjadi apa-apa" langsung terlihat penyebabnya sebelum
              // tombol ditekan (laporan user 2026-12-01).
              Text(
                rangeCount > 0
                    ? _jenis == 'utang'
                        ? '$rangeCount utang/piutang ditemukan • ${formatRupiah(rangeTotal)}'
                        : '$rangeCount transaksi ditemukan • ${formatRupiah(rangeTotal)}'
                    : 'Tidak ada data di rentang ini — coba lebarkan tanggal.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: rangeCount > 0
                      ? AppColors.green
                      : AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              // Tombol ekspor animasi cairan (teal) — ganti AppButton +
              // dialog CircularProgressIndicator yang lama.
              LiquidMorphButton(
                label: state.t('export_data'),
                doneLabel: 'Buka File',
                icon: Icons.download_rounded,
                accent: const Color(0xFF14B8A6),
                phase: _phase,
                progress: _progress,
                onPressed: _busy ? null : () => _pickFormatAndExport(state),
                onDonePressed: () => _openExportedFile(state),
              ),
              if (_phase == LiquidPhase.running)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Menyiapkan file… ${(_progress * 100).round()}%',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (_phase == LiquidPhase.done && _downloadPath != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Tersimpan di Download: ${_downloadPath!.split('/').last}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                state.t('sheets_backup'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                state.t('sheets_backup_hint'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _backupKeyController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: state.t('sheets_backup_key'),
                  helperText: state.t('sheets_backup_key_hint'),
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.key_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onChanged: (v) => PrefsHelper.setSheetsBackupKey(v),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _backupSheets(state),
                icon: const Icon(Icons.cloud_upload_rounded),
                label: Text(state.t('sheets_backup')),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateField(
    BuildContext context,
    String label,
    DateTime date,
    VoidCallback onTap,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: mutedTextColor(context),
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: borderColorOf(context)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_rounded,
                  size: 18,
                  color: mutedTextColor(context),
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat('d MMM yyyy', 'id_ID').format(date),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
