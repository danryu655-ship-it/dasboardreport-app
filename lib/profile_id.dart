import 'dart:math';

/// ID profil pendek (2.9.52) — penanda unik per profil supaya dua
/// profil bernama sama (mis. dua "Daniel") tidak tertukar.
///
/// Format tampil `#XXXX`: 4 karakter huruf besar + angka, TANPA
/// karakter ambigu 0/O/1/I. Yang disimpan adalah 4 karakternya saja
/// (tanpa `#`); tanda `#` hanya untuk tampilan.
///
/// Logika murni — penyimpanan ada di PrefsHelper (`profile_id_<profil>`,
/// lokal saja, tidak ikut sinkronisasi Supabase/Google Sheets).

/// Alfabet ID: A–Z tanpa I dan O, angka 2–9 (tanpa 0 dan 1).
const String profileIdAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Panjang ID (tanpa tanda `#`).
const int profileIdLength = 4;

/// Buat satu ID acak (4 karakter, tanpa `#`).
///
/// [nextInt] bisa diinjeksi untuk tes; default memakai [Random.secure].
String generateProfileId({int Function(int max)? nextInt}) {
  final pick = nextInt ?? Random.secure().nextInt;
  final buf = StringBuffer();
  for (var i = 0; i < profileIdLength; i++) {
    buf.write(profileIdAlphabet[pick(profileIdAlphabet.length)]);
  }
  return buf.toString();
}

/// Apakah [id] format ID yang sah (4 karakter dari alfabet, tanpa `#`)?
bool isValidProfileId(String? id) {
  if (id == null || id.length != profileIdLength) return false;
  for (final ch in id.split('')) {
    if (!profileIdAlphabet.contains(ch)) return false;
  }
  return true;
}

/// Buat ID yang belum dipakai di [usedIds] — bila hasil acak bentrok,
/// buat ulang sampai unik.
String uniqueProfileId(
  Set<String> usedIds, {
  int Function(int max)? nextInt,
}) {
  var id = generateProfileId(nextInt: nextInt);
  while (usedIds.contains(id)) {
    id = generateProfileId(nextInt: nextInt);
  }
  return id;
}

/// Bentuk tampil ID: `A3F9` -> `#A3F9`. ID kosong/tidak sah -> ''.
String displayProfileId(String? id) => isValidProfileId(id) ? '#$id' : '';
