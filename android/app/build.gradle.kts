import java.io.IOException
import java.security.GeneralSecurityException
import java.security.KeyStore
import java.security.cert.X509Certificate
import java.security.interfaces.RSAPublicKey
import java.time.Instant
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
    if (store.canonicalFile.startsWith(rootProject.projectDir.parentFile.canonicalFile)) {
        throw GradleException("Keep the upload key outside the project folder, so it can never be committed.")
    }
    // Open the key now: a mistake then stops the build in seconds, not after minutes.
    val certificate = try {
        val keys = KeyStore.getInstance(store, uploadKey.getValue("storePassword").toCharArray())
        val alias = uploadKey.getValue("keyAlias")
        if (!keys.isKeyEntry(alias)) throw GradleException("The key file has no key with the name given in keyAlias.")
        keys.getKey(alias, uploadKey.getValue("keyPassword").toCharArray())
        keys.getCertificate(alias) as X509Certificate
    } catch (_: IOException) {
        throw GradleException("The key file cannot be opened: wrong storePassword, or not a key file.")
    } catch (_: GeneralSecurityException) {
        throw GradleException("The key cannot be opened: wrong keyPassword, or not a key file.")
    }
    if ("CN=Android Debug" in certificate.subjectX500Principal.name) {
        throw GradleException("The Android debug key must not sign a release.")
    }
    // Google Play's own limits for keys.
    if (((certificate.publicKey as? RSAPublicKey)?.modulus?.bitLength() ?: 0) < 2048) {
        throw GradleException("Google Play needs an RSA upload key of at least 2048 bits.")
    }
    if (certificate.notAfter.toInstant() <= Instant.parse("2033-10-23T00:00:00Z")) {
        throw GradleException("Google Play needs a key that is valid until after October 22, 2033.")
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
