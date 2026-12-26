import com.google.gms.googleservices.GoogleServicesPlugin.MissingGoogleServicesStrategy
import java.util.Properties

val releaseKeyPropertiesFile = rootProject.file("key.properties")
val releaseKeyProperties = Properties().apply {
    if (releaseKeyPropertiesFile.isFile) {
        releaseKeyPropertiesFile.inputStream().use { load(it) }
    }
}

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

android {
    // noinspection SpellCheckingInspection
    namespace = "com.mudoo.player"
    compileSdk = 36
    // ndkVersion = "27.0.12077973"  // Commenté - utilise le NDK par défaut de Flutter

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
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Enable multidex for large app support
        multiDexEnabled = true

        // Configuration optimisée pour Galaxy S9+
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a")
        }
    }

    signingConfigs {
        create("release") {
            if (releaseKeyPropertiesFile.isFile) {
                storeFile = releaseKeyProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = releaseKeyProperties.getProperty("storePassword")
                keyAlias = releaseKeyProperties.getProperty("keyAlias")
                keyPassword = releaseKeyProperties.getProperty("keyPassword")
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
            signingConfig = signingConfigs.getByName("release")
        }
        debug {
            // Variant diagnostique installable aux côtés de l'app normale :
            // applicationId distinct → deux icônes (« Mudoo » / « Mudoo
            // Diagnostic »), données séparées, aucune mise à jour conflictuelle.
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

// A release artifact must never silently fall back to the Android debug key.
tasks.configureEach {
    if (name.contains("Release", ignoreCase = true)) {
        doFirst {
            if (!releaseKeyPropertiesFile.isFile) {
                throw GradleException(
                    "Release signing is not configured. Create android/key.properties " +
                        "locally; never commit the file or keystore."
                )
            }
            val requiredKeys = listOf(
                "storeFile", "storePassword", "keyAlias", "keyPassword"
            )
            val missingKeys = requiredKeys.filter {
                releaseKeyProperties.getProperty(it).isNullOrBlank()
            }
            if (missingKeys.isNotEmpty()) {
                throw GradleException(
                    "Release signing configuration is incomplete: " +
                        missingKeys.joinToString(", ")
                )
            }
        }
    }
}

flutter {
    source = "../.."
}

// La variante debug `.diag` n'a volontairement pas de client Firebase
// (google-services.json vit dans src/release uniquement) — ne pas
// échouer le build debug pour l'absence de configuration.
googleServices {
    missingGoogleServicesStrategy = MissingGoogleServicesStrategy.IGNORE
}

dependencies {
    implementation("androidx.multidex:multidex:2.0.1")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    
    // Firebase Authentication
    implementation(platform("com.google.firebase:firebase-bom:34.11.0"))
    implementation("com.google.firebase:firebase-auth")

    // MediaPipe LLM Inference (Gemma on-device)
    implementation("com.google.mediapipe:tasks-genai:0.10.14")
}
