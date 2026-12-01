import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../sync/sync_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bug_report_screen.dart';
import 'export_screen.dart';
import 'import_screen.dart';
import 'lock_screen.dart';
import 'profile_screen.dart';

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
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.purple,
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
                iconColor: state.accentColor,
                label: state.t('theme_mode'),
                trailing: Switch(
                  value: state.isDark,
                  activeThumbColor: state.accentColor,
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
              SettingsItem(
                icon: Icons.group_rounded,
                iconColor: AppColors.blue,
                label: state.t('settings_profile'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
              ),
              // Tagihan, Hutang Piutang, Kalender & Financial Wrapped
              // TIDAK lagi di menu ini (2.9.34): semuanya sudah ada di
              // tempat lain (Beranda / navigasi), jadi baris ini duplikat.
              // Layar/fiturnya tetap ada — hanya baris menunya yang dihapus.
              const SizedBox(height: 8),
              // Status sinkronisasi cloud (Supabase) — offline-first.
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
                  final trailing = sync.pendingCount > 0
                      ? state.t('sync_pending', {
                          'n': sync.pendingCount.toString(),
                        })
                      : statusText;
                  return SettingsItem(
                    icon: Icons.cloud_rounded,
                    iconColor: AppColors.purple,
                    label: state.t('sync_title'),
                    trailing: Text(
                      trailing,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                    onTap: () {
                      if (sync.status == SyncStatus.disabled) {
                        showAppSnack(
                          context,
                          state.t('sync_disabled'),
                          isError: true,
                        );
                      } else {
                        sync.syncNow();
                      }
                    },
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
                iconColor: AppColors.black,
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
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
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
}

/// Pemilih warna aksen kartu (2.9.34): empat lingkaran warna, yang
/// aktif diberi cincin + centang. Ketuk untuk menyimpan pilihan.
class _AccentPicker extends StatelessWidget {
  final AppState state;

  const _AccentPicker({required this.state});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: softSurface(context),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            Icon(
              Icons.palette_rounded,
              size: 20,
              color: state.accentColor,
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

/// Catatan update — konten statis seperti modal web (2.9.31 terbaru).
class UpdateNotesScreen extends StatelessWidget {
  const UpdateNotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final notes = [
      (
        'Version 2.9.34 (Terbaru)',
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
                        const Text(
                          '• ',
                          style: TextStyle(
                            color: AppColors.purple,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            item,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontSize: 12),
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
