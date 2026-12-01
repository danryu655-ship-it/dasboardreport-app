// Sinkronisasi cloud MANUAL (2.9.35): tidak ada push/pull otomatis.
// recordChange hanya mengantre, init hanya menyiapkan sesi — sync hanya
// jalan lewat syncNow() dari tombol "Sinkronkan".
// Yang TIDAK diuji di sini (butuh Supabase live): round-trip push/pull
// lewat tombol — diverifikasi manual.
import 'dart:io';

import 'package:dasboardreport/app_state.dart';
import 'package:dasboardreport/db.dart';
import 'package:dasboardreport/prefs.dart';
import 'package:dasboardreport/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late final Directory testDbDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDbDir = await Directory.systemTemp.createTemp(
      'dasboardreport_manual_sync_test_',
    );
    DatabaseHelper.testDatabasePath = '${testDbDir.path}/test.db';
  });

  tearDownAll(() async {
    DatabaseHelper.testDatabasePath = null;
    try {
      await testDbDir.delete(recursive: true);
    } catch (_) {}
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final db = await DatabaseHelper.instance.database;
    await db.delete('sync_queue');
  });

  group('sync manual (2.9.35)', () {
    test('recordChange hanya mengantre, tidak memicu sync otomatis',
        () async {
      final service = SyncService.instance;
      await service.init();
      expect(service.status, SyncStatus.disabled);
      expect(service.lastSyncAtMs, isNull);
      await service.recordChange('transactions', 1001, 'upsert', {'id': 1001});
      // Antrean bertambah, tapi status tetap disabled dan tidak ada waktu
      // sync terakhir — tidak ada push otomatis yang terjadi.
      expect(service.pendingCount, 1);
      expect(service.status, SyncStatus.disabled);
      expect(service.lastSyncAtMs, isNull);
      expect(await DatabaseHelper.instance.syncQueueCount(), 1);
    });

    test('init saat buka aplikasi tidak melakukan sync otomatis', () async {
      final service = SyncService.instance;
      await service.init();
      expect(service.status, SyncStatus.disabled);
      expect(service.lastSyncAtMs, isNull);
      expect(await PrefsHelper.getLastSyncAt(), isNull);
    });

    test('lastSyncAtMs mengikuti waktu sync terakhir yang tersimpan',
        () async {
      final service = SyncService.instance;
      await service.init();
      await PrefsHelper.setLastSyncAt(1700000000000);
      // _refreshPendingCount (dipanggil recordChange) memuat ulang waktu
      // sync terakhir untuk ditampilkan di UI ("Terakhir disinkronkan").
      await service.recordChange('transactions', 1001, 'upsert', {'id': 1001});
      expect(service.lastSyncAtMs, 1700000000000);
    });

    test('syncNow manual tetap no-op tanpa konfigurasi (tidak melempar)',
        () async {
      final service = SyncService.instance;
      await service.init();
      await service.syncNow();
      expect(service.status, SyncStatus.disabled);
    });
  });

  group('string sinkronisasi manual ada di id dan en', () {
    test('kunci baru terisi; status menunggu menyebut belum disinkronkan',
        () {
      const keys = ['sync_now', 'sync_last', 'sync_pending'];
      for (final locale in ['id', 'en']) {
        final state = AppState()..lang = locale;
        for (final key in keys) {
          final value = state.t(key, {'n': '3', 'time': '1 Des 2026, 10.00'});
          expect(value, isNot(key), reason: '$locale.$key hilang');
          expect(value.trim(), isNotEmpty, reason: '$locale.$key kosong');
        }
      }
      expect(AppState().t('sync_pending', {'n': '3'}), contains('belum disinkronkan'));
    });
  });
}
