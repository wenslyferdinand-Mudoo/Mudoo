import com.google.gms.googleservices.GoogleServicesPlugin.MissingGoogleServicesStrategy

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android") version "2.1.0"
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")  // Plugin Firebase
}

repositories {
    google()
    mavenCentral()
    maven { url = uri("https://jitpack.io") }
}

val releaseSigningValues = listOf(
    System.getenv("ANDROID_KEYSTORE_PATH"),
    System.getenv("ANDROID_KEYSTORE_PASSWORD"),
    System.getenv("ANDROID_KEY_ALIAS"),
    System.getenv("ANDROID_KEY_PASSWORD")
)
val hasAnyReleaseSigningValue = releaseSigningValues.any { !it.isNullOrBlank() }
val hasCompleteReleaseSigning = releaseSigningValues.all { !it.isNullOrBlank() }
val allowDebugReleaseSigning = System.getenv("MUDOO_ALLOW_DEBUG_RELEASE_SIGNING") == "true"
val releaseTaskRequested = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}

// Keep ordinary Debug builds usable without production signing material.
// Fail closed only when a Release variant is actually requested.
if (releaseTaskRequested) {
    require(!hasAnyReleaseSigningValue || hasCompleteReleaseSigning) {
        "Incomplete Android release signing environment. Provide all signing values through protected CI secrets."
    }
    require(hasCompleteReleaseSigning || allowDebugReleaseSigning) {
        "Release signing secrets are required. Set MUDOO_ALLOW_DEBUG_RELEASE_SIGNING=true only for non-distribution CI validation."
    }
}

android {
    // noinspection SpellCheckingInspection
    namespace = "com.mudoo.player"
    compileSdk = 36

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.mudoo.player"
        // MediaPipe Tasks GenAI requires Android API 28 or newer.
        minSdk = maxOf(flutter.minSdkVersion, 28)
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true

        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a")
        }
    }

    signingConfigs {
        create("mudooRelease") {
            if (hasCompleteReleaseSigning) {
                storeFile = file(System.getenv("ANDROID_KEYSTORE_PATH")!!)
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            // Debug signing is retained only for non-publishing CI/local builds.
            // Protected distribution/release jobs must inject the production keystore.
            signingConfig = if (hasCompleteReleaseSigning) {
                signingConfigs.getByName("mudooRelease")
            } else {
                signingConfigs.getByName("debug")
            }
        }
        debug {
            applicationIdSuffix = ".diag"
            resValue("string", "app_name", "Mudoo Diagnostic")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }

    buildFeatures {
        buildConfig = true
    }

    androidResources {
        ignoreAssetsPattern = "!.svn:!.git:!.ds_store:!*.scc:.*:!CVS:!thumbs.db:!picasa.ini:!*~"
    }

    packaging {
        jniLibs {
            pickFirsts += listOf(
                "lib/arm64-v8a/libc++_shared.so",
                "lib/armeabi-v7a/libc++_shared.so"
            )
        }
    }

    lint {
        disable += listOf("InvalidPackage")
        abortOnError = false
        checkReleaseBuilds = false
    }
}

flutter {
    source = "../.."
}

// The isolated .diag debug variant intentionally has no Firebase client.
// Release keeps the existing registered Firebase app configuration under src/release.
googleServices {
    missingGoogleServicesStrategy = MissingGoogleServicesStrategy.IGNORE
}

dependencies {
    implementation("androidx.multidex:multidex:2.0.1")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")

    implementation(platform("com.google.firebase:firebase-bom:34.11.0"))
    implementation("com.google.firebase:firebase-auth")

    // Keep on-device Gemma inference pinned and local.
    implementation("com.google.mediapipe:tasks-genai:0.10.27")

    testImplementation("junit:junit:4.13.2")
}
