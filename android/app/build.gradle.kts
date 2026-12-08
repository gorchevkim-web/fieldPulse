import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------
// SIGNING: secrets are NEVER in git.
// Read from (1) environment variables (CI), or (2) android/key.properties (laptop, git-ignored).
// See RELEASE.md > Signing.
// ---------------------------------------------------------------------------
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
fun secret(env: String, prop: String): String? =
    System.getenv(env)?.takeIf { it.isNotBlank() } ?: keyProps.getProperty(prop)

val uploadStoreFile = secret("FP_UPLOAD_KEYSTORE_PATH", "storeFile")
val uploadStorePassword = secret("FP_UPLOAD_KEYSTORE_PASSWORD", "storePassword")
val uploadKeyAlias = secret("FP_UPLOAD_KEY_ALIAS", "keyAlias")
val uploadKeyPassword = secret("FP_UPLOAD_KEY_PASSWORD", "keyPassword")
val hasUploadKey = listOf(uploadStoreFile, uploadStorePassword, uploadKeyAlias, uploadKeyPassword)
    .all { !it.isNullOrBlank() }

android {
    namespace = "com.fieldpulse.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true // per-flavour app name (FieldPulse Dev / Staging / FieldPulse)
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.fieldpulse.app"
        minSdk = 26 // Android 8.0 (brief: Android 8 and up)
        targetSdk = flutter.targetSdkVersion
        // Set by the build script (scripts/build-release.sh -> --build-number). Never edit by hand.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // -----------------------------------------------------------------------
    // ENVIRONMENTS: dev / staging / prod. Different applicationId = all three can be
    // installed side by side on one phone. Different name so testers can tell them apart.
    // API URL per flavour lives in config/<flavor>.json (passed with --dart-define-from-file).
    // -----------------------------------------------------------------------
    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "FieldPulse Dev")
            manifestPlaceholders["usesCleartext"] = "true" // local mock API over http
        }
        create("staging") {
            dimension = "env"
            applicationIdSuffix = ".staging"
            versionNameSuffix = "-stg"
            resValue("string", "app_name", "FieldPulse Staging")
            manifestPlaceholders["usesCleartext"] = "true" // demo: staging points to the local mock
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "FieldPulse")
            manifestPlaceholders["usesCleartext"] = "false" // HTTPS only in production
        }
    }

    signingConfigs {
        if (hasUploadKey) {
            create("release") {
                storeFile = file(uploadStoreFile!!)
                storePassword = uploadStorePassword
                keyAlias = uploadKeyAlias
                keyPassword = uploadKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // R8: shrinks + obfuscates Java/Kotlin code, removes unused resources.
            // The mapping file (build/app/outputs/mapping/prodRelease/mapping.txt) is uploaded
            // to Sentry by scripts/build-release.sh so crash stack traces are readable.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            signingConfig = if (hasUploadKey) {
                signingConfigs.getByName("release")
            } else {
                // Lets `flutter run --release` work on a dev laptop without keys.
                // A prod bundle WITHOUT the real key is blocked below.
                signingConfigs.getByName("debug")
            }
        }
    }
}

// Safety net: never produce a prod release bundle signed with the debug key.
gradle.taskGraph.whenReady {
    val wantsProdRelease = allTasks.any {
        it.name.contains("ProdRelease", ignoreCase = false) &&
            (it.name.startsWith("bundle") || it.name.startsWith("assemble"))
    }
    if (wantsProdRelease && !hasUploadKey) {
        throw GradleException(
            "Prod release needs the upload key. Set FP_UPLOAD_KEYSTORE_PATH, " +
                "FP_UPLOAD_KEYSTORE_PASSWORD, FP_UPLOAD_KEY_ALIAS, FP_UPLOAD_KEY_PASSWORD " +
                "or create android/key.properties (see RELEASE.md).",
        )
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
