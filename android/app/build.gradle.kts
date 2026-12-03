import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeystorePath = System.getenv("TATICA_KEYSTORE_PATH")
val releaseKeystorePassword = System.getenv("TATICA_KEYSTORE_PASSWORD")
val releaseKeyAlias = System.getenv("TATICA_KEY_ALIAS")
val releaseKeyPassword = System.getenv("TATICA_KEY_PASSWORD")
val hasReleaseSigning = listOf(
    releaseKeystorePath,
    releaseKeystorePassword,
    releaseKeyAlias,
    releaseKeyPassword,
).all { !it.isNullOrBlank() }

android {
    namespace = "alsistemas.taticamanager"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "alsistemas.taticamanager"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        // Explicitly align packaged native libraries with each CI build target.
        ndk {
            val abi = System.getenv("TATICA_BUILD_ABI")
            abiFilters.clear()
            abiFilters.addAll(if (abi.isNullOrBlank() || abi == "universal")
                listOf("armeabi-v7a", "arm64-v8a", "x86_64") else listOf(abi))
        }
        versionCode = 176
        versionName = "0.1.1.175"
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(releaseKeystorePath!!)
                storePassword = releaseKeystorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // Distributed CI APKs must always use the same persistent key.
            // Local/test builds may omit credentials and use a debug signature.
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}


flutter {
    source = "../.."
}


kotlin {
    // Keep Kotlin bytecode aligned with Android's Java 17 target.
    // This prevents compileReleaseJavaWithJavac (17) vs compileReleaseKotlin (21).
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    implementation("androidx.core:core:1.15.0")
}
