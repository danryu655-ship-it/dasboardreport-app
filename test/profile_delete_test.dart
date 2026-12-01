// Hapus profil (2.9.35): profil + semua datanya terhapus, tiap baris
// mendapat tombstone 'delete' sendiri di antrean sync, profil aktif pindah
// otomatis ke profil lain, satu-satunya profil tidak bisa dihapus.
// Yang TIDAK diuji di sini (butuh Supabase live): push tombstone profil ke
// server + pull tombstone profil di perangkat lain.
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
      'dasboardreport_profile_delete_test_',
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

  AppTransaction trx(int id, String profile) => AppTransaction(
    id: id,
    profile: profile,
    jenis: 'pengeluaran',
    tanggal: '2026-11-01',
    kategori: 'Lainnya',
    metodePembayaran: 'Cash',
    keterangan: 'trx $id',
    nominal: 1000,
  );

  Bill bill(int id, String profile) => Bill(
    id: id,
    profile: profile,
    nama: 'Tagihan $id',
    nominal: 5000,
    tanggal: '2026-11-05',
  );

  Debt debt(int id, String profile) => Debt(
    id: id,
    profile: profile,
    creatorName: profile,
    partnerName: 'Pihak $id',
    jenis: 'piutang',
    tipeTempo: 'tanpa_tempo',
    tanggal: '2026-11-01',
    nominal: 2000,
    keterangan: '',
    status: 'belum',
    syncCode: '',
  );

  /// Dua profil: A (2 trx + 1 tagihan + 1 utang), B (1 trx). Aktif: B.
  Future<AppState> twoProfileState() async {
    final state = AppState();
    await state.init();
    await state.createProfile('A');
    await state.createProfile('B');
    final db = DatabaseHelper.instance;
    await db.insertTransaction(trx(1001, 'A'));
    await db.insertTransaction(trx(1002, 'A'));
    await db.insertBill(bill(2001, 'A'));
    await db.insertDebt(debt(3001, 'A'));
    await db.insertTransaction(trx(1003, 'B'));
    return state;
  }

  group('AppState.deleteProfile', () {
    test('hapus profil non-aktif: profil + datanya hilang, profil lain utuh',
        () async {
      final state = await twoProfileState();
      expect(state.activeProfile, 'B');
      final result = await state.deleteProfile('A');
      expect(result, DeleteProfileResult.deleted);
      expect(state.profiles, ['B']);
      final db = DatabaseHelper.instance;
      expect(await db.getTransactions('A'), isEmpty);
      expect(await db.getBills('A'), isEmpty);
      expect(await db.getDebts('A'), isEmpty);
      expect(await db.getProfiles(), ['B']);
      // Data profil lain tidak tersentuh (lokal maupun state).
      expect((await db.getTransactions('B')).map((t) => t.id), [1003]);
      expect(state.transactions.map((t) => t.id), [1003]);
    });

    test('hapus profil: tiap baris + profil masuk antrean sync (delete)',
        () async {
      final state = await twoProfileState();
      await state.deleteProfile('A');
      final queue = await DatabaseHelper.instance.getSyncQueue();
      final deletes = queue.where((e) => e['operation'] == 'delete').toList();
      final byTable = <String, List<int>>{};
      for (final e in deletes) {
        (byTable[e['tableName'] as String] ??= []).add(e['rowId'] as int);
      }
      expect(byTable['transactions'], unorderedEquals([1001, 1002]));
      expect(byTable['bills'], [2001]);
      expect(byTable['debts'], [3001]);
      // Profil: rowId 0, payload membawa nama (kunci profil).
      expect(byTable['profiles'], [0]);
      final profileDelete = deletes.firstWhere(
        (e) => e['tableName'] == 'profiles',
      );
      expect(profileDelete['payload'] as String, contains('"name":"A"'));
    });

    test('hapus profil aktif: aktif pindah otomatis ke profil lain',
        () async {
      final state = await twoProfileState();
      expect(state.activeProfile, 'B');
      final result = await state.deleteProfile('B');
      expect(result, DeleteProfileResult.deleted);
      expect(state.profiles, ['A']);
      expect(state.activeProfile, 'A');
      expect(
        await PrefsHelper.getActiveProfile(),
        'A',
      ); // tersimpan di prefs
      final db = DatabaseHelper.instance;
      expect(await db.getTransactions('B'), isEmpty);
      // State kini memuat data profil baru (A).
      expect(
        state.transactions.map((t) => t.id).toSet(),
        {1001, 1002},
      );
    });

    test('satu-satunya profil tidak bisa dihapus', () async {
      final state = AppState();
      await state.init();
      await state.createProfile('Solo');
      final db = DatabaseHelper.instance;
      await db.insertTransaction(trx(1001, 'Solo'));
      final result = await state.deleteProfile('Solo');
      expect(result, DeleteProfileResult.onlyProfile);
      expect(state.profiles, ['Solo']);
      expect(state.activeProfile, 'Solo');
      expect((await db.getTransactions('Solo')).length, 1);
      final queue = await db.getSyncQueue();
      expect(
        queue.where(
          (e) =>
              e['operation'] == 'delete' && e['tableName'] == 'profiles',
        ),
        isEmpty,
      );
    });

    test('profil tidak ada -> notFound', () async {
      final state = await twoProfileState();
      expect(
        await state.deleteProfile('TidakAda'),
        DeleteProfileResult.notFound,
      );
      expect(state.profiles, ['A', 'B']);
    });

    test('log "Profil dihapus" tercatat di profil aktif', () async {
      final state = await twoProfileState();
      await state.deleteProfile('A');
      expect(
        state.logs.any((l) => l.deskripsi.contains('Profil "A" dihapus')),
        isTrue,
      );
    });

    test('PIN profil yang dihapus ikut dibersihkan', () async {
      final state = await twoProfileState();
      await PrefsHelper.setPin('A', '1234');
      await state.deleteProfile('A');
      expect(await PrefsHelper.getPin('A'), isNull);
    });

    test('profileDataCounts menghitung per profil', () async {
      final state = await twoProfileState();
      final a = await state.profileDataCounts('A');
      expect((a.transactions, a.bills, a.debts), (2, 1, 1));
      final b = await state.profileDataCounts('B');
      expect((b.transactions, b.bills, b.debts), (1, 0, 0));
    });
  });

  group('DatabaseHelper.getAll* (payload Sheets semua profil)', () {
    test('getAllTransactions/Bills/Debts/Logs memuat semua profil', () async {
      await twoProfileState();
      final db = DatabaseHelper.instance;
      await db.insertLog(
        ActivityLog(profile: 'A', waktu: '1 Des 2026', deskripsi: 'log A'),
      );
      await db.insertLog(
        ActivityLog(profile: 'B', waktu: '1 Des 2026', deskripsi: 'log B'),
      );
      expect(
        (await db.getAllTransactions()).map((t) => t.id).toSet(),
        {1001, 1002, 1003},
      );
      expect((await db.getAllBills()).map((b) => b.id), [2001]);
      expect((await db.getAllDebts()).map((d) => d.id), [3001]);
      expect(
        (await db.getAllLogs()).map((l) => l.deskripsi).toSet(),
        containsAll(['log A', 'log B']),
      );
    });
  });

  group('string hapus profil ada di id dan en', () {
    test('semua kunci baru terisi (tanpa fallback ke kunci mentah)', () {
      const keys = [
        'profile_deleted',
        'profile_delete_title',
        'profile_delete_warning',
        'profile_delete_n_trx',
        'profile_delete_n_bills',
        'profile_delete_n_debts',
        'profile_delete_no_data',
        'profile_delete_active_note',
        'profile_delete_only',
        'profile_delete_success',
      ];
      for (final locale in ['id', 'en']) {
        final state = AppState()..lang = locale;
        for (final key in keys) {
          final value = state.t(key, {
            'name': 'X',
            'details': '1 transaksi',
            'n': '1',
          });
          expect(value, isNot(key), reason: '$locale.$key hilang');
          expect(value.trim(), isNotEmpty, reason: '$locale.$key kosong');
        }
      }
    });
  });
}
