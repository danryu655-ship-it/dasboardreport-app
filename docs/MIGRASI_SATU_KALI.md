# Migrasi satu kali — DasboardReport v2.9.32 → v2.9.33 (rilis stabil)

> Disusun 1 Des 2026, sebelum APK release baru dipasang. **JANGAN uninstall
> APK lama sebelum SEMUA langkah "Sebelum uninstall" dicentang.**

## Kenapa harus satu kali uninstall

APK lama (v2.9.32) ditandatangani debug keystore GitHub Actions yang
hilang — tiap runner memakai key berbeda. APK baru (v2.9.33) memakai
keystore release permanen baru (fingerprint SHA-256
`05:48:F9:FC:13:A1:1D:D1:C7:8F:E6:71:6E:E1:2F:69:47:60:EF:29:89:15:6D:4A:68:0C:39:B6:CC:F3:BF:8B`,
valid s.d. 18 Apr 2054). Android menolak menimpa APK bila tanda tangan
berbeda, jadi update pertama ini harus uninstall dulu. Setelah itu,
update berikutnya (keystore yang sama) tinggal menimpa dan data aman.

Peringatan: sync Supabase memakai auth anonim per instalasi. Uninstall
menghapus sesi anonim itu; install baru mendapat `user_id` baru dan
**tidak bisa menarik data `user_id` lama**, walau status sebelumnya
"Tersinkron". Jadi data harus diselamatkan lewat file, bukan lewat sync.

## Sebelum uninstall — di APK lama (v2.9.32)

1. Buka **Beranda**, catat: jumlah transaksi terbaru, saldo, dan profil
   aktif (mis. Daniel). Screenshot layar ini.
2. Buka **Ekspor Dokumen**. Pastikan **Jenis Laporan: Semua**,
   **Dari: 1 Agu 2026, Sampai: 1 Des 2026** (atau tanggal terakhir
   transaksi). Perhatian: rentang 1–31 Agu saja TIDAK mencakup transaksi
   18 Okt — itu sebabnya export Agustus terasa "tidak ada hasil".
   Di bawah tanggal harus tertulis jumlah transaksi ditemukan (> 0).
3. **Ekspor Data → Excel (CSV)** untuk Semua. Di APK lama file hanya
   keluar lewat lembar berbagi — pilih simpan ke Drive / WhatsApp ke
   diri sendiri / Files. Pastikan file CSV benar-benar ada dan bisa
   dibuka (kolom `Tanggal,Keterangan,Kategori,Metode,Jenis,Nominal`).
4. Ulangi langkah 2–3 untuk **Jenis Laporan: Utang** (file CSV utang,
   kolom `Tanggal,Partner,Jenis,Nominal,Keterangan,Status`).
5. **Backup ke Google Sheets** dari layar yang sama. Arsip lengkap ini
   mencakup transaksi, tagihan, utang-piutang, profil, dan log — simpan
   sebagai cadangan kedua, terutama untuk **tagihan (bills), karena
   tagihan TIDAK ikut file CSV**.
6. Catat tagihan aktif dari layar Tagihan (nama, nominal, tempo) —
   screenshot atau tulis, untuk input ulang bila perlu.
7. Pastikan status **Sinkronisasi Cloud: Tersinkron**.

Baru lanjut bila file CSV transaksi + CSV utang sudah ada di luar
aplikasi dan bisa dibuka. Bila export di APK lama tetap diam (bug yang
sudah diperbaiki di 2.9.33 tapi belum ada di HP), JANGAN uninstall dulu
— laporkan ke Rias, cari jalan penyelamatan lain (mis. export dari
Supabase Table Editor / Sheet).

## Pasang APK baru (v2.9.33, release)

1. Uninstall DasboardReport lama.
2. Install `app-release-2.9.33.apk` (tanda tangan baru, versionCode 2).
3. Buka aplikasi, buat profil dengan **nama yang sama persis** seperti
   dulu (mis. Daniel).

## Setelah install — kembalikan data

1. **Lainnya → Import Excel** → pilih file CSV transaksi → tekan tombol
   impor → tunggu centang → "Lihat Data".
2. Ulangi untuk file CSV utang.
3. Periksa **Beranda**: jumlah transaksi + saldo harus sama dengan
   catatan langkah 1. Periksa **Riwayat** dan **Utang Piutang**.
4. Input ulang tagihan dari catatan / Sheet (langkah 6 di atas).
5. Buka **Ekspor Dokumen** di APK baru dan coba export Excel satu kali:
   file harus langsung tersimpan di folder **Download** HP
   ("Tersimpan di Download: ...") — ini fitur baru 2.9.33.
6. Cek **Sinkronisasi Cloud**: setelah import, data baru akan tersinkron
   dengan `user_id` instalasi baru.

## Setelah migrasi ini selesai

Update berikutnya tidak perlu uninstall lagi: keystore release sudah
tetap, versionCode naik tiap rilis, dan data SQLite + SharedPreferences
aman saat menimpa.
