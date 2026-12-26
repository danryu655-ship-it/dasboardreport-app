import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../card_theme.dart';
import '../sync/sync_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bug_report_screen.dart';
import 'export_screen.dart';
import 'import_screen.dart';
import 'lock_screen.dart';

/// Layar "Lainnya" (pengaturan) — cerminan modal #modalSettings di web.
/// v1: TIDAK ADA item Backup GSheet (scope: tanpa sinkronisasi server).
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.t('more_title'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SettingsItem(
                icon: Icons.language_rounded,
                iconColor: AppColors.blue,
                label: state.t('settings_language'),
                trailing: Text(
                  state.lang.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: state.themedPurple,
                  ),
                ),
                onTap: () => state.toggleLang(),
              ),
              const SizedBox(height: 8),
              // Mode Gelap/Terang (2.9.34) — tersimpan di SharedPreferences
              // lewat AppState.toggleTheme, jadi tidak balik terang tiap
              // buka aplikasi.
              SettingsItem(
                icon: state.isDark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                iconColor: state.effectiveAccentColor,
                label: state.t('theme_mode'),
                trailing: Switch(
                  value: state.isDark,
                  activeThumbColor: state.effectiveAccentColor,
                  onChanged: (_) => state.toggleTheme(),
                ),
                onTap: () => state.toggleTheme(),
              ),
              const SizedBox(height: 8),
              // Pemilih warna aksen kartu (2.9.34, pola Nihongo Santai):
              // Ungu / Biru / Hijau / Oranye, tersimpan, dipakai sebagai
              // seed tema + warna folder card.
              _AccentPicker(state: state),
              const SizedBox(height: 8),
              // Tema kartu saldo utama (2.9.41): enam tema visual
              // turunan warna aksen, pratinjau mini bisa diketuk,
              // tersimpan permanen.
              // 2.9.42: + lima tema hari raya berpalet sendiri dan
              // pilihan Otomatis mengikuti tanggal.
              // 2.9.43: tema hari raya aktif mewarnai seluruh
              // aplikasi (aksen efektif), bukan hanya kartu saldo.
              _BalanceCardThemePicker(state: state),
              const SizedBox(height: 8),
              // Efek animasi hari raya (2.9.44): salju/petasan/
              // lampion/dll di atas seluruh aplikasi saat tema hari
              // raya aktif. Default menyala, tersimpan permanen;
              // mematikan menghentikan animasi seketika.
              _HolidayEffectsToggle(state: state),
              const SizedBox(height: 8),
              SettingsItem(
                icon: Icons.bug_report_rounded,
                iconColor: AppColors.danger,
                label: state.t('bug_report'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BugReportScreen()),
                ),
              ),
              const SizedBox(height: 8),
              SettingsItem(
                icon: Icons.new_releases_rounded,
                iconColor: AppColors.green,
                label: state.t('update_notes'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UpdateNotesScreen()),
                ),
              ),
              const SizedBox(height: 8),
              SettingsItem(
                icon: Icons.history_rounded,
                iconColor: AppColors.purple,
                label: state.t('settings_activity_log'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ActivityLogScreen()),
                ),
              ),
              const SizedBox(height: 8),
              SettingsItem(
                icon: Icons.lock_rounded,
                iconColor: AppColors.orange,
                label: state.t('settings_pin'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const LockScreen(mode: 'set'),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Manajemen Profil TIDAK lagi di menu ini (2.9.36):
              // pengelolaannya sudah ada di tempat lain (ketuk nama profil
              // di Beranda) — sama seperti Tagihan/Hutang/Kalender/Wrapped
              // di 2.9.34. Layar/fiturnya tetap ada (profile_screen.dart,
              // termasuk ikon hapus profil 2.9.35) — hanya baris menunya
              // yang dihapus.
              // Hapus Data (2.9.35) — HAPUS LOKAL SAJA: semua data di HP
              // dihapus, Supabase + Google Sheet TIDAK ikut terhapus.
              // Sesi anonim ikut di-sign-out supaya data lama tidak balik
              // lewat pull (lihat AppState.wipeLocalData).
              SettingsItem(
                icon: Icons.delete_forever_rounded,
                iconColor: AppColors.danger,
                label: state.t('wipe_data'),
                onTap: () => _confirmWipeData(context, state),
              ),
              // Tagihan, Hutang Piutang, Kalender & Financial Wrapped
              // TIDAK lagi di menu ini (2.9.34): semuanya sudah ada di
              // tempat lain (Beranda / navigasi), jadi baris ini duplikat.
              // Layar/fiturnya tetap ada — hanya baris menunya yang dihapus.
              const SizedBox(height: 8),
              // Status + tombol sinkronisasi cloud (Supabase) — MANUAL
              // (2.9.35): sync HANYA jalan saat pengguna menekan tombol
              // "Sinkronkan" (atau baris status ini). Satu ketukan =
              // upload antrean lokal + pull perubahan cloud. Baris status
              // menampilkan "Terakhir disinkronkan ..." dan, bila ada
              // perubahan lokal yang belum di-upload, "{n} perubahan
              // belum disinkronkan".
              ListenableBuilder(
                listenable: state.sync,
                builder: (ctx, _) {
                  final sync = state.sync;
                  final statusText = switch (sync.status) {
                    SyncStatus.disabled => state.t('sync_disabled'),
                    SyncStatus.idle => state.t('sync_synced'),
                    SyncStatus.syncing => state.t('sync_syncing'),
                    SyncStatus.synced => state.t('sync_synced'),
                    SyncStatus.error => state.t('sync_error'),
                  };
                  final statusLine = sync.pendingCount > 0
                      ? state.t('sync_pending', {
                          'n': sync.pendingCount.toString(),
                        })
                      : statusText;
                  final lastMs = sync.lastSyncAtMs;
                  final lastSync = lastMs == null
                      ? null
                      : DateFormat(
                          'd MMM yyyy, HH.mm',
                          state.lang == 'en' ? 'en_US' : 'id_ID',
                        ).format(DateTime.fromMillisecondsSinceEpoch(lastMs));
                  final isSyncing = sync.status == SyncStatus.syncing;
                  return Column(
                    children: [
                      SettingsItem(
                        icon: Icons.cloud_rounded,
                        iconColor: AppColors.purple,
                        label: state.t('sync_title'),
                        trailing: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              statusLine,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: mutedTextColor(context),
                              ),
                            ),
                            if (lastSync != null)
                              Text(
                                state.t('sync_last', {'time': lastSync}),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: mutedTextColor(context),
                                ),
                              ),
                          ],
                        ),
                        onTap: () => _tapSync(context, state),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isSyncing
                              ? null
                              : () => _tapSync(context, state),
                          icon: const Icon(Icons.sync_rounded, size: 18),
                          label: Text(
                            isSyncing
                                ? state.t('sync_syncing')
                                : state.t('sync_now'),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              Text(
                state.t('export_backup_title'),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              // Ekspor PDF + Excel digabung jadi SATU menu (laporan user
              // 2026-11-07): format dipilih di layar Ekspor.
              SettingsItem(
                icon: Icons.file_download_rounded,
                iconColor: primaryTextColor(context),
                label: state.t('export_data'),
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const ExportScreen())),
              ),
              const SizedBox(height: 8),
              // Import Excel — tepat di bawah Ekspor Excel (laporan user
              // 2026-11-06): masukkan data dari website DasboardReport.
              SettingsItem(
                icon: Icons.upload_file_rounded,
                iconColor: AppColors.purple,
                label: state.t('import_excel'),
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const ImportScreen())),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 10),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: borderColorOf(context)),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      state.t('app_version'),
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.t('app_tagline'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ketuk tombol/baris "Sinkronkan": jalankan sync manual (upload antrean
  /// lokal + pull perubahan cloud). Bila sync belum diatur, beri tahu
  /// pengguna — jangan diam.
  void _tapSync(BuildContext context, AppState state) {
    final sync = state.sync;
    if (sync.status == SyncStatus.disabled) {
      showAppSnack(context, state.t('sync_disabled'), isError: true);
    } else {
      sync.syncNow();
    }
  }

  /// Dialog konfirmasi "Hapus Data" (2.9.35): tegas menjelaskan bahwa
  /// semua data di HP ini dihapus, tapi Supabase + Google Sheet TIDAK
  /// ikut terhapus — dan jangan tekan Backup ke Google Sheets dulu
  /// setelah wipe (logika delete-missing-rows 2.9.35 akan ikut menghapus
  /// data lama dari Sheet bila skrip baru sudah di-deploy).
  Future<void> _confirmWipeData(BuildContext context, AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(state.t('wipe_data_title')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(state.t('wipe_data_warning')),
            const SizedBox(height: 12),
            Text(state.t('wipe_data_sheets_warning')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(state.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(state.t('wipe_data_confirm')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await state.wipeLocalData();
    if (!context.mounted) return;
    showAppSnack(context, state.t('wipe_data_success'));
  }
}

/// Pemilih warna aksen kartu (2.9.34): empat lingkaran warna, yang
/// aktif diberi cincin + centang. Ketuk untuk menyimpan pilihan.
class _AccentPicker extends StatelessWidget {
  final AppState state;

  const _AccentPicker({required this.state});

  @override
  Widget build(BuildContext context) {
    // Preview langsung (2.9.36): empat bilah mini di bawah pilihan warna
    // menunjukkan warna kartu Ringkasan Beranda untuk aksen yang aktif —
    // begitu warna diketuk, bilah ini ikut berubah. Sejak 2.9.43
    // bilahnya memakai aksen EFEKTIF (warna yang benar-benar tampil):
    // saat tema hari raya aktif, bilah menunjukkan warna hari raya dan
    // ada petunjuk di bawahnya; lingkaran pilihan + centang tetap
    // warna pilihan user sendiri.
    final previewColors = summaryCardColors(state.effectiveAccentColor);
    return Material(
      color: softSurface(context),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.palette_rounded,
                  size: 20,
                  color: state.effectiveAccentColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    state.t('theme_accent'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                ...AppAccent.options.asMap().entries.map((entry) {
                  final index = entry.key;
                  final option = entry.value;
                  final selected = state.accentIndex == index;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: GestureDetector(
                      onTap: () => state.setAccent(index),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: option.color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  width: 2,
                                )
                              : null,
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                  );
                }),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < previewColors.length; i++)
                  Expanded(
                    child: Container(
                      height: 26,
                      margin: EdgeInsets.only(
                        right: i == previewColors.length - 1 ? 0 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: previewColors[i],
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
              ],
            ),
            // Petunjuk (2.9.43): tema hari raya aktif menimpa Warna
            // Kartu di seluruh aplikasi — pilihan di atas tetap
            // tersimpan dan berlaku lagi begitu tema non-hari-raya
            // dipilih, jadi user tidak bingung kenapa ganti warna
            // tidak langsung terlihat.
            if (state.isHolidayThemeActive) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.celebration_rounded,
                    size: 14,
                    color: state.effectiveAccentColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      state.t('accent_overridden_by_holiday'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Sakelar efek animasi hari raya (2.9.44), tepat di bawah pemilih
/// tema kartu saldo. Pola sama seperti Mode Gelap: ketuk baris atau
/// sakelarnya untuk menyalakan/mematikan; pilihan tersimpan
/// permanen dan animasi berhenti seketika saat dimatikan.
class _HolidayEffectsToggle extends StatelessWidget {
  final AppState state;

  const _HolidayEffectsToggle({required this.state});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: softSurface(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () =>
            state.setHolidayEffectsEnabled(!state.holidayEffectsEnabled),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 20,
                color: state.effectiveAccentColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.t('holiday_effects'),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.t('holiday_effects_hint'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).textTheme.bodySmall?.color?.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: state.holidayEffectsEnabled,
                activeThumbColor: state.effectiveAccentColor,
                onChanged: (value) => state.setHolidayEffectsEnabled(value),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pemilih tema kartu saldo utama (2.9.41): pratinjau mini tiap tema
/// digambar dengan permukaan yang sama persis seperti kartu asli
/// (BalanceCardSurface + aksen pilihan user — pratinjau tema aksen
/// tetap memakai Warna Kartu user walau tema hari raya sedang aktif
/// mewarnai aplikasi, 2.9.43), yang terpilih diberi cincin +
/// centang. Ketuk untuk menyimpan; Beranda langsung ikut berubah.
class _BalanceCardThemePicker extends StatelessWidget {
  final AppState state;

  const _BalanceCardThemePicker({required this.state});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: softSurface(context),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.style_rounded,
                  size: 20,
                  color: state.effectiveAccentColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    state.t('balance_card_theme'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _themeGrid(context, BalanceCardTheme.accentThemes),
            const SizedBox(height: 14),
            // Tema hari raya (2.9.42): palet sendiri, tidak mengikuti
            // Warna Kartu. Otomatis mengikuti tanggal hari ini.
            Text(
              state.t('card_theme_holiday_group'),
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              state.t('card_theme_automatic_hint'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).textTheme.bodySmall?.color?.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 10),
            _themeGrid(context, BalanceCardTheme.holidayThemes),
          ],
        ),
      ),
    );
  }

  Widget _themeGrid(BuildContext context, List<BalanceCardTheme> themes) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.35,
      children: [for (final theme in themes) _themeOption(context, theme)],
    );
  }

  Widget _themeOption(BuildContext context, BalanceCardTheme theme) {
    final selected = state.balanceCardTheme == theme;
    // Pratinjau Otomatis menampilkan tema yang aktif hari ini.
    final previewTheme = effectiveBalanceCardTheme(theme);
    return GestureDetector(
      onTap: () => state.setBalanceCardTheme(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: selected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: 2,
                      )
                    : null,
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: BalanceCardSurface(
                      theme: previewTheme,
                      accent: state.accentColor,
                      borderRadius: 10,
                      padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
                      // Bilah mini meniru label + nominal saldo.
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 52,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (selected)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: state.effectiveAccentColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            state.t(theme.labelKey),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Log aktivitas — cerminan modal #modalLogAktivitas (maks 50 entri).
class ActivityLogScreen extends StatelessWidget {
  const ActivityLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(state.t('settings_activity_log'))),
      body: state.logs.isEmpty
          ? Center(
              child: Text(
                'Belum ada aktivitas tercatat.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: state.logs.length,
              itemBuilder: (_, i) {
                final log = state.logs[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: softSurface(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.deskripsi,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        log.waktu,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

/// Catatan update — konten statis seperti modal web (2.9.52 terbaru).
class UpdateNotesScreen extends StatelessWidget {
  const UpdateNotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final notes = [
      (
        'Version 2.9.53 (Terbaru)',
        [
          'ID profil: setiap profil sekarang punya ID pendek unik (mis. Daniel #A3F9) yang tampil di samping nama profil di Beranda dan di daftar profil — supaya tidak tertukar bila ada dua profil bernama sama. ID dibuat otomatis sekali, tetap sama walau nama profil diganti, dan hanya tersimpan di HP ini.',
        ],
      ),
      (
        'Version 2.9.52',
        [
          'Keamanan backup Google Sheets: sekarang ada kolom Kunci Backup di layar Ekspor. Isi kunci yang sama dengan KUNCI_BACKUP di Apps Script — tanpa kunci yang benar, server menolak backup, jadi orang lain tidak bisa menimpa atau menghapus backup keuanganmu.',
          'Kunci hanya tersimpan di HP ini dan di Apps Script milikmu, tidak tertanam di aplikasi.',
        ],
      ),
      (
        'Version 2.9.51',
        [
          'Koreksi Gestun: Gestun sekarang adalah kategori Pemasukan (dengan ikon kartu kredit ungu), bukan metode pembayaran. Metode pembayaran Gestun di Pengeluaran dihapus karena salah tempat.',
          'Cara mencatatnya: pilih Pemasukan, kategori Gestun, metode Transfer Bank — Bank Asal pilihan bank lengkap seperti yang lain, dan Bank Tujuan juga muncul seperti Transfer Bank biasa.',
          'Transaksi lama tidak berubah dan tetap bisa diedit seperti biasa, termasuk bila ada yang sempat tercatat memakai metode Gestun.',
        ],
      ),
      (
        'Version 2.9.50',
        [
          'Metode pembayaran Gestun pindah ke sisi Pengeluaran — sekarang Gestun hanya muncul saat mencatat pengeluaran, tidak lagi di Pemasukan.',
          'Di Pengeluaran, Gestun tetap sama: pilihan banknya hanya BCA, MNC, dan Danamon. Metode pembayaran lain di kedua sisi tidak berubah.',
          'Transaksi lama tidak berubah dan tetap bisa diedit seperti biasa.',
        ],
      ),
      (
        'Version 2.9.49',
        [
          'Kategori pengeluaran baru: Top Up Flazz — untuk mencatat isi ulang kartu Flazz, lengkap dengan ikon contactless biru tua khas Flazz. Kategori ini juga muncul di Anggaran dan Ringkasan Bulanan.',
          'Metode pembayaran baru: Tarik Tunai, dengan pilihan bank lengkap yang sama seperti Transfer Bank.',
          'Metode Credit Card kini punya Bank Tujuan (hanya BCA, MNC, Danamon) supaya jelas bayar ke mana, tampil di daftar transaksi seperti Transfer Bank.',
          'Transaksi lama tidak berubah dan tetap bisa diedit seperti biasa.',
        ],
      ),
      (
        'Version 2.9.48',
        [
          'Kategori pengeluaran baru: Investasi — untuk mencatat pembelian saham, crypto, atau deposito sebagai pengeluaran, lengkap dengan pilihan sub Saham/Crypto/Deposito dan ikonnya. Kategori ini juga muncul di Anggaran dan Ringkasan Bulanan.',
          'Metode pembayaran baru: Gestun. Bila Gestun dipilih, pilihan banknya hanya BCA, MNC, dan Danamon.',
          'Transaksi lama tidak berubah dan tetap bisa diedit seperti biasa.',
        ],
      ),
      (
        'Version 2.9.47',
        [
          'Setiap kategori kini punya ikon berwarna sendiri dalam lingkaran lembut, gaya aplikasi keuangan modern: Makan & Minum oranye, Transportasi biru, Belanja pink, Gaji hijau, dan seterusnya — kategori langsung dikenali sekilas tanpa membaca teksnya.',
          'Ikon kategori tampil di kartu Anggaran, daftar transaksi Beranda & Wallet, rincian Ringkasan Bulanan, dan pemilih kategori saat mencatat transaksi. Transaksi pemasukan juga memakai ikon kategorinya (Gaji, Bonus, Hasil Usaha, Investasi).',
          'Hanya tampilan yang berubah: data, anggaran, warna status, tema hari raya, dan mode privasi tetap sama, terbaca di mode terang maupun gelap.',
        ],
      ),
      (
        'Version 2.9.46',
        [
          'Fitur baru Anggaran Bulanan di tab Laporan: atur batas pengeluaran per kategori (Makan & Minum, Transportasi, Belanja, dan lainnya), lalu pantau terpakai, sisa, dan persennya dengan progress bar berwarna — aksen aplikasi saat aman, oranye saat mendekati batas (80%), merah bila lewat.',
          'Batas berlaku tetap tiap bulan dan terpisah per profil, jadi anggaran tiap anggota keluarga tidak tercampur. Di layar Anggaran kamu juga bisa melihat bulan-bulan sebelumnya; ketuk kategori untuk mengubah atau menghapus batasnya.',
          'Anggaran tersimpan lokal di HP saja dan mengikuti mode privasi nominal seperti angka lain di aplikasi.',
        ],
      ),
      (
        'Version 2.9.45',
        [
          'Perbaikan mode gelap: nominal pengeluaran di Beranda, Wallet, dan Laporan kini terang dan terbaca — sebelumnya hitam di atas latar gelap sehingga nyaris tidak terlihat.',
          'Label chip filter, judul layar, angka kalender, tombol PIN, dan teks lain yang ikut gelap di mode gelap juga diperbaiki di seluruh aplikasi. Nominal pemasukan tetap hijau.',
          'Mode terang tidak berubah sama sekali, begitu juga tema hari raya dan efek animasinya.',
        ],
      ),
      (
        'Version 2.9.44',
        [
          'Efek animasi per hari raya di atas seluruh aplikasi: Natal salju jatuh, Tahun Baru petasan meledak, Imlek lampion melayang, Idul Fitri bintang berkelip dan ketupat melayang, Kemerdekaan konfeti merah-putih berjatuhan.',
          'Efek berjalan saat tema hari raya aktif — dipilih manual di Tema Kartu Saldo, atau lewat Otomatis saat hari raya sedang musim. Efeknya tidak mengganggu sentuhan dan berhenti sendiri saat aplikasi di latar.',
          'Tidak suka efeknya? Matikan lewat sakelar baru "Efek Hari Raya" di Lainnya, tepat di bawah Tema Kartu Saldo. Pilihanmu tersimpan; tema dan warna aplikasi tidak berubah.',
        ],
      ),
      (
        'Version 2.9.43',
        [
          'Tema hari raya kini mengubah SELURUH tampilan aplikasi, bukan hanya kartu Main balance: kartu Pemasukan, Pengeluaran, Tagihan, dan Piutang, tombol dan navigasi, chip, grafik, sampai nuansa latar layar — semuanya mengikuti warna khas hari raya yang dipilih (Natal hijau, Imlek merah, Idul Fitri hijau zamrud, Tahun Baru ungu, Kemerdekaan merah bendera).',
          'Berlaku juga untuk pilihan Otomatis saat hari raya sedang musim. Di luar musim, atau bila kamu memilih tema biasa (Polos sampai Mesh Warna), tampilan kembali persis seperti sebelumnya mengikuti Warna Kartu pilihanmu.',
          'Pilihan Warna Kartu tidak hilang: selama tema hari raya aktif ada petunjuk di seksi Warna Kartu, dan pilihanmu berlaku lagi begitu tema non-hari-raya dipilih.',
        ],
      ),
      (
        'Version 2.9.42',
        [
          'Tema hari raya baru untuk kartu Main balance di Lainnya > Tema Kartu Saldo: Natal, Imlek, Idul Fitri, Tahun Baru, dan Kemerdekaan — masing-masing dengan warna khasnya sendiri, tidak mengikuti Warna Kartu.',
          'Pilihan Otomatis: kartu berganti tema sendiri mengikuti hari raya yang sedang musim — Natal sepanjang Desember, Tahun Baru di pergantian tahun, Imlek, Idul Fitri, dan Kemerdekaan di bulan Agustus. Di luar musim hari raya, kartu kembali ke Polos.',
          'Tema manual tetap menang: kalau kamu memilih tema tertentu, kartu tidak berubah mengikuti tanggal. Pilihan tema lamamu juga tidak berubah.',
        ],
      ),
      (
        'Version 2.9.41',
        [
          'Tema Kartu Saldo baru di Lainnya — enam tema visual untuk kartu Main balance: Polos, Gelombang, Gelembung, Garis Diagonal, Bintang, dan Mesh Warna. Ketuk pratinjau mininya untuk memilih; pilihan tersimpan dan Beranda langsung berubah.',
          'Semua tema mengikuti Warna Kartu yang dipilih, jadi tetap nyambung dengan warna aksenmu. Polos adalah tampilan lama persis (default).',
          'Hanya kartu saldo utama yang bertema — kartu Pemasukan, Pengeluaran, Tagihan, dan Piutang tidak berubah.',
        ],
      ),
      (
        'Version 2.9.40',
        [
          'Ringkasan Bulanan baru di layar Laporan — grafik batang pemasukan vs pengeluaran 6 bulan terakhir (termasuk bulan berjalan). Ketuk batang bulan untuk melihat detailnya.',
          'Detail per bulan: total pemasukan, total pengeluaran, dan selisih. Bulan bisa digeser mundur/maju (tidak bisa melewati bulan berjalan).',
          'Rincian pengeluaran per kategori untuk bulan terpilih, lengkap dengan batang, nominal, dan persentase — urut dari yang terbesar.',
        ],
      ),
      (
        'Version 2.9.39',
        [
          'Perbaikan izin internet — aplikasi kini bisa akses jaringan. Sebelumnya sinkronisasi cloud dan backup Google Sheets gagal karena izin INTERNET tidak ada di manifest utama (hanya ada di manifest debug).',
        ],
      ),
      (
        'Version 2.9.37',
        [
          'Ikon HD baru — logo dibuat ulang dari nol di resolusi tinggi, jauh lebih tajam di launcher, Beranda, dan splash screen.',
        ],
      ),
      (
        'Version 2.9.36',
        [
          'Kartu Ringkasan Beranda kini mengikuti warna aksen yang dipilih (Ungu, Biru, Hijau, Oranye), lengkap dengan preview empat bilah mini di pemilih warna.',
          'Splash screen baru saat aplikasi dibuka — tampil 30 detik dan bisa dilewati dengan ketukan di mana saja.',
          'Baris "Manajemen Profil" dihapus dari menu Lainnya (pengelolaannya ada di layar profil lewat ketuk nama profil di Beranda).',
        ],
      ),
      (
        'Version 2.9.35',
        [
          'Hapus Profil di Manajemen Profil — profil beserta semua transaksi, tagihan, dan utang/piutangnya terhapus permanen (juga di Supabase dan Google Sheets pada backup berikutnya). Profil aktif pindah otomatis ke profil lain; satu-satunya profil tidak bisa dihapus.',
          'Backup Google Sheets kini menghapus baris yang sudah dihapus di aplikasi (bukan lagi arsip). WAJIB deploy ulang Apps Script — lihat Catatan Update di atas / docs/UPDATE_AMAN.md, karena data yang terhapus di Sheet tidak bisa kembali.',
          'Hapus Data di Lainnya — hapus SEMUA data di HP ini saja (Supabase dan Sheet tidak ikut terhapus). Sesi anonim ikut di-sign-out supaya data lama tidak balik. Jangan tekan Backup ke Google Sheets dulu setelah Hapus Data.',
          'Sinkronisasi cloud kini MANUAL — tidak ada lagi upload otomatis. Tekan tombol "Sinkronkan" di Lainnya untuk upload + pull. Status menampilkan perubahan yang belum disinkronkan dan waktu sinkron terakhir.',
        ],
      ),
      (
        'Version 2.9.34',
        [
          'Mode Gelap/Terang di Lainnya — pilihan tersimpan, tidak balik terang tiap buka aplikasi.',
          'Warna aksen kartu bisa dipilih (Ungu, Biru, Hijau, Oranye) — dipakai tema + folder card.',
          'Menu Lainnya dirapikan: Tagihan, Hutang Piutang, Kalender & Financial Wrapped dihapus dari sini (sudah ada di tempat lain).',
        ],
      ),
      (
        'Version 2.9.33',
        [
          'Animasi cairan import/export, progres nyata, export langsung tersimpan ke folder Download.',
          'Perbaikan rentang export & backup Google Sheets (HTTP 405).',
          'Rilis stabil pertama dengan keystore permanen — update berikutnya tinggal menimpa.',
        ],
      ),
      (
        'Version 2.9.31',
        [
          'Versi Android native (Flutter) — Dashboard, kunci PIN, manajemen profil, semua data tersimpan lokal di perangkat.',
        ],
      ),
      (
        'Version 2.9.30',
        [
          'Manajemen Profil & Profil Pill — Penambahan fitur pindah profil cepat dan pengaturan nama profil aktif.',
          'Mode Privasi (Sembunyikan Saldo) — Fitur tombol mata untuk menyembunyikan nominal saldo dari pandangan orang lain.',
        ],
      ),
      (
        'Version 2.8.x',
        [
          'Integrasi MySQL & Google Sheets — Dukungan backup data ganda secara online maupun lokal offline. (Tidak termasuk v1 Android — semua data lokal.)',
          'Scan Struk AI (Tesseract) — Otomatis membaca nominal, tanggal, dan merchant dari foto struk belanja. (Fase berikutnya.)',
        ],
      ),
    ];
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(state.t('update_notes'))),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: notes.length,
        itemBuilder: (_, i) {
          final (version, items) = notes[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: softSurface(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColorOf(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cardSurface(context),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: AppShadows.soft,
                  ),
                  child: Text(
                    version,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '• ',
                          style: TextStyle(
                            color: state.themedPurple,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            item,
                            style: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.copyWith(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
