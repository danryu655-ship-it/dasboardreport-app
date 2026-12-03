# QRIS Crash Fix — DasboardReport 2.9.32

**Laporan user:** 2026-11-06 ~23:43 WIB — layar merah "Bad state: No element"
saat input transaksi dengan metode pembayaran QRIS.
**Perbaikan selesai:** 2026-11-07 ~00:56 WIB. Versi baru: **2.9.32+1**.

## Penyebab

Di `lib/screens/transaction_form_screen.dart`, `_bankList` mengembalikan
daftar **kosong** (`const []`) untuk metode apa pun selain Transfer Bank /
Credit Card / Paylater — termasuk **QR**. Sementara itu, bagian "Bank asal"
ditampilkan untuk semua metode selain Cash, dan memanggil `_bankList.first`
pada daftar kosong → `StateError: Bad state: No element` → layar merah.

Di aplikasi web, perilakunya berbeda (dan benar): metode lain memakai
`daftarBankTransfer` sebagai daftar bank default (index.html ~2903).

## Perbaikan (3 perubahan, `transaction_form_screen.dart`)

1. `_bankList` default → `AppConstants.daftarBankTransfer` (cerminan web).
   Metode QR/QRIS sekarang menampilkan daftar bank transfer (Danamon, BCA,
   Mandiri, dst.) sebagai "Bank asal".
2. Saat ganti metode, `_detailBank` langsung diisi opsi pertama daftar baru
   (cerminan perilaku select web) — jadi yang tampil = yang tersimpan.
3. `_dropdown()` diberi guard: daftar kosong tidak lagi melempar, tapi
   menampilkan "—". Pertahanan lapis kedua bila ada metode baru tanpa daftar.

## Regression test baru

`test/transaction_form_qr_test.dart` (2 test):

1. Memilih metode QR tidak crash dan menampilkan daftar bank (Danamon).
2. Simpan transaksi QR menyimpan bank asal (metode `QR`, detailBank
   `Danamon`, nominal 50000).

**Hasil: 85/85 test lolos** (83 sebelumnya + 2 baru). `flutter analyze`:
No issues found.

### Catatan pola test (untuk test form berikutnya)

- Setup async sungguhan (init AppState, akses DB sqflite-ffi) **wajib**
  dibungkus `tester.runAsync(...)` — tanpa itu, `await` di badan test
  menggantung karena reply isolate tidak terkirim di zona fake-async.
- Setelah tap yang memicu tulis DB, selingi jeda nyata + pump
  (`runAsync(Future.delayed(200ms))` + `pump(100ms)`, ulang sampai kondisi
  terpenuhi) — pola `waitGone` di debt test.
- `pumpAndSettle` tidak bisa dipakai saat ada TextField yang fokus
  (kursor berkedip membuatnya timeout); pakai pump eksplisit, dan majukan
  jam fake 3 detik di akhir agar timer debounce sync 2 detik selesai
  (kalau tidak, framework protes "Timer is still pending").

## Rilis 2.9.32

- `pubspec.yaml`: `2.9.31+1` → `2.9.32+1`.
- `.github/workflows/build-apk.yml`: tag `debug-2.9.31-…` →
  `debug-2.9.32-${{ github.run_number }}` (build berikutnya = **-21**).

**File upload:** `~/workspace/dasboardreport-qris-fix-2.9.32.zip` (4 file,
struktur sesuai repo):

- `lib/screens/transaction_form_screen.dart`
- `test/transaction_form_qr_test.dart`
- `pubspec.yaml`
- `.github/workflows/build-apk.yml`

**Cara upload (user, via GitHub web UI):** ekstrak ZIP di PC → di repo
`dasboardreport-app`, upload ke-4 file ke lokasi masing-masing (Add file →
Upload files) → commit → tunggu Actions selesai → install APK dari release
`debug-2.9.32-21` → ulangi input transaksi QRIS.

## Catatan lingkungan test (VM ini)

- Test sqflite-ffi butuh `libsqlite3.so`; VM ini hanya punya
  `libsqlite3.so.0`. Perintah pemulihan (hilang tiap VM diganti):
  `sudo ln -sf /usr/lib/x86_64-linux-gnu/libsqlite3.so.0 /usr/lib/x86_64-linux-gnu/libsqlite3.so && sudo ldconfig`.
- Selama diagnosis ini VM sempat diganti sekali (symlink hilang di
  tengah jalan, ditandai error sqlite yang sama saat test jalan).
