# Aturan ProGuard/R8 untuk DasboardReport (rilis 2.9.33).
#
# google_mlkit_text_recognition mereferensikan paket bahasa opsional
# ML Kit (Cina, Devanagari, Jepang, Korea) yang TIDAK ikut di dependensi
# dasar — R8 gagal (minifyReleaseWithR8) karena kelas-kelas itu "hilang".
# Aturan ini persis yang dihasilkan AGP di
# build/app/outputs/mapping/release/missing_rules.txt saat build pertama
# gagal. Paket bahasa itu memang tidak dipakai (scan struk Latin saja),
# jadi -dontwarn aman; jangan -keep, supaya R8 tetap bisa membuangnya.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
