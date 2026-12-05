import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // Flutter Gradle Plugin harus dipasang setelah plugin Android & Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

// Konfigurasi signing dibaca dari android/key.properties (dibuat oleh CI / developer).
// File key.properties & keystore TIDAK boleh di-commit.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore =
    keystorePropertiesFile.exists() &&
        run {
            keystoreProperties.load(FileInputStream(keystorePropertiesFile))
            !keystoreProperties.getProperty("storeFile").isNullOrBlank()
        }

android {
    namespace = "com.sekolah.smartabsen"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.sekolah.smartabsen"
        // google_mlkit_face_detection & camera butuh minSdk >= 21; template stable memakai 24.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKeystore) {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Tanpa key.properties (mis. build lokal pertama) fallback ke debug key
            // supaya `flutter run --release` tetap bisa dicoba.
            signingConfig =
                if (hasReleaseKeystore) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
