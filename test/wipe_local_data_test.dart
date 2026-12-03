// Hapus Data lokal (2.9.35): semua baris SQLite + preferensi terkait data
// dibersihkan, TANPA tombstone ke Supabase dan TANPA backup Sheet.
// Yang TIDAK diuji di sini (butuh Supabase live): sign-out sesi anonim
// setelah wipe — diuji manual (status sync kembali disabled, sync
// berikutnya mendapat user_id anonim baru).
import 'dart:io';

import 'package:dasboardreport/app_state.dart';
import 'package:dasboardreport/db.dart';
import 'package:dasboardreport/models.dart';
import 'package:dasboardreport/prefs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late final Directory testDbDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('id_ID');
    testDbDir = await Directory.systemTemp.createTemp(
      'dasboardreport_wipe_local_data_test_',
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
    for (final t in [
      'transactions',
      'bills',
      'debts',
      'profiles',
      'activity_logs',
      'bug_reports',
      'sync_queue',
    ]) {
      await db.delete(t);
    }
  });

  Future<void> seedData() async {
    final db = DatabaseHelper.instance;
    await db.insertProfile('A');
    await db.insertProfile('B');
    await db.insertTransaction(
      AppTransaction(
        id: 1001,
        profile: 'A',
        jenis: 'pengeluaran',
        tanggal: '2026-11-01',
        kategori: 'Lainnya',
        metodePembayaran: 'Cash',
        keterangan: 'trx',
        nominal: 1000,
      ),
    );
    await db.insertBill(
      Bill(id: 2001, profile: 'A', nama: 'Listrik', nominal: 5000, tanggal: '2026-11-05'),
    );
    await db.insertDebt(
      Debt(
        id: 3001,
        profile: 'B',
        creatorName: 'B',
        partnerName: 'Pihak',
        jenis: 'piutang',
        tipeTempo: 'tanpa_tempo',
        tanggal: '2026-11-01',
        nominal: 2000,
        keterangan: '',
        status: 'belum',
        syncCode: '',
      ),
    );
    await db.insertLog(
      ActivityLog(profile: 'A', waktu: '1 Des 2026', deskripsi: 'log'),
    );
    await db.insertBugReport(
      BugReport(
        profile: 'A',
        fitur: 'Ekspor',
        severity: 'rendah',
        judul: 'bug',
        deskripsi: 'desc',
        waktu: '1 Des 2026',
        createdAt: 1000,
      ),
    );
    await db.enqueueSync('transactions', 1001, 'upsert', '{"id":1001}');
  }

  Future<int> rowCount(String table) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return (rows.first['c'] as int?) ?? 0;
  }

  group('DatabaseHelper.wipeAllData', () {
    test('semua tabel lokal dikosongkan, termasuk antrean sync', () async {
      await seedData();
      expect(await rowCount('transactions'), 1);
      expect(await rowCount('sync_queue'), 1);
      await DatabaseHelper.instance.wipeAllData();
      for (final t in [
        'transactions',
        'bills',
        'debts',
        'profiles',
        'activity_logs',
        'bug_reports',
        'sync_queue',
      ]) {
        expect(await rowCount(t), 0, reason: 'tabel $t tidak kosong');
      }
    });
  });

  group('PrefsHelper.clearDataPreferences', () {
    test('profil aktif, waktu sync & PIN dihapus; bahasa/tema dipertahankan',
        () async {
      await PrefsHelper.setActiveProfile('A');
      await PrefsHelper.setLastSyncAt(12345);
      await PrefsHelper.setPin('A', '1234');
      await PrefsHelper.setPin('B', '5678');
      await PrefsHelper.setLang('en');
      await PrefsHelper.setThemeMode('dark');
      await PrefsHelper.setAccentIndex(2);
      await PrefsHelper.clearDataPreferences();
      expect(await PrefsHelper.getActiveProfile(), isNull);
      expect(await PrefsHelper.getLastSyncAt(), isNull);
      expect(await PrefsHelper.getPin('A'), isNull);
      expect(await PrefsHelper.getPin('B'), isNull);
      expect(await PrefsHelper.getLang(), 'en');
      expect(await PrefsHelper.getThemeMode(), 'dark');
      expect(await PrefsHelper.getAccentIndex(), 2);
    });
  });

  group('AppState.wipeLocalData', () {
    test('state + DB + prefs bersih; TIDAK ada tombstone yang dikirim',
        () async {
      final state = AppState();
      await state.init();
      await state.createProfile('A');
      await state.createProfile('B');
      await state.addTransaction(
        AppTransaction(
          id: 1001,
          profile: 'B',
          jenis: 'pengeluaran',
          tanggal: '2026-11-01',
          kategori: 'Lainnya',
          metodePembayaran: 'Cash',
          keterangan: 'trx',
          nominal: 1000,
        ),
      );
      await PrefsHelper.setPin('A', '1234');
      await PrefsHelper.setLastSyncAt(9999);
      // Sebelum wipe: ada data + antrean berisi upsert (bukan delete).
      expect(state.profiles.length, 2);
      expect(await DatabaseHelper.instance.syncQueueCount(), greaterThan(0));

      await state.wipeLocalData();

      expect(state.profiles, isEmpty);
      expect(state.activeProfile, isNull);
      expect(state.transactions, isEmpty);
      expect(state.bills, isEmpty);
      expect(state.debts, isEmpty);
      expect(state.logs, isEmpty);
      expect(state.isLocked, isFalse);
      for (final t in [
        'transactions',
        'bills',
        'debts',
        'profiles',
        'activity_logs',
        'bug_reports',
      ]) {
        expect(await rowCount(t), 0, reason: 'tabel $t tidak kosong');
      }
      // Antrean sync KOSONG — tidak ada entri 'delete' (tombstone) yang
      // dibuat untuk wipe ini, dan tidak ada upsert lama yang tertinggal.
      expect(await DatabaseHelper.instance.syncQueueCount(), 0);
      expect(await PrefsHelper.getActiveProfile(), isNull);
      expect(await PrefsHelper.getLastSyncAt(), isNull);
      expect(await PrefsHelper.getPin('A'), isNull);
    });
  });

  group('string Hapus Data ada di id dan en', () {
    test('semua kunci baru terisi (tanpa fallback ke kunci mentah)', () {
      const keys = [
        'wipe_data',
        'wipe_data_title',
        'wipe_data_warning',
        'wipe_data_sheets_warning',
        'wipe_data_confirm',
        'wipe_data_success',
      ];
      for (final locale in ['id', 'en']) {
        final state = AppState()..lang = locale;
        for (final key in keys) {
          final value = state.t(key);
          expect(value, isNot(key), reason: '$locale.$key hilang');
          expect(value.trim(), isNotEmpty, reason: '$locale.$key kosong');
        }
      }
      // Dialog harus tegas menyebut Supabase + Sheet tidak ikut terhapus.
      final warning = AppState().t('wipe_data_warning');
      expect(warning, contains('Supabase'));
      expect(warning, contains('Sheet'));
    });
  });
}
