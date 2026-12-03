import 'dart:io';

import 'package:dasboardreport/services/export_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regresi laporan user 2026-12-01: export "tidak ada hasil" karena file
/// hanya ada di folder privat aplikasi dan hanya bisa keluar lewat share
/// sheet. Sejak perbaikan ini file juga disalin ke folder Download.
void main() {
  test('copyToDownloads menyalin file dan mengembalikan path tujuan', () async {
    final tmp = await Directory.systemTemp.createTemp('export-download-');
    final sourceDir = await Directory('${tmp.path}/src').create();
    final destDir = await Directory('${tmp.path}/Download').create();
    final source = File('${sourceDir.path}/laporan-2026-12-01.csv');
    await source.writeAsString('Tanggal,Keterangan\n"2026-10-18","Tes"\n');
    final dest = await ExportService.copyToDownloads(
      source,
      downloadsDirOverride: destDir,
    );
    expect(dest, '${destDir.path}/laporan-2026-12-01.csv');
    expect(await File(dest!).readAsString(), contains('Tes'));
    await tmp.delete(recursive: true);
  });

  test('copyToDownloads mengembalikan null bila sumber tidak ada', () async {
    final tmp = await Directory.systemTemp.createTemp('export-download-');
    final destDir = await Directory('${tmp.path}/Download').create();
    final missing = File('${tmp.path}/tidak-ada.csv');
    final dest = await ExportService.copyToDownloads(
      missing,
      downloadsDirOverride: destDir,
    );
    expect(dest, isNull);
    await tmp.delete(recursive: true);
  });
}
