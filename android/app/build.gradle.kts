import java.io.File
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------
// Signing release — UPDATE AMAN (2.9.33, lihat docs/UPDATE_AMAN.md).
// ---------------------------------------------------------------------------
// Dulu build release memakai signingConfig debug, dan build debug di GitHub
// Actions memakai debug keystore baru di tiap runner — akibatnya APK baru
// bisa DITOLAK saat install menimpa APK lama (tanda tangan tidak cocok),
// dan bila pengguna terpaksa uninstall dulu, database SQLite lokal hilang.
//
// Sekarang: bila keystore release tersedia, build release ditandatangani
// dengan keystore TETAP itu, sehingga update berikutnya tinggal menimpa
// (versionCode naik tiap rilis) dan data SQLite + SharedPreferences aman.
//
// Keystore dibaca dari, sesuai urutan:
//   1. android/key.properties (lokal, format Flutter standar), atau
//   2. android/keystore.properties, atau
//   3. environment variable (dipakai CI — lihat .github/workflows/).
// Isi key.properties (JANGAN commit file ini — sudah di .gitignore):
//   storePassword=<password keystore>
//   keyPassword=<password key>
//   keyAlias=<alias, mis. dasboardreport>
//   storeFile=<path ke file .keystore, relatif terhadap folder android/>
// Di CI, workflow (bila sudah dibuat) men-decode secret
// ANDROID_KEYSTORE_BASE64 ke file android/release.keystore dan menulis
// key.properties dari Secrets.
// PENTING (2026-12-01): JANGAN buat keystore BARU dan JANGAN alihkan
// workflow ke build release dulu. APK yang terpasang di HP user
// ditandatangani debug keystore dari runner GitHub Actions — dan tiap
// runner memakai key BERBEDA (terbukti: 7 APK lama punya 7 fingerprint
// SHA-256 berbeda, semua CN=Android Debug; private key-nya tidak ada di
// repo, tidak ada di Secrets, dan tidak bisa dipulihkan dari file APK).
// Keystore baru = tanda tangan beda = Android menolak timpa = pengguna
// harus uninstall = data SQLite hilang. Lihat docs/UPDATE_AMAN.md.
// Config di bawah ini hanya SIAP PAKAI: bila keystore yang SAMA dengan
// APK terpasang ditemukan/disediakan user (mis. debug.keystore dari
// mesin yang dulu membangun APK itu), config ini akan memakainya.
// Bila keystore TIDAK ditemukan, build release lokal tetap jalan dengan
// signing debug (untuk pengembangan saja).
// ---------------------------------------------------------------------------
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
    .takeIf { it.exists() }
    ?: rootProject.file("keystore.properties").takeIf { it.exists() }
if (keystorePropertiesFile != null) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

fun signingProp(name: String): String? =
    keystoreProperties.getProperty(name)
        ?: System.getenv(name)
        // Nama env CI (lihat workflow build-apk.yml).
        ?: when (name) {
            "storePassword" -> System.getenv("KEYSTORE_PASSWORD")
            "keyPassword" -> System.getenv("KEY_PASSWORD")
            "keyAlias" -> System.getenv("KEY_ALIAS")
            else -> null
        }

val releaseKeystoreFile = signingProp("storeFile")
    ?.let { rootProject.file(it) }
    ?: System.getenv("ANDROID_KEYSTORE_PATH")?.let { File(it) }
val hasReleaseSigning = releaseKeystoreFile?.exists() == true &&
    signingProp("storePassword") != null &&
    signingProp("keyAlias") != null &&
    signingProp("keyPassword") != null

android {
    namespace = "com.dasboardreports.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.dasboardreports.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseSigning) {
                storeFile = releaseKeystoreFile
                storePassword = signingProp("storePassword")
                keyAlias = signingProp("keyAlias")
                keyPassword = signingProp("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Keystore yang sama dengan APK terpasang bila ada; fallback
            // debug HANYA untuk build lokal pengembangan. JANGAN rilis
            // APK dengan keystore baru sebelum key lama dipastikan
            // (lihat docs/UPDATE_AMAN.md).
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // R8 minify aktif di build release (default plugin Flutter).
            // proguard-rules.pro menekan warning kelas bahasa opsional
            // ML Kit yang tidak ikut dependensi (lihat file itu) —
            // tanpanya minifyReleaseWithR8 gagal (2026-12-01).
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}
