plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

// Preview and store installs must never share a data directory or an upgrade path.
// Both release artifacts are unsigned here. Sign the APK with apksigner for a
// private test and the AAB with the owner's upload key outside Gradle.
val checkBuild = providers.environmentVariable("AGAH_CHECK").orNull == "1"
val pilotBuild = providers.environmentVariable("AGAH_PILOT").orNull == "1"
val mintBuild = providers.environmentVariable("AGAH_MINT").orNull == "1"
val previewBuild = providers.environmentVariable("AGAH_PREVIEW").orNull == "1"

android {
    namespace = "com.agah.agah"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.agah.agah"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["agahName"] = "آگاه | Agah"
    }

    buildTypes {
        debug {
            applicationIdSuffix = ".dev"
            manifestPlaceholders["agahName"] = "AGAH Dev"
        }
        release {
            signingConfig = null
            if (checkBuild) {
                applicationIdSuffix = ".check130"
                manifestPlaceholders["agahName"] = "آگاه | Agah (Test)"
                versionNameSuffix = "-check"
            } else if (pilotBuild) {
                applicationIdSuffix = ".pilot"
                versionNameSuffix = "-pilot"
                manifestPlaceholders["agahName"] = "AGAH Pilot"
            } else if (mintBuild) {
                applicationIdSuffix = ".mint"
                versionNameSuffix = "-mint"
                manifestPlaceholders["agahName"] = "AGAH Mint"
            } else if (previewBuild) {
                applicationIdSuffix = ".preview"
                versionNameSuffix = "-preview"
                manifestPlaceholders["agahName"] = "AGAH Test"
            }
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
