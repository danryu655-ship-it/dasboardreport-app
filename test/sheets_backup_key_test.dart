// Kunci bersama backup Sheets (2.9.52): payload hanya membawa 'kunci'
// bila pengguna mengisinya; kosong = field tidak dikirim (masa transisi).
import 'package:dasboardreport/sync/sheets_backup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> payload(String kunci) => SheetsBackup.buildPayload(
        kunci: kunci,
        profile: 'Dan',
        profiles: const ['Dan'],
        transactions: const [],
        bills: const [],
        debts: const [],
        logs: const [],
      );

  test('kunci terisi ikut terkirim', () {
    expect(payload('kunci-rahasia-contoh')['kunci'], 'kunci-rahasia-contoh');
  });

  test('kunci kosong tidak dikirim', () {
    expect(payload('').containsKey('kunci'), isFalse);
    expect(payload('   ').containsKey('kunci'), isFalse);
  });
}
