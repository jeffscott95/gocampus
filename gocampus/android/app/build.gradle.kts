plugins {
    id("com.android.application")

    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration

    id("kotlin-android")

    // The Flutter Gradle Plugin must be applied after the Android and Kotlin plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.gocampus"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // ============================================================
    // JAVA + CORE LIBRARY DESUGARING
    // ============================================================

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17

        // Nécessaire pour flutter_local_notifications
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    // ============================================================
    // CONFIGURATION DE L'APPLICATION
    // ============================================================

    defaultConfig {
        applicationId = "com.example.gocampus"

        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // ============================================================
    // RELEASE
    // ============================================================

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// ================================================================
// FLUTTER
// ================================================================

flutter {
    source = "../.."
}

// ================================================================
// DÉPENDANCES
// ================================================================

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}