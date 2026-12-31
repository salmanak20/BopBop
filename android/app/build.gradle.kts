import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The owner's upload key. It and its passwords stay out of Git: each value comes
// from an environment variable, or else from android/key.properties, which Git
// ignores. See docs/releases/ANDROID_SIGNING.md. Without a key, release builds are
// left unsigned. They are never signed with the debug key.
val keyProperties = Properties().apply {
    rootProject.file("key.properties").takeIf { it.exists() }?.inputStream()?.use { load(it) }
}
val uploadKey = mapOf(
    "storeFile" to "BOPBOP_STORE_FILE",
    "storePassword" to "BOPBOP_STORE_PASSWORD",
    "keyAlias" to "BOPBOP_KEY_ALIAS",
    "keyPassword" to "BOPBOP_KEY_PASSWORD",
).mapValues { (name, variable) ->
    (providers.environmentVariable(variable).orNull ?: keyProperties.getProperty(name)).orEmpty()
}
val hasUploadKey = uploadKey.values.any { it.isNotBlank() }
if (hasUploadKey) {
    // Name what is wrong, but never print a value.
    val missing = uploadKey.filterValues { it.isBlank() }.keys
    if (missing.isNotEmpty()) throw GradleException("The upload key is incomplete. Missing: $missing")
    val store = file(uploadKey.getValue("storeFile"))
    if (!store.isFile) throw GradleException("storeFile does not point to an existing file.")
    if (store.name == "debug.keystore" || uploadKey["keyAlias"].equals("androiddebugkey", ignoreCase = true)) {
        throw GradleException("The Android debug key must not sign a release.")
    }
}

android {
    namespace = "com.salmanak20.bopbop"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.salmanak20.bopbop"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasUploadKey) {
            create("upload") {
                storeFile = file(uploadKey.getValue("storeFile"))
                storePassword = uploadKey.getValue("storePassword")
                keyAlias = uploadKey.getValue("keyAlias")
                keyPassword = uploadKey.getValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("upload")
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
