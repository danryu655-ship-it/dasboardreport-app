import 'dart:convert';
import 'dart:io';

import 'package:dasboardreport/sync/sheets_backup.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regresi laporan user 2026-11-07 ("HTTP 302") + 2026-12-01 ("HTTP 405").
/// Google Apps Script membalas POST ke URL /exec dengan 302 menuju
/// script.googleusercontent.com/macros/echo?... Endpoint itu HANYA
/// mengizinkan GET (allow: HEAD, GET) — POST ulang ke sana dibalas 405.
/// Jadi redirect 301/302/303 WAJIB diikuti GET (POST pertama ke /exec
/// sudah menjalankan doPost), hanya 307/308 yang mempertahankan POST.
void main() {
  group('SheetsBackup.postJson (redirect Apps Script)', () {
    late HttpServer server;
    late Uri base;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      base = Uri.parse('http://127.0.0.1:${server.port}');
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test('302 ke URL baru: redirect diikuti GET (POST ulang = HTTP 405)', () async {
      String? echoBody;
      String? echoMethod;
      String? firstMethod;
      String? firstBody;
      server.listen((req) async {
        if (req.uri.path == '/exec') {
          firstMethod = req.method;
          firstBody = await utf8.decodeStream(req);
          req.response.statusCode = 302;
          req.response.headers.set('location', '/echo');
          await req.response.close();
        } else if (req.uri.path == '/echo') {
          echoMethod = req.method;
          echoBody = await utf8.decodeStream(req);
          req.response.statusCode = 200;
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode({'ok': true}));
          await req.response.close();
        } else {
          req.response.statusCode = 404;
          await req.response.close();
        }
      });
      final sent = jsonEncode({'type': 'backup', 'tabs': {}});
      final res =
          await SheetsBackup.postJson(base.replace(path: '/exec'), sent);
      expect(res.statusCode, 200);
      // POST pertama membawa payload ke /exec; redirect diambil dengan GET.
      expect(firstMethod, 'POST');
      expect(firstBody, sent);
      expect(echoMethod, 'GET');
      expect(echoBody, isEmpty);
      expect(jsonDecode(res.body)['ok'], isTrue);
    });

    test('307 mempertahankan POST + body', () async {
      String? echoMethod;
      String? echoBody;
      server.listen((req) async {
        if (req.uri.path == '/exec') {
          req.response.statusCode = 307;
          req.response.headers.set('location', '/echo');
          await req.response.close();
        } else if (req.uri.path == '/echo') {
          echoMethod = req.method;
          echoBody = await utf8.decodeStream(req);
          req.response.statusCode = 200;
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode({'ok': true}));
          await req.response.close();
        } else {
          req.response.statusCode = 404;
          await req.response.close();
        }
      });
      final sent = jsonEncode({'type': 'backup', 'tabs': {}});
      final res =
          await SheetsBackup.postJson(base.replace(path: '/exec'), sent);
      expect(res.statusCode, 200);
      expect(echoMethod, 'POST');
      expect(echoBody, sent);
    });

    test('backup() gagal jelas dengan HTTP 405 (tanpa prefix ganda)',
        () async {
      server.listen((req) async {
        req.response.statusCode = 405;
        await req.response.close();
      });
      final result = await SheetsBackup.backup(
        {'type': 'backup', 'tabs': {}},
        urlOverride: base.replace(path: '/exec'),
      );
      expect(result.ok, isFalse);
      expect(result.message, contains('HTTP 405'));
      expect(result.message, isNot(contains('Gagal mengirim backup: Gagal')));
    });

    test('backup() sukses bila script menjawab {"ok":true} setelah redirect',
        () async {
      server.listen((req) async {
        if (req.uri.path == '/exec') {
          req.response.statusCode = 302;
          req.response.headers.set('location', '/echo');
          await req.response.close();
        } else {
          await utf8.decodeStream(req);
          req.response.statusCode = 200;
          req.response.headers.contentType = ContentType.json;
          req.response.write(jsonEncode({'ok': true, 'written': {}}));
          await req.response.close();
        }
      });
      final result = await SheetsBackup.backup(
        {'type': 'backup', 'tabs': {}},
        urlOverride: base.replace(path: '/exec'),
      );
      expect(result.ok, isTrue);
    });

    test('backup() gagal dengan jelas bila script menjawab HTML (halaman login)',
        () async {
      server.listen((req) async {
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.html;
        req.response.write('<html><body>Sign in</body></html>');
        await req.response.close();
      });
      final result = await SheetsBackup.backup(
        {'type': 'backup', 'tabs': {}},
        urlOverride: base.replace(path: '/exec'),
      );
      expect(result.ok, isFalse);
      expect(result.message, contains('JSON'));
    });

    test('redirect berantai berhenti setelah batas dan melapor HTTP 302',
        () async {
      server.listen((req) async {
        req.response.statusCode = 302;
        req.response.headers.set('location', '/exec');
        await req.response.close();
      });
      final res = await SheetsBackup.postJson(
        base.replace(path: '/exec'),
        '{}',
        maxRedirects: 2,
      );
      expect(res.statusCode, 302);
    });
  });
}
