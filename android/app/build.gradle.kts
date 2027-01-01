plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val reviewKeystorePath: String? = System.getenv("REVIEW_KEYSTORE_PATH")
val reviewKeystorePassword: String? = System.getenv("REVIEW_KEYSTORE_PASSWORD")
val productionKeystorePath: String? = System.getenv("PRODUCTION_KEYSTORE_PATH")
val productionKeystorePassword: String? = System.getenv("PRODUCTION_KEYSTORE_PASSWORD")

android {
    namespace = "com.lyndonbot.zen_monkey"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications schedules notifications through Java 8+
        // date/time APIs, which require core library desugaring on older
        // Android versions even when only inexact schedules are used.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.lyndonbot.zen_monkey"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Required by flutter_local_notifications' desugared scheduling path.
        multiDexEnabled = true
    }

    signingConfigs {
        if (!reviewKeystorePath.isNullOrBlank()) {
            create("review") {
                storeFile = file(reviewKeystorePath)
                storePassword = reviewKeystorePassword
                keyAlias = "review"
                keyPassword = reviewKeystorePassword
            }
        }
        if (!productionKeystorePath.isNullOrBlank()) {
            create("production") {
                storeFile = file(productionKeystorePath)
                storePassword = productionKeystorePassword
                keyAlias = "production"
                keyPassword = productionKeystorePassword
            }
        }
    }

    buildTypes {
        // Review builds are profile-mode so they can carry the tooling INTERNET
        // permission allowed by D-34/D-35. Use the stable review key when supplied.
        getByName("profile") {
            if (!reviewKeystorePath.isNullOrBlank()) {
                signingConfig = signingConfigs.getByName("review")
            }
        }
        release {
            // Local release builds fall back to debug signing. Release workflows
            // require PRODUCTION_KEYSTORE_* so stable production artifacts are signed
            // with the production key instead.
            signingConfig = if (!productionKeystorePath.isNullOrBlank()) {
                signingConfigs.getByName("production")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // flutter_local_notifications 22.x requires core library desugaring.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
