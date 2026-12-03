import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../db.dart';
import '../models.dart';
import '../prefs.dart';
import 'supabase_config.dart';

/// Status sinkronisasi cloud (untuk ditampilkan di UI).
enum SyncStatus { disabled, idle, syncing, synced, error }

/// Sinkronisasi Supabase — offline-first, MANUAL (sejak 2.9.35).
///
/// Arsitektur:
/// - Data utama TETAP di SQLite lokal. Setiap mutasi lokal dicatat ke tabel
///   `sync_queue` (via [recordChange]) — tidak ada data yang hilang saat
///   offline. Antrean HANYA menunggu: tidak ada push/pull otomatis.
/// - MANUAL (sejak 2.9.35, perintah user): sinkronisasi HANYA jalan saat
///   pengguna menekan tombol "Sinkronkan" (layar Lainnya) yang memanggil
///   [syncNow] — satu ketukan meng-upload antrean lokal (upsert/delete)
///   lalu menarik perubahan server. SEBELUM 2.9.35 sync berjalan otomatis
///   (push ~2 detik setelah perubahan + pull saat buka aplikasi) — kedua
///   pemicu itu sudah dimatikan: [recordChange] tidak lagi menjadwalkan
///   sync, [init] tidak lagi memanggil [syncNow].
/// - Bila Supabase terkonfigurasi (URL + anon key via --dart-define) dan ada
///   internet, [syncNow] mendorong antrean ke tabel Supabase, lalu pull
///   baris yang berubah sejak sinkronisasi terakhir.
/// - Hapus DUA ARAH (sejak 2026-11-06): hapusan lokal di-push (baris server
///   dihapus + tombstone dicatat di tabel `sync_deletes`); pull membaca
///   tombstone dan menghapus baris lokal yang memang dihapus di Supabase.
///   Tombstone untuk tabel ber-id numerik ms epoch (transactions, bills,
///   debts) DAN untuk profiles (sejak 2.9.35 — kunci profil adalah `nama`,
///   disimpan di kolom `row_key`, `row_id` 0; penjaga pull-nya membandingkan
///   `updated_at` baris server, bukan id). bug_reports tidak memakai
///   tombstone (id AUTOINCREMENT bertabrakan antar perangkat; laporan bug
///   hanya naik).
/// - Auth: anonymous (satu identitas per instalasi). RLS di Supabase
///   mengisolasi data per `auth.uid()`. Bila anonymous auth belum diaktifkan
///   di proyek Supabase, status menjadi error dan aplikasi tetap jalan lokal.
/// - Bila Supabase BELUM terkonfigurasi, semua method menjadi no-op dan
///   status [SyncStatus.disabled] — fitur inti tidak terhambat.
class SyncService extends ChangeNotifier {
  SyncService._();
  static final SyncService instance = SyncService._();

  SyncStatus _status = SyncStatus.disabled;
  SyncStatus get status => _status;

  String _lastError = '';
  String get lastError => _lastError;

  int _pendingCount = 0;
  int get pendingCount => _pendingCount;

  /// Waktu sinkronisasi manual terakhir (ms epoch, dari
  /// [PrefsHelper.getLastSyncAt]). null = belum pernah sinkron. Dipakai
  /// UI (layar Lainnya) untuk "Terakhir disinkronkan ...".
  int? _lastSyncAtMs;
  int? get lastSyncAtMs => _lastSyncAtMs;

  bool _initialized = false;
  bool _syncing = false;

  /// `Supabase.initialize` hanya boleh sekali per proses — bila [init]
  /// dipanggil lagi setelah [signOut] (masuk anonim baru), lewati
  /// inisialisasi dan langsung sign-in ulang.
  static bool _supabaseInitialized = false;

  /// Nama tabel Supabase — sama dengan tabel lokal (kecuali log & antrean).
  /// 'wallets' TIDAK ada di sini: web app tidak punya CRUD akun dompet,
  /// jadi aplikasi tidak menulis ke tabel wallets (lihat supabase-schema.sql).
  static const List<String> syncTables = [
    'profiles',
    'transactions',
    'bills',
    'debts',
    'bug_reports',
  ];

  /// Tabel yang memakai tombstone hapusan di `sync_deletes`.
  /// Syarat untuk tabel ber-id numerik: id = ms epoch pembuatan, sehingga
  /// pull bisa membedakan baris yang dibuat SEBELUM hapusan (harus ikut
  /// terhapus) dari baris yang dibuat SESUDAH hapusan (data baru, jangan
  /// hapus). Pengecualian: 'profiles' — profil lokal tidak punya id
  /// numerik, kuncinya adalah `nama` (disimpan di `row_key`, `row_id` 0);
  /// penjaga pull-nya ada di [_pullDeletes] (bandingkan `updated_at`
  /// baris server dengan waktu hapusan).
  static const List<String> tombstoneTables = [
    'profiles',
    'transactions',
    'bills',
    'debts',
  ];

  /// Bangun baris tombstone dari satu entri antrean hapusan.
  /// Mengembalikan null bila tabel tidak memakai tombstone (bug_reports,
  /// wallets) — hapusan tabel itu tetap di-push ke server seperti biasa,
  /// hanya saja tidak meninggalkan jejak untuk pull.
  /// `deletedAtMs` = waktu hapusan dicatat lokal (createdAt antrean).
  /// `rowKey` = kunci baris untuk tabel tanpa id numerik (profiles: nama
  /// profil); tabel ber-id numerik memakai ''.
  static Map<String, dynamic>? buildTombstone({
    required String table,
    required int rowId,
    String rowKey = '',
    required int deletedAtMs,
    required String userId,
  }) {
    if (!tombstoneTables.contains(table)) return null;
    return {
      'table_name': table,
      'row_id': rowId,
      'row_key': rowKey,
      'deleted_at':
          DateTime.fromMillisecondsSinceEpoch(deletedAtMs).toIso8601String(),
      'user_id': userId,
    };
  }

  /// Penjaga anti-false-delete untuk pull: terapkan tombstone hanya bila
  /// baris lokal dibuat SEBELUM hapusan (id = ms epoch pembuatan).
  /// Baris dengan id > deletedAt dibuat sesudah hapusan (data baru atau
  /// dibuat ulang) — jangan hapus. id == deletedAt (ambiguitas 1 ms)
  /// juga TIDAK dihapus: lebih aman mempertahankan baris.
  static bool shouldApplyTombstone({
    required int rowId,
    required int deletedAtMs,
  }) =>
      rowId < deletedAtMs;

  /// Inisialisasi Supabase bila terkonfigurasi. Aman dipanggil kapan saja;
  /// bila tidak terkonfigurasi, langsung menjadi disabled.
  /// MANUAL (2.9.35): init HANYA menyiapkan sesi (sign-in anonim) — TIDAK
  /// memicu sync. Sinkronisasi hanya jalan lewat [syncNow] dari tombol
  /// "Sinkronkan".
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    if (!CloudConfig.isSupabaseConfigured) {
      _setStatus(SyncStatus.disabled);
      return;
    }
    try {
      if (!_supabaseInitialized) {
        await Supabase.initialize(
          url: CloudConfig.supabaseUrl,
          // publishableKey = anon key (nama baru Supabase; nilainya sama).
          publishableKey: CloudConfig.supabaseAnonKey,
        );
        _supabaseInitialized = true;
      }
      // Auth anonim: satu identitas stabil per instalasi (tanpa login email).
      final auth = Supabase.instance.client.auth;
      if (auth.currentSession == null) {
        await auth.signInAnonymously();
      }
      _setStatus(SyncStatus.idle);
      await _refreshPendingCount();
    } catch (e) {
      _lastError = e.toString();
      _setStatus(SyncStatus.error);
    }
  }

  SupabaseClient get _client => Supabase.instance.client;

  String? get _userId => _client.auth.currentUser?.id;

  /// Keluar dari sesi anonim — dipakai "Hapus Data" lokal (2.9.35).
  /// Sesi lama ditutup supaya sinkronisasi BERIKUTNYA mendapat user_id
  /// anonim BARU (lewat [init] → sign-in anonim) dan pull tidak menarik
  /// kembali data cloud lama ke HP. Data lama di Supabase TIDAK dihapus —
  /// tetap utuh di bawah user_id lama. No-op bila Supabase belum
  /// terkonfigurasi / belum pernah init. Gagal sign-out (mis. offline)
  /// tidak menggagalkan wipe lokal: sesi lama akan berakhir sendiri saat
  /// token kedaluwarsa, dan antrean sync sudah dikosongkan oleh wipe.
  /// Setelah ini, [init] bisa dipanggil lagi (masuk anonim baru) tanpa
  /// init ulang Supabase (lihat [_supabaseInitialized]).
  Future<void> signOut() async {
    if (!CloudConfig.isSupabaseConfigured || !_initialized) return;
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Lanjutkan wipe lokal walau sign-out gagal (lihat doc di atas).
    }
    _initialized = false;
    _pendingCount = 0;
    _setStatus(SyncStatus.disabled);
  }

  void _setStatus(SyncStatus s) {
    _status = s;
    notifyListeners();
  }

  Future<void> _refreshPendingCount() async {
    _pendingCount = await DatabaseHelper.instance.syncQueueCount();
    _lastSyncAtMs = await PrefsHelper.getLastSyncAt();
    notifyListeners();
  }

  /// Catat perubahan lokal ke antrean sync (dipanggil AppState setiap
  /// mutasi). Selalu berhasil offline. MANUAL (2.9.35): HANYA mengantre —
  /// TIDAK memicu sync (dulu ada debounce 2 detik yang memanggil
  /// [syncNow]; sudah dimatikan atas perintah user). Perubahan naik ke
  /// Supabase hanya saat pengguna menekan tombol "Sinkronkan".
  Future<void> recordChange(
    String table,
    int rowId,
    String operation,
    Map<String, dynamic> row,
  ) async {
    await DatabaseHelper.instance.enqueueSync(
      table,
      rowId,
      operation,
      jsonEncode(row),
    );
    await _refreshPendingCount();
  }

  /// Dorong antrean lalu tarik perubahan server — SATU-SATUNYA jalan sync
  /// (2.9.35). Hanya dipanggil dari tombol "Sinkronkan" di layar Lainnya.
  /// No-op bila tidak terkonfigurasi / tidak ada sesi / sedang sync.
  Future<void> syncNow() async {
    if (!CloudConfig.isSupabaseConfigured || _syncing) return;
    if (!_initialized) await init();
    if (_status == SyncStatus.disabled || _status == SyncStatus.error) {
      return;
    }
    if (_userId == null) return;
    _syncing = true;
    _setStatus(SyncStatus.syncing);
    try {
      await _pushQueue();
      await _pullChanges();
      await PrefsHelper.setLastSyncAt(DateTime.now().millisecondsSinceEpoch);
      await _refreshPendingCount();
      _setStatus(SyncStatus.synced);
    } catch (e) {
      _lastError = e.toString();
      _setStatus(SyncStatus.error);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _pushQueue() async {
    final entries = await DatabaseHelper.instance.getSyncQueue();
    if (entries.isEmpty) return;
    final doneIds = <int>[];
    for (final e in entries) {
      final table = e['tableName'] as String;
      final operation = e['operation'] as String;
      final rowId = e['rowId'] as int;
      final payload =
          jsonDecode(e['payload'] as String) as Map<String, dynamic>;
      if (!syncTables.contains(table)) {
        doneIds.add(e['id'] as int);
        continue;
      }
      final row = Map<String, dynamic>.from(payload)
        ..['user_id'] = _userId
        ..['updated_at'] = DateTime.now().toIso8601String();
      if (operation == 'delete') {
        if (table == 'profiles') {
          // Profil tidak punya id numerik: hapus berdasarkan nama.
          await _client
              .from(table)
              .delete()
              .eq('name', payload['name'] as String)
              .eq('user_id', _userId!);
        } else {
          await _client
              .from(table)
              .delete()
              .eq('id', rowId)
              .eq('user_id', _userId!);
        }
        // Jejak hapusan untuk pull perangkat lain (hapus dua arah).
        // Idempotent: upsert di (user_id, table_name, row_id, row_key) —
        // bila push diulang (mis. gagal di tengah jalan), tidak ada
        // tombstone ganda. Gagal di sini membuat entri antrean tetap ada
        // dan dicoba lagi pada sync berikutnya.
        final tombstone = buildTombstone(
          table: table,
          rowId: rowId,
          // Profil tidak punya id numerik: kuncinya nama (row_key).
          rowKey: table == 'profiles'
              ? (payload['name'] as String? ?? '')
              : '',
          deletedAtMs: e['createdAt'] as int,
          userId: _userId!,
        );
        if (tombstone != null) {
          await _client.from('sync_deletes').upsert(
                tombstone,
                onConflict: 'user_id,table_name,row_id,row_key',
              );
        }
      } else {
        await _client.from(table).upsert(row);
      }
      doneIds.add(e['id'] as int);
    }
    await DatabaseHelper.instance.deleteSyncEntries(doneIds);
  }

  Future<void> _pullChanges() async {
    final lastSync = await PrefsHelper.getLastSyncAt();
    final since = lastSync == null
        ? DateTime.fromMillisecondsSinceEpoch(0).toIso8601String()
        : DateTime.fromMillisecondsSinceEpoch(lastSync).toIso8601String();
    final db = DatabaseHelper.instance;
    for (final table in syncTables) {
      final rows = await _client
          .from(table)
          .select()
          .eq('user_id', _userId!)
          .gt('updated_at', since);
      for (final row in rows as List) {
        final map = Map<String, dynamic>.from(row as Map)
          ..remove('user_id')
          ..remove('updated_at');
        switch (table) {
          case 'profiles':
            await db.insertProfile(map['name'] as String);
          case 'transactions':
            await db.insertTransaction(AppTransaction.fromMap(map));
          case 'bills':
            await db.insertBill(Bill.fromMap(map));
          case 'debts':
            await db.insertDebt(Debt.fromMap(map));
          case 'bug_reports':
            // Laporan bug hanya naik (push); pull diabaikan agar tidak
            // menimpa laporan lokal dengan id AUTOINCREMENT yang berbeda.
            break;
        }
      }
    }
    // Hapusan dari perangkat lain: terapkan tombstone (hapus dua arah).
    await _pullDeletes(since);
  }

  /// Tarik tombstone hapusan sejak [since] (ISO-8601) dan hapus baris lokal
  /// yang memang dihapus di Supabase. TIDAK PERNAH menghapus tanpa bukti:
  /// hanya baris yang cocok dengan satu tombstone (tabel + id) DAN dibuat
  /// sebelum hapusan yang dihapus. Tombstone untuk tabel yang tidak memakai
  /// tombstone (bug_reports, wallets) diabaikan. Untuk profiles, kuncinya
  /// adalah `row_key` (nama) dan penjaganya adalah `updated_at` baris
  /// server (lihat [_shouldApplyProfileTombstone]).
  Future<void> _pullDeletes(String since) async {
    final tombstones = await _client
        .from('sync_deletes')
        .select()
        .eq('user_id', _userId!)
        .gt('deleted_at', since);
    final db = DatabaseHelper.instance;
    for (final t in tombstones as List) {
      final map = Map<String, dynamic>.from(t as Map);
      final table = map['table_name'] as String? ?? '';
      if (!tombstoneTables.contains(table)) continue;
      final rowId = (map['row_id'] as num?)?.toInt();
      final deletedAt = map['deleted_at'] as String?;
      if (rowId == null || deletedAt == null) continue;
      final deletedAtMs =
          DateTime.parse(deletedAt).millisecondsSinceEpoch;
      if (table == 'profiles') {
        // Profil tidak punya id numerik: kunci = nama di row_key.
        final name = map['row_key'] as String? ?? '';
        if (name.isEmpty) continue;
        if (!await _shouldApplyProfileTombstone(
          name: name,
          deletedAtMs: deletedAtMs,
        )) {
          continue;
        }
        // Baris anak (transaksi/tagihan/utang) dihapus oleh tombstone-nya
        // masing-masing yang tiba dalam pull yang sama; log + laporan bug
        // profil ikut dibersihkan lokal oleh deleteProfile.
        await db.deleteProfile(name);
        continue;
      }
      if (!shouldApplyTombstone(rowId: rowId, deletedAtMs: deletedAtMs)) {
        continue;
      }
      switch (table) {
        case 'transactions':
          await db.deleteTransactionIfCreatedBefore(rowId, deletedAtMs);
        case 'bills':
          await db.deleteBillIfCreatedBefore(rowId, deletedAtMs);
        case 'debts':
          await db.deleteDebtIfCreatedBefore(rowId, deletedAtMs);
      }
    }
  }

  /// Penjaga anti-false-delete untuk tombstone profil (2.9.35).
  ///
  /// Profil lokal tidak punya waktu pembuatan, jadi id tidak bisa dipakai
  /// sebagai penjaga seperti tabel lain. Yang dibandingkan adalah baris
  /// profil DI SERVER: bila baris itu masih ada DAN `updated_at`-nya lebih
  /// baru dari waktu hapusan, berarti profil dibuat ulang (nama sama) di
  /// perangkat lain SESUDAH dihapus — tombstone JANGAN diterapkan.
  /// Bila baris server sudah tidak ada (atau lebih lama dari hapusan),
  /// hapusan berlaku dan profil lokal boleh dihapus.
  /// Gagal memeriksa server (offline/error) = JANGAN hapus (fail safe:
  /// lebih baik profil tertinggal daripada profil baru ikut terhapus).
  Future<bool> _shouldApplyProfileTombstone({
    required String name,
    required int deletedAtMs,
  }) async {
    try {
      final row = await _client
          .from('profiles')
          .select('updated_at')
          .eq('name', name)
          .eq('user_id', _userId!)
          .maybeSingle();
      if (row == null) return true;
      final updatedAt = DateTime.tryParse(
        (row as Map)['updated_at'] as String? ?? '',
      );
      if (updatedAt == null) return true;
      return updatedAt.millisecondsSinceEpoch <= deletedAtMs;
    } catch (_) {
      return false;
    }
  }
}
