/**
 * DasboardReport — Apps Script backup Google Sheets (SINKRONISASI HAPUSAN).
 *
 * TEMPEL di Extensions → Apps Script spreadsheet "Backup DasboardReport"
 * (ID 1Y2heyVU5LCaSGrv_QXWZxNHa7X2gcov4RpHDYfBQWsg), lalu Deploy sebagai
 * Web App (Execute as: Me). JANGAN deploy dari file ini langsung dan
 * JANGAN buat spreadsheet baru — Sheet-nya sudah ada.
 *
 * Menerima POST JSON dari aplikasi (lihat docs/sheets-backup-schema.md):
 * { type: 'backup', kunci, profile, exportedAt, tabs: { Profil, Transaksi,
 *   Tagihan, 'Utang Piutang', 'Log Aktivitas' } }
 *
 * KEAMANAN (2.9.52): isi Script Property KUNCI_BACKUP (Project Settings
 * → Script Properties) dengan kunci acak panjang, dan isi kunci yang
 * sama di kolom Kunci Backup layar Ekspor aplikasi. Backup tanpa kunci
 * yang cocok ditolak. JANGAN tulis nilai kunci di file ini.
 *
 * PERINGATAN — SINKRONISASI HAPUSAN (sejak 2.9.35, menggantikan ARSIP
 * 2026-11-06): skrip ini MENGHAPUS baris yang kuncinya tidak ada lagi di
 * payload. Data yang dihapus di aplikasi akan HILANG PERMANEN dari Sheet
 * pada backup berikutnya — arsip lama TIDAK kembali. Sebelum men-deploy
 * skrip ini, pastikan tidak ada baris di Sheet yang masih dibutuhkan
 * tapi sudah tidak ada di aplikasi (unduh/salin dulu bila perlu).
 * Skrip ARSIP lama tidak menghapus apa pun; fitur hapus ini baru jalan
 * setelah skrip BARU ini di-deploy (Deploy → New deployment → Web app,
 * salin URL /exec baru bila berubah, lalu rebuild APK dengan URL itu).
 *
 * Per tab: baris yang kuncinya ada di payload diperbarui di tempat, baris
 * baru ditambahkan di akhir, baris lama yang kuncinya tidak ada di payload
 * DIHAPUS. Kunci pencocokan: 'nama' untuk Profil (id Profil hanya nomor
 * urut yang bisa dipakai ulang), 'id' untuk tab lain.
 * HANYA tab yang dikirim dalam payload yang diproses — tab yang tidak ada
 * di payload TIDAK DISENTUH sama sekali (jangan sampai backup sebagian
 * menghapus tab lain).
 * Header baris 1 ditulis ulang (isinya sama dengan skema) dan tetap
 * dibekukan.
 */

const TAB_COLUMNS = {
  Profil: ['id', 'nama', 'dibuat_pada'],
  Transaksi: ['id', 'profil', 'tanggal', 'jenis', 'kategori', 'jumlah_rp',
    'keterangan', 'dibuat_pada'],
  Tagihan: ['id', 'profil', 'nama', 'jumlah_rp', 'jatuh_tempo', 'status',
    'dibayar_pada'],
  'Utang Piutang': ['id', 'profil', 'jenis', 'pihak', 'jumlah_total_rp',
    'sisa_rp', 'cicilan_rp', 'status'],
  'Log Aktivitas': ['id', 'profil', 'waktu', 'aksi', 'detail'],
};

/** Kolom kunci tiap tab (lihat penjelasan di atas). */
const KEY_COLUMN = {
  Profil: 'nama',
  Transaksi: 'id',
  Tagihan: 'id',
  'Utang Piutang': 'id',
  'Log Aktivitas': 'id',
};

function doPost(e) {
  try {
    const body = JSON.parse(e.postData.contents);
    if (body.type !== 'backup' || !body.tabs) {
      return jsonOut({ ok: false, error: 'payload bukan backup' });
    }
    // KUNCI BERSAMA (2.9.52): bila Script Property KUNCI_BACKUP terisi,
    // backup hanya diterima bila payload membawa 'kunci' yang sama persis.
    // Tanpa ini siapa pun yang tahu URL Web App bisa menimpa/menghapus
    // backup. Selama KUNCI_BACKUP belum diisi (masa transisi), backup
    // masih diterima — SEGERA isi sesudah aplikasi 2.9.52 terpasang dan
    // kolom Kunci Backup di layar Ekspor terisi kunci yang sama.
    const kunciWajib = PropertiesService.getScriptProperties()
      .getProperty('KUNCI_BACKUP');
    if (kunciWajib && String(body.kunci || '') !== kunciWajib) {
      Utilities.sleep(2000); // perlambat tebakan kunci
      return jsonOut({ ok: false, error: 'kunci backup salah/kosong' });
    }
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const written = {};
    for (const tabName of Object.keys(TAB_COLUMNS)) {
      // Tab yang tidak dikirim dalam payload: JANGAN disentuh — jangan
      // sampai backup yang hanya memuat sebagian tab menghapus tab lain.
      if (!Object.prototype.hasOwnProperty.call(body.tabs, tabName)) {
        continue;
      }
      const rows = body.tabs[tabName] || [];
      const cols = TAB_COLUMNS[tabName];
      let sheet = ss.getSheetByName(tabName);
      if (!sheet) sheet = ss.insertSheet(tabName);
      written[tabName] = syncTab(sheet, cols, rows);
    }
    return jsonOut({ ok: true, written: written, exportedAt: body.exportedAt || '' });
  } catch (err) {
    return jsonOut({ ok: false, error: String(err) });
  }
}

/**
 * Sinkronkan isi tab dengan baris payload: perbarui yang cocok, tambah
 * yang baru, HAPUS yang kuncinya tidak ada di payload (sejak 2.9.35).
 * Mengembalikan { kept, updated, added, deleted }:
 * - kept: baris lama yang dipertahankan (termasuk yang diperbarui),
 * - updated: baris lama yang nilainya diganti dari payload,
 * - added: baris baru yang ditambahkan di akhir,
 * - deleted: baris lama yang dihapus karena tidak ada di payload.
 * Algoritma ini dicerminkan di aplikasi (SheetsBackup.mergeSyncRows,
 * lib/sync/sheets_backup.dart) dan diuji di test/sync_delete_test.dart.
 * Syarat: payload harus memuat SEMUA baris yang masih ada untuk tab ini
 * (semua profil) — aplikasi 2.9.35+ sudah mengirim begitu.
 */
function syncTab(sheet, cols, rows) {
  const keyCol = KEY_COLUMN[sheet.getName()] || 'id';
  const keyIdx = cols.indexOf(keyCol);
  const lastRow = sheet.getLastRow();
  const existing = lastRow > 1
    ? sheet.getRange(2, 1, lastRow - 1, cols.length).getValues()
    : [];
  const incomingKeys = new Set(
    rows.map(function (row) {
      const v = row[keyCol] === undefined || row[keyCol] === null
        ? '' : row[keyCol];
      return String(v);
    })
  );
  // Baris lama yang kuncinya tidak ada di payload: dihapus.
  const kept = existing.filter(function (r) {
    return incomingKeys.has(String(r[keyIdx]));
  });
  const deleted = existing.length - kept.length;
  const indexByKey = new Map();
  kept.forEach(function (r, i) {
    indexByKey.set(String(r[keyIdx]), i);
  });
  let updated = 0;
  let added = 0;
  for (const row of rows) {
    const values = cols.map(function (c) {
      return row[c] === undefined || row[c] === null ? '' : row[c];
    });
    const key = String(values[keyIdx]);
    if (indexByKey.has(key)) {
      kept[indexByKey.get(key)] = values;
      updated++;
    } else {
      indexByKey.set(key, kept.length);
      kept.push(values);
      added++;
    }
  }
  // Tulis header + seluruh baris hasil sinkronisasi.
  const all = [cols].concat(kept);
  sheet.getRange(1, 1, all.length, cols.length).setValues(all);
  sheet.getRange(1, 1, 1, cols.length).setFontWeight('bold');
  sheet.setFrozenRows(1);
  return { kept: kept.length, updated: updated, added: added, deleted: deleted };
}

function jsonOut(obj) {
  return ContentService
    .createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}
