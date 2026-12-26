# Update APK Aman — DasboardReport

> Status: 2026-12-01 ~15:04 WIB. **KEPUTUSAN BERUBAH — user menyetujui
> (1 Des 20:53 WIB) lanjut ke keystore release BARU + rilis stabil
> 2.9.33.** Peringatan lama "JANGAN buat keystore baru" sudah KEDALUWARSA
> dan diganti bagian "Rilis stabil 2.9.33" di akhir dokumen. Keystore lama
> tetap hilang (vonis di bawah masih berlaku), jadi migrasi satu kali
> (uninstall + import CSV, lihat `docs/MIGRASI_SATU_KALI.md`) tetap
> diperlukan untuk update pertama ini — tapi setelah itu update
> berikutnya tinggal menimpa.

## Fakta yang sudah dicatat

- APK terpasang di HP user: **DasboardReport v2.9.32** (footer).
- Status di layar yang sama: **"Sinkronisasi Cloud: Tersinkron"** — data sudah
  naik ke Supabase. Kabar baik, tapi baca peringatan di bawah: tersinkron
  TIDAK SAMA DENGAN bisa kembali otomatis setelah install ulang.
- Versi kode sekarang: `2.9.33+2` (pubspec). `versionCode` 2 — wajib lebih
  besar dari 1, karena semua APK lama punya `versionCode` 1.

## Investigasi key APK yang terpasang

### APK lama yang diperiksa (2026-12-01, `apksigner verify --print-certs`)

Semua di `~/workspace/dasboardreport-apk/`, semua `package
com.dasboardreport.app`, `versionCode 1`, `versionName 2.9.31`,
`CN=Android Debug`:

| File | SHA-256 cert |
|---|---|
| app-debug.apk (5 Nov, release debug-2.9.31-3) | `4f896694…eeb2` |
| app-debug-fase2.apk (5 Nov) | `e5c63bd6…2611` |
| app-debug-2.9.31-15.apk (6 Nov) | `0e39f76e…465a` |
| app-debug-2.9.31-16.apk (6 Nov) | `da9d5ab7…ac1b` |
| app-debug-2.9.31-18.apk (6 Nov) | `9f98da02…bc16` |
| app-debug-2.9.31-19.apk (6 Nov) | `1e4f3e20…3e71` |
| app-debug-2.9.31-20.apk (6 Nov) | `1bac5772…3702` |

**Tujuh APK, tujuh fingerprint berbeda.** Setiap build memakai debug
keystore yang berbeda.

### Build v2.9.32 yang terpasang — kemungkinan besar `debug-2.9.32-23`

Bukti dari dokumen repo (bukan dari file APK, karena file APK 2.9.32
tidak ada di workspace ini):

- `QRIS_FIX_RESULT.md`: 2.9.32+1, tag workflow `debug-2.9.32-${run_number}`,
  build berikutnya = **-21**.
- `EXPORT_MERGE_SHEETS302_PIUTANG_RESULT.md`: instruksi install
  **`debug-2.9.32-23`**; test-plan diperbarui ke APK `debug-2.9.32-23`.
- Ada catatan satu build yang tag-nya ketinggalan `debug-2.9.31-22`
  padahal isinya sudah 2.9.32.

Jadi APK terpasang kemungkinan besar adalah **release
`debug-2.9.32-23`** (dibangun ~7 Nov 2026). Ini perkiraan terbaik dari
dokumen — **bukan kepastian**, karena file APK-nya tidak ada di sini
untuk di-fingerprint. Yang pasti: build itu dibuat oleh GitHub Actions.

### Vonis: keystore build itu HILANG dan TIDAK BISA dipulihkan

- Workflow `.github/workflows/build-apk.yml` hanya menjalankan
  `flutter build apk --debug` — **tanpa langkah keystore**, tanpa secret
  keystore. Runner GitHub Actions (ubuntu-latest) membuat debug keystore
  baru di `~/.android/debug.keystore` tiap kali jalan, lalu runner
  dimusnahkan. Private key-nya ikut hilang.
- File APK hanya berisi **sertifikat publik** (yang di-fingerprint di
  atas). Private key tidak bisa diturunkan dari APK.
- Pencarian di workspace: tidak ada `*.keystore`, `*.jks`,
  `key.properties` di `dasboardreport-flutter` maupun
  `dasboardreport-gh`; tidak ada `~/.android/debug.keystore` di VM ini.
- **Kesimpulan jujur: APK baru TIDAK BISA ditandatangani dengan key
  yang sama dengan APK v2.9.32 yang terpasang.** Klaim sebaliknya tanpa
  bukti adalah bohong. Satu-satunya pengecualian: bila user menemukan
  keystore asli itu di tempat lain (mis. `~/.android/debug.keystore` di
  laptop yang dulu pernah membangun APK ini secara lokal — kecil
  kemungkinannya, karena build dilakukan via Actions).

## Akibatnya untuk update berikutnya

Android menolak install APK baru di atas APK lama bila tanda tangannya
berbeda (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`), walau package dan
versionCode sudah benar. Jadi update ke versi baru (2.9.33, dengan
animasi cairan) **kemungkinan besar tetap harus uninstall dulu**.
Yang bisa kita jamin adalah **datanya tidak hilang** — dengan
persiapan di bawah, BUKAN dengan menyamakan key.

### PERINGATAN: "Tersinkron" tidak otomatis kembali setelah install ulang

Sync Supabase memakai **auth anonim**: satu identitas (`user_id`) per
instalasi. Semua baris di Supabase disimpan dengan `user_id` itu, dan
pull memfilter `user_id = <id instalasi saat ini>`
(`lib/sync/sync_service.dart`: `_pushQueue` menulis `user_id`,
`_pullChanges` / `_pullDeletes` memfilter `user_id`).

Uninstall menghapus sesi anonim itu. Install baru mendapat `user_id`
baru — dan **tidak bisa menarik data `user_id` lama**. Jadi:

**SEBELUM uninstall, wajib:**

1. Di aplikasi lama, buka **Ekspor Dokumen → Ekspor Data → Excel
   (CSV)** untuk Semua + Utang — simpan file CSV-nya di luar aplikasi
   (WhatsApp ke diri sendiri / Google Drive / laptop). File CSV ini
   yang nanti diimpor kembali.
2. **Backup ke Google Sheets** dari layar yang sama (arsip lengkap:
   transaksi, tagihan, utang-piutang, profil, log).
3. Pastikan status sync menunjukkan antrean kosong / "Tersinkron".

**SETELAH install APK baru:**

1. Buka aplikasi, buat profil dengan **nama yang sama persis**.
2. **Lainnya → Import Excel** → pilih file CSV transaksi, lalu file
   CSV utang → tekan tombol → tunggu centang → "Lihat Data".
3. Periksa jumlah transaksi + saldo. **Catatan:** import CSV hanya
   mencakup transaksi + utang/piutang. Tagihan (bills), profil, dan
   log tidak ikut file CSV — lihat arsip Google Sheets sebagai
   referensi dan input ulang tagihan bila perlu.

## Yang sudah disiapkan di kode (tanpa keystore baru)

- `pubspec.yaml`: `2.9.33+2` — `versionCode` naik (syarat update).
- `android/app/build.gradle.kts`: `signingConfigs.release` membaca
  keystore dari `android/key.properties` / `keystore.properties` /
  environment variable bila ada, dan memakai keystore itu. Bila tidak
  ada keystore, build release lokal jatuh kembali ke debug (untuk
  pengembangan saja). **Config ini siap pakai key yang sama bila
  keystore aslinya ditemukan/disediakan user** — tidak ada keystore
  baru yang dibuat, tidak ada password yang ditulis ke repo.
- `android/.gitignore`: `key.properties`, `keystore.properties`,
  `**/*.keystore`, `**/*.jks` sudah di-ignore.
- Workflow **sengaja BELUM dialihkan** ke `flutter build apk --release`.
  Workflow baru hanya boleh dibuat setelah user mengonfirmasi versi
  APK terpasang dan langkah penyelamatan data di atas — karena build
  release dengan keystore baru akan menghasilkan APK yang tetap tidak
  bisa menimpa v2.9.32.

## Yang masih ditunggu dari user

1. Konfirmasi: APK terpasang diunduh dari release GitHub yang mana
   (`debug-2.9.32-23` atau yang lain)?
2. Apakah ada keystore lama di tempat lain (mis. laptop, `~/.android/
   debug.keystore`)? Bila ada, kirimkan **file-nya lewat jalur aman,
   bukan chat** — config di atas langsung bisa memakainya dan update
   berikutnya bisa timpa tanpa uninstall.
3. Bila tidak ada, setujui rencana penyelamatan data (ekspor CSV +
   backup Sheets → uninstall → install baru → import CSV).

## Rilis stabil 2.9.33 — SELESAI (1 Des 2026 ~15:04 WIB)

User menyetujui pada 1 Des 20:53 WIB ("Ya, lanjutkan proses repo
dasboardreport-app itu"). Yang sudah dilakukan:

- **Keystore release permanen baru:**
  `~/workspace/keystore/dasboardreport-release/dasboardreport-release.keystore`
  (mode 600, alias `dasboardreport`, RSA 2048, SHA256withRSA, valid
  1 Des 2026 – 18 Apr 2054). Fingerprint SHA-256:
  `05:48:F9:FC:13:A1:1D:D1:C7:8F:E6:71:6E:E1:2F:69:47:60:EF:29:89:15:6D:4A:68:0C:39:B6:CC:F3:BF:8B`.
  Owner `CN=DasboardReport Release, OU=DasboardReport, O=DasboardReport,
  L=Jakarta, ST=Jakarta, C=ID` — BUKAN `CN=Android Debug`.
  Password hanya di file mode 600 di folder yang sama (`storepass.txt`,
  `keypass.txt`, `keystore-base64.txt`) — TIDAK PERNAH ditulis di
  chat/repo/laporan. **Catatan PKCS12:** keystore ini bertipe PKCS12,
  jadi password key HARUS sama dengan password store (PKCS12 tidak
  mendukung password key berbeda; `keypass.txt` = `storepass.txt`).
- **GitHub Secrets repo `danryu655-ship-it/dasboardreport-app`:**
  `ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`,
  `KEY_ALIAS` (ditambah ke `SUPABASE_URL`, `SUPABASE_ANON_KEY`,
  `SHEETS_WEBAPP_URL` yang sudah ada). Nilai secret tidak ada di repo.
- **Workflow** `.github/workflows/build-apk.yml` dialihkan ke
  `flutter build apk --release` (Flutter 3.35.7, dart-define Supabase +
  Sheets dari secrets, decode keystore + tulis `key.properties` dari
  secrets, tag `release-2.9.33-<run_number>`, artifact `app-release`).
- **APK release lokal terverifikasi:** `app-release-2.9.33.apk`
  (89,7 MB), `com.dasboardreport.app`, versionCode 2, versionName
  2.9.33, `apksigner verify` OK (v2 scheme, 1 signer, fingerprint sama
  dengan keystore di atas). Salinan di `~/workspace/dasboardreport-apk/
  app-release-2.9.33.apk`. Build ini memakai Flutter 3.35.7 lokal
  (sama dengan CI) karena Flutter 3.50 di VM menuntut Gradle 9.3.1
  sementara proyek memakai Gradle 8.12.
- **Perbaikan build yang ikut masuk:** `build.gradle.kts` diperbaiki
  (`java.io.File` → `import java.io.File`, sebelumnya "Unresolved
  reference: io") dan `android/app/proguard-rules.pro` baru (aturan
  `-dontwarn` kelas bahasa opsional ML Kit, tanpa itu
  `minifyReleaseWithR8` gagal). Lingkungan build juga diperbaiki (bukan
  perubahan repo): password proxy di `~/workspace/gradle-home/
  gradle.properties` diperbarui (sudah kedaluwarsa), CA egress di
  `jdk17/lib/security/cacerts` diimpor ulang (fingerprint lama sudah
  tidak cocok), symlink `libsqlite3.so` dipulihkan (tes butuh itu).
- **Verifikasi kode:** `flutter analyze` 0 error / 0 warning (29 info
  `deprecated_member_use` yang sudah ada sebelumnya), `flutter test`
  100/100 lolos.
- **Migrasi satu kali tetap diperlukan** (tanda tangan baru ≠ tanda
  tangan debug lama): jangan uninstall sebelum langkah
  `docs/MIGRASI_SATU_KALI.md` selesai. Setelah APK 2.9.33 terpasang,
  update berikutnya memakai keystore yang sama dan bisa menimpa.

## 2.9.34 (1 Des 2026, disetujui user 22:38 WIB)

- **Lainnya dirapikan:** baris "Tagihan", "Hutang Piutang", "Kalender"
  dan "Financial Wrapped" dihapus dari menu Lainnya (semuanya sudah ada
  di tempat lain). Layar/fitur keempatnya TIDAK dihapus — hanya baris
  menunya yang dihapus.
- **Mode Gelap/Terang:** switch di Lainnya, tersimpan di SharedPreferences
  (`theme_mode`), dimuat di `AppState.init` — tidak balik terang tiap buka
  aplikasi. `buildAppTheme(isDark:, accent:)` di `lib/theme.dart`; layar
  utama (Beranda, Dompet, Laporan, Ekspor, Impor, Lainnya, Tagihan, Hutang
  Piutang) memakai latar/kartu/chip yang ikut tema
  (`scaffoldBackgroundColor`, `cardSurface`, `softSurface`,
  `cardDecorationFor`).
- **Warna aksen kartu:** pemilih Ungu/Biru/Hijau/Oranye di Lainnya (pola
  Nihongo Santai), tersimpan (`accent_index`, default Ungu), dipakai
  sebagai seed color tema. `AppAccent` di `lib/theme.dart`.
- **Versi:** `2.9.34+3` (versionCode 3 — naik dari 2, menimpa 2.9.33 tanpa
  uninstall; keystore release permanen sama, signing tidak diubah).
- **Verifikasi:** `flutter analyze` 0 error / 0 warning, `flutter test`
  106/106 lolos (100 lama + 6 baru di `test/theme_accent_test.dart`).
- **Batasan yang diketahui:** layar sekunder (Kalender, Profil, Laporkan
  Bug, Financial Wrapped, form transaksi, kunci PIN) masih memakai warna
  terang hardcoded di sebagian container — tetap berfungsi, hanya belum
  sepenuhnya gelap. Donut chart Laporan yang kosong tetap memakai cincin
  abu-abu (CustomPainter, terlihat di kedua mode).

## Varian berdampingan "DasboardReports" — 2.9.34+4 (1 Des 2026)

- **Tujuan:** APK baru bisa dipasang berdampingan dengan APK lama
  (`com.dasboardreport.app`, 2.9.32) tanpa menimpanya, supaya data lama
  aman sampai migrasi lewat CSV terverifikasi.
- **Yang berubah:** `applicationId` + `namespace` Android jadi
  `com.dasboardreports.app` (MainActivity dipindah ke paket Kotlin itu),
  nama tampil jadi `DasboardReports` (label manifest, judul MaterialApp,
  header Beranda, string `app_version`), versi `2.9.34+4` (versionName
  tetap 2.9.34, versionCode naik jadi 4). Nama paket Dart
  (`package:dasboardreport`) TIDAK diubah. Tidak ada perubahan fitur.
- **Catatan rilis:** workflow CI meng-hardcode tag
  `release-2.9.33-<run_number>`, jadi rilis ini akan bernama
  `release-2.9.33-27` padahal isinya 2.9.34+4 (cacat penamaan saja).

## 2.9.35 (1 Des 2026, disetujui user 22:56 WIB — "Ya, buatkan di 2.9.35, hapus juga di Sheet")

- **Hapus Profil** di Manajemen Profil (ikon tempat sampah di tiap baris
  profil): dialog konfirmasi menyebut nama profil + jumlah transaksi /
  tagihan / utang-piutang yang ikut terhapus. Menghapus profil menghapus
  SEMUA datanya; profil aktif pindah otomatis ke profil lain bila ada;
  satu-satunya profil TIDAK bisa dihapus. PIN profil yang dihapus ikut
  dibersihkan; log aktivitas mencatat "Profil ... dihapus".
- **Supabase ikut terhapus** lewat tombstone yang sudah ada (tanpa
  mekanisme sync baru): tiap transaksi/tagihan/utang milik profil
  mendapat tombstone `delete` sendiri di `sync_deletes`, dan profil
  sendiri mendapat tombstone dengan kunci `nama` (`row_key`, `row_id` 0).
  Pull di perangkat lain menerapkan tombstone profil dengan penjaga
  `updated_at` baris server — profil yang dibuat ulang dengan nama sama
  sesudah dihapus TIDAK ikut terhapus. Laporan bug profil tetap ada di
  Supabase (hanya naik, tanpa tombstone — perilaku lama).
- **Backup Google Sheets ikut menghapus** (dulu arsip, tidak pernah
  menghapus): Apps Script baru menghapus baris yang kuncinya tidak ada
  lagi di payload. Payload aplikasi 2.9.35+ memuat SEMUA baris semua
  profil (bukan hanya profil aktif) supaya backup dari satu profil tidak
  menghapus data profil lain dari Sheet.
- **Hapus Data — HAPUS LOKAL SAJA (menu Lainnya, 1 Des ~23:55 WIB).**
  Menghapus semua baris SQLite di HP (profil, transaksi, tagihan, utang,
  log, laporan bug) + antrean sync + preferensi terkait data (profil
  aktif, waktu sync, semua PIN); bahasa/tema/aksen dipertahankan. TIDAK
  ada tombstone yang dikirim ke Supabase dan TIDAK ada backup Sheet yang
  dipicu — data di Supabase dan Sheet tetap utuh. Sesi anonim Supabase
  ikut di-sign-out supaya sync berikutnya mendapat user_id anonim BARU
  dan (kalau suatu saat user menekan Sinkronkan) data lama tidak
  tertarik kembali. Tidak ada tabel 'wallets' lokal yang perlu dihapus
  (dompet bukan tabel tersendiri di SQLite aplikasi ini).
- **Sinkronisasi cloud MANUAL (1 Des ~23:57 WIB).** Dua pemicu otomatis
  DIMATIKAN: (1) push debounce ~2 detik setelah perubahan di
  `SyncService.recordChange`, (2) pull otomatis saat buka aplikasi di
  `SyncService.init`. Sekarang sync HANYA jalan saat pengguna menekan
  tombol **"Sinkronkan"** di layar Lainnya (atau baris status
  "Sinkronisasi Cloud") — satu ketukan = upload antrean lokal +
  pull perubahan cloud. Status menampilkan "{n} perubahan belum
  disinkronkan" bila ada antrean menunggu, dan "Terakhir disinkronkan
  ..." dari waktu sync terakhir. Backup Google Sheets TIDAK berubah
  (memang sudah manual lewat tombol) dan impor/ekspor CSV TIDAK berubah.

### ⚠️ PERINGATAN TEGAS — HAPUSAN SHEET PERMANEN + WAJIB DEPLOY ULANG SKRIP

1. **Setelah skrip Apps Script baru di-deploy, data yang dihapus di
   aplikasi akan HILANG PERMANEN dari Sheet pada backup berikutnya —
   arsip lama tidak kembali.** Termasuk baris log lama yang terpotong
   karena aplikasi hanya menyimpan 50 log terakhir per profil. Sebelum
   deploy, salin dulu baris Sheet yang masih dibutuhkan tapi sudah
   tidak ada di aplikasi.
2. **User WAJIB deploy ulang skrip Apps Script-nya agar fitur ini
   jalan.** Skrip ARSIP lama (2026-11-06) tidak menghapus apa pun —
   tanpa deploy ulang, hapusan di aplikasi TIDAK akan menghapus baris
   Sheet. Langkah deploy (lihat juga `docs/sheets-backup-schema.md`):
   buka spreadsheet **Backup DasboardReport** → Extensions → Apps
   Script → tempel isi `docs/sheets-backup-apps-script.gs` yang baru →
   simpan → Deploy → New deployment → Web app (Execute as "Me", Who
   has access "Anyone") → salin URL `/exec` baru bila berubah → update
   secret `SHEETS_WEBAPP_URL` (dan rebuild APK bila URL berubah).
3. **Versi:** `2.9.35+5` (versionName 2.9.35, versionCode 5 — naik dari
   4, menimpa 2.9.34+4 tanpa uninstall; package `com.dasboardreports.app`
   dan label `DasboardReports` TIDAK berubah, keystore release permanen
   sama).
4. **⚠️ PERINGATAN — setelah Hapus Data, JANGAN tekan Backup ke Google
   Sheets sebelum mengisi data baru.** Logika delete-missing-rows 2.9.35
   akan menganggap data lama sudah dihapus dan ikut menghapusnya dari
   Sheet pada backup berikutnya (bila skrip baru sudah di-deploy).
   Peringatan yang sama tampil di dialog Hapus Data. Data di Supabase
   tetap aman (tidak ada tombstone dari wipe; sesi anonim di-sign-out
   sehingga data lama tidak tertarik kembali).
5. **Verifikasi lokal (belum commit/push):** `flutter analyze` 0
   masalah, `flutter test` semua lolos (lihat laporan serah terima
   2.9.35), build release lokal + `aapt2 dump badging` menunjukkan
   package `com.dasboardreports.app`, versionCode 5, versionName 2.9.35.

## 2.9.36 (2 Des 2026 — laporan user 00:31 WIB: aksen hanya mengubah logo, bukan kartu; + splash screen 00:32 WIB)

1. **Kartu ikut warna aksen.** Pemilih aksen di Lainnya ("Warna Kartu")
   kini benar-benar mengubah kartu: keempat kartu Ringkasan Beranda
   memakai gradasi aksen (`summaryCardColors` di `lib/theme.dart`) —
   Pemasukan = aksen utuh, Pengeluaran = aksen −0.10 lightness,
   Tagihan = −0.18 (hue +0.03), Piutang = −0.27 (hue −0.03). Keempatnya
   jelas berbeda dan teks putih tetap terbaca (semua turunan lebih
   gelap dari aksen dasar; kontras putih ≥ 2.5, diuji di
   `test/accent_cards_test.dart`). Kartu saldo utama (Main balance)
   juga memakai gradasi aksen; logo + ikon profil di header Beranda
   ikut aksen. Preview empat bilah mini di bawah pemilih aksen di
   Lainnya menunjukkan warna kartu untuk aksen yang aktif — berubah
   langsung saat warna diketuk.
2. **Splash screen (meniru aplikasi Nihongo Santai).** Saat aplikasi
   dibuka tampil layar penuh warna aksen: logo besar membulat
   (assets/logo.png), nama "DasboardReports", subjudul "Pemasukan,
   Pengeluaran & Tagihan", animasi masuk halus (fade + scale ~800 ms),
   bilah progres sisa waktu, dan petunjuk "Ketuk untuk lanjut".
   **Tampil total 30 detik sejak aplikasi dibuka (termasuk waktu
   native splash/inisialisasi) dan bisa dilewati dengan ketukan di
   mana saja** — supaya tidak menjebak pengguna. Splash hanya tampil
   sekali saat aplikasi dibuka (bukan tiap ganti halaman, bukan saat
   kunci PIN muncul lagi setelah idle). Inisialisasi state tetap jalan
   di belakang splash, jadi splash tidak menunda sinkronisasi/import;
   kunci PIN (bila ada) muncul setelah splash selesai/di-skip.
3. **Baris "Manajemen Profil" dihapus dari menu Lainnya (2.9.36).**
   Pengelolaannya sudah ada di tempat lain: ketuk nama profil di
   Beranda → layar Manajemen Profil (termasuk ikon hapus profil
   2.9.35). Hanya baris menunya yang dihapus; layar/fiturnya tetap
   ada (`lib/screens/profile_screen.dart`).
4. **Versi:** `2.9.36+6` (versionName 2.9.36, versionCode 6 — naik dari
   5, menimpa 2.9.35+5 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK berubah,
   keystore release permanen sama). Tidak ada perubahan perilaku
   sync/hapus/fitur lain.

## 2.9.37 (2 Des 2026 — laporan user 17:42 WIB: logo lama "kg HD", minta dibuatkan lebih bagus)

1. **Ikon HD baru.** Logo dibuat ulang dari nol di resolusi 1600
   (desain sama: kotak ungu + grafik batang naik), jauh lebih tajam
   dari logo lama yang pecah. Dipakai di semua tempat: ikon launcher
   (mipmap mdpi–xxxhdpi via `flutter_launcher_icons`), logo Beranda
   dan splash screen (`assets/logo.png`, tadinya cuma 45×45), serta
   listing APKPure (`apkpure-icon-512-v2.png` + banner v2). Sudut
   ikon transparan. Tidak ada perubahan kode/fitur lain.
2. **Versi:** `2.9.37+7` (versionName 2.9.37, versionCode 7 — naik dari
   6, menimpa 2.9.36 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK berubah,
   keystore release permanen sama).
3. **Catatan build:** `flutter analyze` 0 error/warning (32 info
   deprecasi lama), `flutter test` 137/137 lolos. Build APK lokal
   GAGAL karena Flutter di VM ini (3.50.0) minta Gradle ≥9.3.1 +
   AGP baru, sementara proyek pin Gradle 8.12 + AGP 8.9.1 — masalah
   lingkungan lama, bukan karena perubahan ikon. CI GitHub pakai
   Flutter 3.35.7 yang sudah terbukti bisa build proyek ini.

## 2.9.38 (2 Des 2026 — catatan update di aplikasi ketinggalan)

1. **Catatan Update di aplikasi dilengkapi.** Layar "Catatan Update"
   (Lainnya) mentok di 2.9.35 padahal aplikasi sudah 2.9.37.
   Ditambahkan entri 2.9.36 (kartu ikut warna aksen + splash screen
   + hapus baris Manajemen Profil dari Lainnya) dan 2.9.37 (ikon HD
   baru); label "(Terbaru)" pindah dari 2.9.35 ke 2.9.37. Tidak ada
   perubahan fitur lain.
2. **Aturan baru (user 2 Des ~20:22 WIB): setiap update WAJIB masuk
   ke Catatan Update di aplikasi** — biar tahu apa saja yang sudah
   berubah.
3. **Versi:** `2.9.38+8` (versionName 2.9.38, versionCode 8 — naik dari
   7, menimpa 2.9.37 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK berubah,
   keystore release permanen sama).
4. **Verifikasi lokal:** `flutter analyze` 0 error/warning (32 info
   deprecasi lama), `flutter test` 137/137 lolos.

## 2.9.39 (3 Des 2026 — izin internet hilang di APK release)

1. **Izin INTERNET ditambahkan ke manifest utama.**
   Template Flutter hanya menaruh izin INTERNET di manifest
   debug/profile, bukan di main — akibatnya APK release tidak bisa
   akses jaringan sama sekali (semua panggilan jaringan gagal
   'Failed host lookup (errno = 7)'). Sinkronisasi cloud dan backup
   Google Sheets kini bisa jalan lagi. Pelajaran dari ACPM 3 Des 2026.
2. **Catatan Update di aplikasi dilengkapi (aturan 2 Des):** entri
   2.9.39 ini; label "(Terbaru)" pindah dari 2.9.37 ke 2.9.39.
3. **Versi:** `2.9.39+9` (versionName 2.9.39, versionCode 9 — naik dari
   8, menimpa 2.9.38 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK berubah,
   keystore release permanen sama).
4. **Verifikasi lokal:** `flutter analyze` 0 error/warning (32 info
   deprecasi lama), `flutter test` 137/137 lolos.

## 2.9.40 (17 Des 2026 — fitur baru: grafik ringkasan bulanan)

1. **Ringkasan Bulanan di layar Laporan.** Kartu "Ringkasan Bulanan"
   di bagian atas layar Laporan membuka layar baru berisi grafik
   batang pemasukan vs pengeluaran 6 bulan terakhir (termasuk bulan
   berjalan), digambar dengan CustomPainter (tanpa package chart /
   dependency baru). Warna pemasukan mengikuti warna aksen pilihan
   user, pengeluaran merah; legenda selalu tampil dan terbaca di mode
   terang/gelap. Ketuk kelompok batang satu bulan untuk memilih bulan
   itu (bulan terpilih diberi latar lembut, bulan lain diredupkan).
2. **Detail per bulan + rincian kategori.** Pemilih bulan mundur/maju
   (tidak bisa melewati bulan berjalan) menampilkan total pemasukan,
   total pengeluaran, dan selisih bulan terpilih, plus rincian
   pengeluaran per kategori (batang horizontal + nominal +
   persentase, urut terbesar ke terkecil). Bulan kosong menampilkan
   keadaan kosong yang rapi. Data menghormati profil aktif dan mode
   privasi (nominal jadi •••). Logika agregasi murni di
   `lib/monthly_summary.dart` + unit test
   `test/monthly_summary_test.dart` (termasuk bulan kosong dan lintas
   tahun); hanya jenis pemasukan/pengeluaran yang dihitung.
3. **Versi:** `2.9.40+10` (versionName 2.9.40, versionCode 10 — naik
   dari 9, menimpa 2.9.39+9 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Tidak ada perubahan
   perilaku sync/hapus/fitur lain.

## 2.9.41 (17 Des 2026 — fitur baru: tema kartu saldo)

1. **Tema Kartu Saldo di Lainnya.** Di bawah pemilih Warna Kartu ada
   seksi "Tema Kartu Saldo" berisi pratinjau mini enam tema visual
   untuk kartu saldo utama (Main balance): Polos (default, tampilan
   lama persis), Gelombang, Gelembung, Garis Diagonal, Bintang, dan
   Mesh Warna. Ketuk pratinjau untuk memilih — tema terpilih ditandai
   cincin + centang, Beranda langsung berubah, dan pilihan tersimpan
   permanen di SharedPreferences (key `balance_card_theme`, mengikuti
   pola warna aksen; nilai tersimpan yang rusak jatuh ke Polos).
2. **Semua tema turunan warna aksen.** Gradasi dasar sama persis
   dengan kartu lama, pola digambar CustomPainter (putih tembus
   pandang ber-alpha rendah, tanpa aset gambar/dependency baru), Mesh
   Warna menggeser hue aksen. Teks putih tetap terbaca di mode
   terang/gelap. Hanya kartu saldo utama yang bertema — kartu
   Pemasukan/Pengeluaran/Tagihan/Piutang tidak berubah. Enum +
   painter di `lib/card_theme.dart`, test di
   `test/card_theme_test.dart` (parsing, fallback nilai rusak,
   persistensi, pratinjau widget).
3. **Versi:** `2.9.41+11` (versionName 2.9.41, versionCode 11 — naik
   dari 10, menimpa 2.9.40+10 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Tidak ada perubahan
   perilaku sync/hapus/fitur lain.

## 2.9.42 (17 Des 2026 — fitur baru: tema hari raya + Otomatis)

1. **Lima tema hari raya untuk kartu saldo.** Di Lainnya > Tema
   Kartu Saldo, di bawah enam tema turunan aksen ada kelompok "Tema
   Hari Raya": Natal (hijau tua, salju, ornamen emas/merah), Imlek
   (merah tua, lentera emas), Idul Fitri (hijau zamrud/teal, bulan
   sabit + siluet kubah masjid), Tahun Baru (navy ke ungu, kembang
   api), dan Kemerdekaan (merah bendera, gelombang + bintang putih).
   Masing-masing berpalet sendiri — tidak mengikuti Warna Kartu —
   digambar CustomPainter tanpa aset/dependency baru, teks putih
   tetap terbaca (kontras gradasi >= 4, dites).
2. **Pilihan Otomatis.** Tema kartu mengikuti tanggal hari ini:
   Tahun Baru 31 Des–2 Jan, Natal 1–30 Des, Imlek H-7..H+14
   (H: 2026-02-17, 2027-02-06, 2028-01-26, 2029-02-13), Idul Fitri
   H-7..H+7 (H: 2026-03-21, 2027-03-10, 2028-02-26, 2029-02-14),
   Kemerdekaan 10–20 Agu; di luar semua jendela kembali ke Polos.
   Jendela tumpang tindih (mis. Feb 2029) dimenangkan tanggal H
   terdekat. Logika resolusi fungsi murni
   `resolveAutomaticCardTheme` di `lib/card_theme.dart` (dites batas
   tanggal + tumpang tindih). Pratinjau Otomatis di pemilih
   menampilkan tema yang aktif hari ini. Pilihan manual selalu
   menang atas Otomatis; default tetap Polos dan storage key lama
   (2.9.41) tetap terbaca.
3. **Versi:** `2.9.42+12` (versionName 2.9.42, versionCode 12 — naik
   dari 11, menimpa 2.9.41+11 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Tidak ada perubahan
   perilaku sync/hapus/fitur lain.

## 2.9.43 (17 Des 2026 — tema hari raya mewarnai seluruh aplikasi)

1. **Aksen efektif.** Permintaan user 17 Des 14:57 WIB setelah
   memilih tema Natal: tema hari raya yang aktif mengubah SELURUH
   tampilan, bukan hanya kartu Main balance. `AppState` kini punya
   `effectiveCardTheme`, `isHolidayThemeActive`, dan
   `effectiveAccentColor` — bila tema efektif (manual, atau Otomatis
   yang sedang musim) adalah hari raya, aksen aplikasi = warna khas
   hari raya itu dari `holidayAccentColor` di `lib/card_theme.dart`
   (Natal `#159947`, Imlek `#D7263D`, Idul Fitri `#0D9488`, Tahun
   Baru `#7C3AED`, Kemerdekaan `#E62E2E`; kontras >= 3,2 terhadap
   putih dan latar gelap, dites). Di luar itu aksen efektif = Warna
   Kartu pilihan user persis seperti sebelumnya.
2. **Yang ikut berubah:** kartu ringkasan Beranda (warna saja, tetap
   tanpa pola), logo + ikon profil Beranda, seed tema Material,
   tint latar halus di semua layar (sangat muda di terang, gelap
   bertint di gelap; hanya saat hari raya aktif), pil tab terpilih +
   FAB tengah navigasi, ikon Mode Gelap/palet/tema + switch di
   Lainnya, pratinjau bilah kartu ringkasan, kartu + ikon Ringkasan
   Bulanan di Laporan, warna pemasukan grafik Ringkasan Bulanan,
   splash + indikator loading. Elemen yang historisnya ungu tetap
   (tombol utama, FAB Tagihan/Utang, tombol bayar, chip Wallet,
   tanggal terpilih Kalender, garis grafik Wallet, tombol impor,
   dialog konfirmasi) ikut berubah HANYA saat hari raya aktif lewat
   `themedPurple` — tampilan non-hari-raya persis 2.9.42. Yang
   sengaja tetap warna user: lingkaran pilihan + centang Warna Kartu
   dan pratinjau mini tema aksen (Polos s.d. Mesh); ikon dekoratif
   beraneka warna di daftar Lainnya juga tetap.
3. **Petunjuk di Warna Kartu.** Saat tema hari raya aktif, seksi
   Warna Kartu menampilkan keterangan bahwa warna aplikasi sedang
   mengikuti tema dan pilihan Warna Kartu tetap tersimpan — berlaku
   lagi begitu tema non-hari-raya dipilih. Format persistensi tidak
   berubah (tidak ada key baru); pilihan lama tetap terbaca.
4. **Versi:** `2.9.43+13` (versionName 2.9.43, versionCode 13 — naik
   dari 12, menimpa 2.9.42+12 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Tidak ada perubahan
   perilaku sync/hapus/fitur lain.

## 2.9.44 (17 Des 2026 — efek animasi per hari raya)

1. **Efek animasi per hari raya.** Permintaan user 17 Des 15:16 WIB:
   tiap hari raya ada efeknya. File baru `lib/holiday_effects.dart`
   berisi overlay + painter per efek (CustomPainter, tanpa
   aset/dependency baru, partikel ±40–70 dengan seed deterministik):
   Natal salju jatuh bergoyang halus (55 butir; biru-abu lembut di
   latar terang, putih di gelap), Tahun Baru petasan meledak
   berkala (7 slot ledakan x 26 titik emas/ungu muda/merah muda,
   menyebar lalu memudar + gravitasi halus), Imlek 12 lampion
   merah/oranye melayang naik berayun (barongsai tidak digambar —
   terlalu kompleks tanpa aset), Idul Fitri 44 bintang emas
   berkelip + 8 ketupat hijau melayang sangat halus, Kemerdekaan
   60 konfeti merah-putih jatuh berputar dan berkepak. Opasitas
   rendah-sedang dan kecepatan lambat supaya teks tetap terbaca.
2. **Kapan berjalan.** Overlay dipasang di `home_shell.dart` di atas
   seluruh shell (semua tab + navigasi), `IgnorePointer` +
   `RepaintBoundary` sehingga sentuhan/scroll tidak terganggu dan
   konten tidak ikut repaint. Hanya terpasang bila toggle menyala
   DAN tema hari raya sedang efektif (manual, atau Otomatis saat
   musim) — `AppState.showHolidayEffects`. Di luar itu tidak ada
   overlay dan tidak ada ticker berjalan. Ticker juga berhenti
   saat aplikasi di latar (lifecycle) dan lanjut saat kembali ke
   depan, tanpa lompatan partikel.
3. **Toggle "Efek Hari Raya".** Sakelar baru di Lainnya tepat di
   bawah Tema Kartu Saldo (pola Mode Gelap, label + keterangan
   id/en), default MENYALA, tersimpan permanen di prefs key
   `holiday_effects_enabled` (tidak ikut terhapus di "Hapus Data",
   seperti tema/aksen). Mematikan menghentikan animasi seketika;
   tema dan warna aplikasi tidak berubah.
4. **Versi:** `2.9.44+14` (versionName 2.9.44, versionCode 14 — naik
   dari 13, menimpa 2.9.43+13 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Perilaku tema/warna
   2.9.43 tidak berubah; tampilan non-hari-raya persis seperti
   sebelumnya. Tidak ada perubahan perilaku sync/hapus/fitur lain.

## 2.9.45 (20 Des 2026 — perbaikan keterbacaan mode gelap)

1. **Akar masalah: warna hitam/abu terang hardcoded.** Laporan user
   20 Des 2026 (screenshot mode gelap + tema Natal): "Saat mode dark
   tulisan angka nya kg kelihatan". Nominal pengeluaran di
   `TransactionTile` (`lib/widgets.dart`) memakai `AppColors.black`
   tetap, label chip filter Wallet yang tak terpilih juga hitam,
   judul AppBar tujuh layar (Tagihan, Lapor Bug, Kalender, Utang
   Piutang, Split, Wrapped, form transaksi) hitam, angka kalender
   hitam, ikon kunci + titik PIN terisi hitam, dan beberapa permukaan
   `AppColors.gray`/`AppColors.white` tetap terang di mode gelap
   sehingga teks putih textTheme di atasnya ikut tidak terbaca
   (baris profil, kartu Wrapped, tile laporan bug, ringkasan
   kalender, switch jenis form transaksi, segmented Utang/Piutang).
2. **Helper sadar-tema baru di `lib/theme.dart`:**
   `primaryTextColor(context)` (hitam di terang, putih di gelap —
   sama persis titleColor `buildAppTheme`) dan
   `mutedTextColor(context)` (`AppColors.muted` di terang,
   `AppColors.darkMuted` yang sedikit lebih terang di gelap).
   Seluruh pemakaian di atas dimigrasikan ke helper itu plus
   `softSurface`/`cardSurface`/`borderColorOf` yang sudah ada —
   nilai mode terangnya identik, jadi **mode terang tidak berubah
   sama sekali**. Nominal pengeluaran tetap netral (hitam→putih),
   pemasukan tetap hijau, danger tetap merah; kotak ikon transaksi
   pengeluaran ikut permukaan lembut tema, pemasukan hijau lembut
   tembus pandang di gelap. Lingkaran donut kosong Laporan mengikuti
   `softSurface`. Yang sengaja tetap: pil navigasi `navDark`, FAB
   putih, teks putih di kartu berwarna, tombol LiquidMorph, overlay
   foto `black54`.
3. **Test baru `test/dark_mode_text_test.dart`:** helper warna
   terang/gelap + widget `TransactionTile` memastikan nominal
   pengeluaran putih (luminance tinggi) di mode gelap dan hitam di
   mode terang, pemasukan tetap hijau di keduanya.
4. **Versi:** `2.9.45+15` (versionName 2.9.45, versionCode 15 — naik
   dari 14, menimpa 2.9.44+14 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Tema hari raya + tint
   2.9.43 dan efek 2.9.44 tidak berubah perilakunya. Tidak ada
   perubahan perilaku sync/hapus/fitur lain.
## 2.9.46 (23 Des 2026 — Anggaran per Kategori)

1. **Fitur baru: Anggaran Bulanan per kategori pengeluaran** (acuan
   pola kartu anggaran aplikasi Rolly, atas pilihan user 23 Des 2026).
   Di tab Laporan ada kartu "Anggaran Bulanan" di bawah kartu
   Ringkasan Bulanan: ringkasan total batas vs total terpakai bulan
   berjalan + progress bar keseluruhan + sisa/lewat; belum ada
   anggaran sama sekali -> teks ajakan mengatur. Ketuk kartu membuka
   layar Anggaran (`lib/screens/budget_screen.dart`): pemilih bulan
   chevron (tidak bisa melewati bulan berjalan, sama seperti
   Ringkasan Bulanan), ringkasan keseluruhan bulan terpilih, lalu
   daftar semua kategori pengeluaran standar
   (`AppConstants.kategoriPengeluaran`) plus kategori lain yang
   muncul di transaksi/batas tersimpan. Tiap kartu kategori:
   terpakai vs batas (atau "Belum diatur"), persen, progress bar,
   sisa/lewat. Ketuk kategori -> dialog atur batas (input nominal
   format ribuan `ThousandsInputFormatter` yang sudah ada, Simpan,
   Hapus Anggaran bila sudah ada; 0/kosong = tidak ada anggaran).
2. **Aturan anggaran:** batas berlaku TETAP tiap bulan (bukan per
   bulan berbeda — pemilih bulan hanya mengubah bulan terpakai yang
   ditampilkan) dan PER PROFIL aktif. Warna status: aman (<80%)
   memakai aksen efektif aplikasi (ikut tema hari raya), waspada
   (80–99%) oranye, lewat (>=100%) merah. Nominal mengikuti mode
   privasi (•••); teks memakai `primaryTextColor`/`mutedTextColor`
   (2.9.45) sehingga terbaca di mode gelap.
3. **Logika murni `lib/budget.dart`:** `spentByCategoryForMonth`
   (pengeluaran saja, tanggal rusak diabaikan seperti
   monthly_summary), `budgetsForMonth`, `summarizeBudgets` (total
   hanya dari kategori berbatas supaya persen keseluruhan jujur),
   ambang `BudgetStatus` 80%/100%, dan parsing aman
   `parseBudgetLimit` (rusak/kosong/<=0 -> belum diatur).
4. **Penyimpanan LOKAL saja** di SharedPreferences
   (`lib/prefs.dart`): kunci ter-namespace per profil + kategori
   `budget_<profil>_<kategori>`. TIDAK ikut sinkronisasi Supabase
   maupun backup Google Sheets (v1). Anggaran ikut berpindah saat
   profil diganti nama, ikut terhapus saat profilnya dihapus, dan
   ikut ter-reset pada "Hapus Data" (preferensi terkait data).
5. **Test baru `test/budget_test.dart`:** terpakai per kategori
   (bulan lain + pemasukan + tanggal rusak tidak ikut), persen/sisa,
   ambang status tepat di 80%/100%, ringkasan keseluruhan, parsing
   penyimpanan aman, dan kunci ter-namespace per profil.
6. **Versi:** `2.9.46+16` (versionName 2.9.46, versionCode 16 — naik
   dari 15, menimpa 2.9.45+15 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Tidak ada dependensi
   baru; `android/`, `.github/`, `assets/` tidak disentuh. Tidak ada
   perubahan perilaku sync/hapus/fitur lain.
## 2.9.47 (23 Des 2026 — Ikon berwarna per kategori)

1. **Fitur tampilan: ikon per kategori gaya Rolly** (atas permintaan
   user 23 Des 2026, melihat gambar per kategori di listing Rolly).
   File baru `lib/category_style.dart` jadi sumber tunggal:
   `categoryStyleFor(kategori)` memetakan nama kategori ke
   (IconData Material, Color) — Makan & Minum restaurant/oranye,
   Transportasi directions_car/biru, Tagihan Bulanan
   receipt_long/ungu, Belanja shopping_bag/pink, Hiburan
   movie/indigo, Kesehatan medical_services/merah rose, Gaji
   payments/hijau, Bonus card_giftcard/kuning, Hasil Usaha
   storefront/teal, Investasi trending_up/lime, Lainnya
   category/slate. Kategori tak dikenal (data lama/impor) jatuh ke
   label/abu netral; pencocokan tidak peka kapital/spasi tepi.
   Widget `CategoryIconChip`: lingkaran latar alpha warna kategori
   (0.14 terang / 0.22 gelap) + ikon berwarna di tengah, ukuran
   parameter, ada `colorOverride`.
2. **Diterapkan di:** kartu kategori layar Anggaran
   (`budget_screen.dart`, menggantikan kotak aksen), baris
   transaksi `TransactionTile` (`widgets.dart` — pemasukan juga
   kini ikon kategori, bukan panah hijau; arah uang dari tanda +/-
   dan warna nominal), rincian per kategori Ringkasan Bulanan
   (`monthly_summary_screen.dart`, chip 36 dengan colorOverride
   palet batang/donut layar itu supaya chip dan batang sewarna),
   dan pemilih kategori form transaksi
   (`transaction_form_screen.dart`, opsi `categoryIcons` pada
   `_dropdown` + `selectedItemBuilder`, chip 28). Fungsi lama
   `categoryIcon()` di widgets.dart kini delegasi ke
   category_style (cakupan naik dari 6 ke semua kategori; pemakai
   lain seperti wrapped_screen ikut terbantu).
3. **Tidak berubah:** logika data/penyimpanan/sinkronisasi, warna
   status anggaran (aksen/oranye/merah), tema hari raya, mode
   privasi. Tanpa dependensi/aset gambar baru — ikon Material
   bawaan Flutter saja.
4. **Test baru `test/category_style_test.dart`:** semua kategori
   standar punya ikon+warna sendiri (bukan fallback) dan warnanya
   berbeda-beda, pemetaan ikon persis, fallback kategori tak
   dikenal, pencocokan tidak peka kapital/spasi, widget chip
   (ukuran + colorOverride).
5. **Versi:** `2.9.47+17` (versionName 2.9.47, versionCode 17 —
   naik dari 16, menimpa 2.9.46+16 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Tidak ada dependensi
   baru; `android/`, `.github/`, `assets/` tidak disentuh.
## 2.9.48 (24 Des 2026 — kategori Investasi + metode Gestun)

1. **Kategori pengeluaran baru "Investasi"** (permintaan user 24 Des
   2026 dari screenshot form Catat Transaksi). Ditambah ke
   `AppConstants.kategoriPengeluaran` di `lib/models.dart`, tepat
   sebelum "Lainnya" (Lainnya tetap terakhir). Urutan sesudahnya:
   Makan & Minum, Transportasi, Tagihan Bulanan, Belanja, Hiburan,
   Kesehatan, Investasi, Lainnya. Ikon/warna Investasi
   (trending_up/lime) sudah ada di `lib/category_style.dart` dan
   dipakai bersama kategori pemasukan Investasi (satu gaya, disengaja).
   Karena Anggaran dan Ringkasan Bulanan membaca daftar yang sama,
   kategori ini otomatis muncul di sana; tidak ada daftar kategori
   pengeluaran kedua di kode (dicek grep "Makan & Minum"). Memilih
   Investasi di form juga menampilkan sub Saham/Crypto/Deposito
   (+ token crypto) seperti di pemasukan — logika yang sudah ada.
2. **Metode pembayaran baru "Gestun"** di
   `AppConstants.metodePembayaran`, urutan sesudah Transfer Bank:
   Cash, Transfer Bank, Gestun, QR, Credit Card, Paylater. Daftar
   bank khusus `AppConstants.daftarBankGestun` persis
   [BCA, MNC, Danamon] (ejaan "MNC" mengikuti daftar yang sudah ada).
3. **Perilaku form** (`transaction_form_screen.dart`): daftar bank
   kini dari helper murni `AppConstants.bankListForMethod(metode)`
   (Gestun → tiga bank di atas; Credit Card/Paylater daftarnya
   sendiri; metode lain/tak dikenal → daftar bank transfer, sama
   seperti sebelumnya). Saat Gestun dipilih, field Bank Asal muncul
   dengan hanya BCA/MNC/Danamon; field Bank Tujuan tetap khusus
   pengeluaran + Transfer Bank. Bank terpilih tersimpan ke
   `detailBank` yang sama seperti metode lain — skema data dan
   sinkronisasi tidak berubah. Berpindah metode mereset bank ke
   pilihan pertama daftar metode baru (perilaku lama dipertahankan);
   membuka edit transaksi yang bank tersimpannya tidak ada di daftar
   metodenya kini juga direset ke pilihan pertama yang valid lewat
   `AppConstants.validBankOrFirst`, jadi yang tampil = yang tersimpan
   dan dropdown tidak berisi nilai di luar daftarnya.
4. **Tidak berubah:** perilaku metode lain, transaksi lama (tetap
   tampil dan bisa diedit), anggaran, tema, sinkronisasi. Tanpa
   dependensi baru; `android/`, `.github/`, `assets/` tidak disentuh.
5. **Test baru `test/gestun_investasi_test.dart`:** kategori
   pengeluaran memuat Investasi dengan Lainnya tetap terakhir,
   Gestun ada sesudah Transfer Bank, daftar bank Gestun persis
   [BCA, MNC, Danamon], daftar bank metode lain tidak berubah,
   reset bank tidak valid (termasuk pindah metode dua arah).
6. **Versi:** `2.9.48+18` (versionName 2.9.48, versionCode 18 —
   naik dari 17, menimpa 2.9.47+17 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama).
## 2.9.49 (24 Des 2026 — kategori Top Up Flazz + metode Tarik Tunai + Bank Tujuan Credit Card)

1. **Kategori pengeluaran baru "Top Up Flazz"** (permintaan user
   24 Des 2026: "Kategori juga tambahkan top up Flazz jngn lupa").
   Ditambah ke `AppConstants.kategoriPengeluaran` di
   `lib/models.dart`, tepat sebelum "Investasi" ("Lainnya" tetap
   terakhir). Urutan sesudahnya: Makan & Minum, Transportasi,
   Tagihan Bulanan, Belanja, Hiburan, Kesehatan, Top Up Flazz,
   Investasi, Lainnya.
2. **Ikon berwarna** di `lib/category_style.dart`: pemetaan
   'top up flazz' → `Icons.contactless_rounded` dengan biru tua
   khas kartu Flazz BCA `0xFF1565C0` — lebih gelap dari biru
   Transportasi `0xFF2A94F6` supaya tetap bisa dibedakan, dan
   unik di antara semua kategori standar. Kategori tak dikenal
   tetap jatuh ke fallback netral seperti sebelumnya.
3. **Otomatis ikut:** Anggaran (`lib/budget.dart`) dan Ringkasan
   Bulanan membaca `AppConstants.kategoriPengeluaran` yang sama,
   jadi Top Up Flazz langsung muncul di sana; tidak ada daftar
   kategori pengeluaran kedua di kode (dicek grep "Makan & Minum"
   dan `kategoriPengeluaran` — hanya definisi di models.dart,
   pemakaian di form transaksi dan budget.dart, komentar, dan
   Catatan Update).
4. **Metode pembayaran baru "Tarik Tunai"** (permintaan user
   24 Des 2026 11:09 WIB, rilis yang sama). Ditambah ke
   `AppConstants.metodePembayaran` sesudah Gestun; daftar akhir:
   Cash, Transfer Bank, Gestun, Tarik Tunai, QR, Credit Card,
   Paylater. `AppConstants.bankListForMethod('Tarik Tunai')`
   mengembalikan `daftarBankTransfer` lengkap yang sama seperti
   Transfer Bank (Danamon, BCA, Mandiri, MNC, SeaBank, BRI, OVO,
   Dana, GoPay) — BUKAN tiga bank Gestun; kasusnya ditulis
   eksplisit di switch. Form tidak perlu diubah: field Bank Asal
   muncul untuk semua metode non-Cash, Bank Tujuan tetap khusus
   pengeluaran + Transfer Bank, dan berpindah metode mereset bank
   ke pilihan pertama daftar metode baru (perilaku yang sudah ada,
   lewat `validBankOrFirst`). Bank terpilih tersimpan ke
   `detailBank` yang sama; skema data/sinkronisasi tidak berubah.
5. **Bank Tujuan untuk Credit Card** (permintaan user 24 Des 2026
   11:12 WIB, batch yang sama). Helper murni baru
   `AppConstants.destinationBankListForMethod(metode)` di
   `lib/models.dart`: Transfer Bank → `daftarBankTransfer` lengkap
   (seperti sebelumnya), Credit Card → [BCA, MNC, Danamon] (tiga
   bank yang sama seperti Gestun, memakai konstanta
   `daftarBankGestun`), metode lain → kosong. Helper
   `validDestinationBankOrFirst(metode, bank)` mereset nilai tidak
   valid ke pilihan pertama ('' bila metode tanpa bank tujuan).
   Form (`transaction_form_screen.dart`): field Bank Tujuan muncul
   untuk pengeluaran + metode yang daftar tujuannya tidak kosong
   (Transfer Bank dan Credit Card); sisi pemasukan tidak ada Bank
   Tujuan, mengikuti pola Transfer Bank sebelumnya. Nilai tersimpan
   ke `tujuanBank` yang sudah ada — skema data/sinkronisasi tidak
   berubah; baris transaksi (`widgets.dart`) sudah menampilkan
   `detailBank ➔ tujuanBank` bila tujuan terisi, jadi Credit Card
   otomatis tampil. Berpindah metode/jenis dan membuka edit
   menormalisasi bank tujuan (transaksi Credit Card lama yang
   `tujuanBank`-nya kosong terisi BCA, pilihan pertama). Catatan:
   Bank Asal Credit Card TIDAK berubah — tetap daftar kartu yang
   sudah ada (Mastercard, Visa Card, BCA Card, UnionPay, Amex),
   bukan daftar bank lengkap.
6. **Tidak berubah:** transaksi lama, anggaran yang sudah diatur,
   tema, sinkronisasi. Tanpa dependensi baru; `android/`,
   `.github/`, `assets/` tidak disentuh.
7. **Test:** tes baru di `test/gestun_investasi_test.dart` —
   kategori pengeluaran memuat Top Up Flazz dengan Lainnya tetap
   terakhir; gaya Top Up Flazz terpetakan (ikon contactless,
   warna biru tua, bukan fallback, berbeda dari Transportasi);
   Tarik Tunai ada di daftar metode sesudah Gestun dan
   `bankListForMethod`-nya sama persis dengan daftar bank
   transfer (bukan daftar Gestun); reset bank tidak valid saat
   pindah dari/ke Tarik Tunai; `destinationBankListForMethod` per
   metode (Transfer Bank lengkap, Credit Card persis
   [BCA, MNC, Danamon], metode lain kosong) dan reset bank tujuan
   tidak valid.
8. **Versi:** `2.9.49+19` (versionName 2.9.49, versionCode 19 —
   naik dari 18, menimpa 2.9.48+18 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama).
## 2.9.50 (24 Des 2026 — metode Gestun pindah ke Pengeluaran)

1. **Laporan user 24 Des 2026** (screenshot HP): "Metode gestun nya
   masuk dalam pemasukan bukan pengeluaran, pindahkan". Akar
   penyebab: daftar metode pembayaran sebelumnya satu daftar bersama
   (`AppConstants.metodePembayaran`) untuk kedua jenis transaksi,
   jadi Gestun tampil di Pemasukan juga.
2. **Daftar metode dipisah per jenis** di `lib/models.dart`:
   `metodePembayaranPengeluaran` (Cash, Transfer Bank, Gestun,
   Tarik Tunai, QR, Credit Card, Paylater) dan
   `metodePembayaranPemasukan` (sama, tanpa Gestun), plus helper
   `metodePembayaranForJenis(jenis)`. Gestun kini hanya di
   Pengeluaran; metode lain di kedua sisi tidak berubah.
3. **Form** (`lib/screens/transaction_form_screen.dart`): dropdown
   metode memakai daftar sesuai jenis (`_metodeList`). Gestun di
   Pengeluaran berperilaku sama seperti sebelumnya: Bank Asal
   hanya BCA/MNC/Danamon, tanpa Bank Tujuan. Pindah jenis ke
   Pemasukan saat Gestun terpilih mereset metode ke pilihan
   pertama Pemasukan (Cash) dan bank asal mengikuti metode baru.
4. **Transaksi lama aman:** transaksi pemasukan + Gestun yang
   sempat tercatat tetap tampil dan bisa dibuka edit — metode
   tersimpan ditampilkan apa adanya di urutan pertama daftar
   (bank asal tetap tiga bank Gestun) dan tersimpan ulang sama;
   begitu user memilih metode lain, Gestun hilang dari daftar
   Pemasukan. Skema data/sinkronisasi tidak berubah.
5. **Catatan Update** entri "Version 2.9.50 (Terbaru)" ditambah di
   `lib/screens/more_screen.dart`, penanda (Terbaru) berpindah
   dari 2.9.49.
6. **Tes:** `test/gestun_investasi_test.dart` disesuaikan (referensi
   daftar metode kini daftar pengeluaran) + 1 tes baru: Gestun ada
   di metode pengeluaran, tidak ada di metode pemasukan, metode
   lain sama di kedua sisi.
7. **Versi:** `2.9.50+20` (versionName 2.9.50, versionCode 20 —
   naik dari 19, menimpa 2.9.49+19 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama).
## 2.9.51 (24 Des 2026 — Gestun kategori Pemasukan, bukan metode)

1. **Koreksi user 24 Des 2026 12:31 WIB:** Gestun yang benar adalah
   KATEGORI Pemasukan bernama "Gestun" (bukan metode pembayaran),
   metode pembayarannya Transfer Bank, Bank Asal seperti yang lain
   (daftar bank lengkap). Gestun sebagai metode pembayaran di
   Pengeluaran dihapus karena salah tempat (penempatan 2.9.48–2.9.50).
2. **Kategori:** `'Gestun'` ditambah ke
   `AppConstants.kategoriPemasukan` di `lib/models.dart` sebelum
   `'Lainnya'` — urutan akhir: Gaji, Bonus, Hasil Usaha, Investasi,
   Gestun, Lainnya (Lainnya tetap terakhir). Ikon berwarna di
   `lib/category_style.dart`: `Icons.credit_card_rounded`, ungu
   `0xFF7C3AED` — berbeda dari hijau Gaji, kuning Bonus, teal Hasil
   Usaha, lime Investasi, slate Lainnya.
3. **Metode pembayaran:** `'Gestun'` dihapus dari
   `metodePembayaranPengeluaran` (pemasukan sudah tanpa Gestun sejak
   2.9.50). Daftar metode kedua sisi kini sama persis: Cash,
   Transfer Bank, Tarik Tunai, QR, Credit Card, Paylater. Kasus
   Gestun di `bankListForMethod` dibersihkan; konstanta tiga bank
   diganti nama `daftarBankGestun` → `daftarBankTujuanCreditCard`
   karena kini hanya dipakai Bank Tujuan Credit Card
   ([BCA, MNC, Danamon], tetap jalan seperti sebelumnya).
4. **Alur form** (`lib/screens/transaction_form_screen.dart`):
   Pemasukan → Kategori Gestun → Metode Transfer Bank → Bank Asal
   daftar bank lengkap + Bank Tujuan muncul seperti Transfer Bank
   biasa. Untuk itu Bank Tujuan Transfer Bank kini tampil di kedua
   jenis (sebelumnya hanya pengeluaran); Bank Tujuan Credit Card
   tetap hanya pengeluaran. Tidak ada logika khusus kategori yang
   menghalangi Gestun.
5. **Transaksi lama aman:** transaksi bermetode Gestun yang sempat
   tercatat di 2.9.48–2.9.50 tetap tampil dan bisa dibuka edit —
   metode tersimpan ditampilkan apa adanya di urutan pertama
   dropdown (pola metode tak dikenal yang sudah ada), dan
   `bankListForMethod('Gestun')` jatuh ke daftar bank transfer
   lengkap sehingga bank asal tersimpan (BCA/MNC/Danamon) tetap
   valid. Skema data/sinkronisasi tidak berubah.
6. **Catatan Update** entri "Version 2.9.51 (Terbaru)" ditambah di
   `lib/screens/more_screen.dart` (menjelaskan Gestun kini kategori
   Pemasukan), penanda (Terbaru) berpindah dari 2.9.50.
7. **Tes:** `test/gestun_investasi_test.dart` disesuaikan —
   kategoriPemasukan memuat Gestun dengan Lainnya tetap terakhir dan
   Gestun bukan kategori pengeluaran; gaya ikon Gestun terpetakan
   (kartu kredit ungu, bukan fallback, berbeda dari kategori
   pemasukan lain); Gestun tidak ada di daftar metode kedua sisi
   (kedua daftar sama persis); Bank Tujuan Credit Card tetap
   [BCA, MNC, Danamon]; bank asal transaksi lama bermetode Gestun
   tetap valid. Tes lama yang mengasumsikan Gestun metode pembayaran
   dihapus/diubah.
8. **Versi:** `2.9.51+21` (versionName 2.9.51, versionCode 21 —
   naik dari 20, menimpa 2.9.50+20 tanpa uninstall; package
   `com.dasboardreports.app` dan label `DasboardReports` TIDAK
   berubah, keystore release permanen sama). Tanpa dependensi baru;
   `android/`, `.github/`, `assets/` tidak disentuh; tidak ada
   file/data yang dihapus (hanya entri metode Gestun, atas
   permintaan eksplisit user).
## 2.9.53 (26 Des 2026 — ID profil #XXXX di samping nama)

1. **Permintaan user 26 Des 2026:** di samping nama profil tambahkan
   ID agar tidak tertukar bila ada dua nama sama (mis. dua "Daniel").
   Catatan: ID profil awalnya digabung ke 2.9.52, tetapi 2.9.52
   (Kunci Backup Google Sheets) ternyata sudah terilis ke GitHub
   (release v2.9.52 build 50) dari sesi lain, jadi ID profil menjadi
   rilis sendiri 2.9.53+23 sesudahnya. Entri Catatan Update
   dipisah: 2.9.53 (Terbaru) berisi poin ID profil saja, entri
   2.9.52 kehilangan penanda (Terbaru) dan poin ID profil (poin
   Kunci Backup tetap).
2. **Format ID:** tampil `#XXXX` — 4 karakter huruf besar + angka
   tanpa karakter ambigu 0/O/1/I (alfabet
   `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`), mis. `Daniel #A3F9`. Yang
   disimpan 4 karakternya saja; `#` hanya tampilan. Logika murni di
   `lib/profile_id.dart` (pembuatan dengan sumber acak yang bisa
   diinjeksi, validasi format, pemilihan unik dari daftar terpakai —
   bentrok dibuat ulang sampai unik).
3. **Penyimpanan lokal saja:** SharedPreferences kunci
   `profile_id_<profil>` (pola sama seperti PIN/anggaran). Skema
   sinkronisasi Supabase/Google Sheets TIDAK berubah.
4. **Pemberian ID:** profil lama yang belum punya ID diberi otomatis
   saat aplikasi versi ini pertama jalan (`AppState.init` →
   `_ensureProfileIds`, juga di `reload` untuk profil yang muncul
   dari sinkronisasi); profil baru diberi saat dibuat
   (`createProfile`). ID dijamin unik di antara profil di perangkat
   itu dan stabil — tidak berubah saat aplikasi dibuka ulang.
5. **Rename/hapus/Hapus Data:** ganti nama profil memindahkan ID
   (`PrefsHelper.moveProfileId`, ID tidak berubah); hapus profil
   ikut menghapus ID-nya (`removeProfileId`); "Hapus Data"
   me-reset semua kunci `profile_id_` lewat `clearDataPreferences`.
6. **Tampilan:** ID tampil di samping nama profil aktif di header
   Beranda (teks lebih kecil/redup, `mutedTextColor`), di setiap
   baris daftar profil pada layar Manajemen Profil, dan di samping
   label ubah nama profil aktif di layar yang sama. Mode gelap
   terbaca.
7. **Tes:** `test/profile_id_test.dart` (6 tes) — format #XXXX,
   tanpa karakter ambigu, acak sungguhan selalu sah, unik terhadap
   daftar terpakai termasuk saat acak pertama bentrok, 100 ID
   berturutan tanpa bentrok, tampilan stabil.
8. **Versi:** `2.9.53+23` (package `com.dasboardreports.app` dan
   label `DasboardReports` TIDAK berubah). Catatan Update entri
   baru "Version 2.9.53 (Terbaru)" berisi poin ID profil saja;
   entri 2.9.52 tanpa penanda dan tanpa poin ID; penanda (Terbaru)
   tetap satu. Tanpa dependensi baru; `android/`, `.github/`,
   `assets/` tidak disentuh; tidak ada file/data yang dihapus.
