import java.time.LocalDate
import java.time.format.DateTimeFormatter

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.ga.math"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.ga.math"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Phone installs are arm64. Dropping x86 and 32-bit ARM removes about
        // 80MB of MyScript / Flutter native libs from the App Bundle. Math
        // recognition also needs libMyScriptMLOrt, which MyScript ships only
        // for 64-bit ABIs.
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    signingConfigs {
        getByName("debug") {
            keyAlias = "androidtools"
            keyPassword = "123456"
            storeFile = file("../signature/tok.jks")
            storePassword = "123456"
        }
        create("release") {
            keyAlias = "androidtools"
            keyPassword = "123456"
            storeFile = file("../signature/tok.jks")
            storePassword = "123456"
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            // Flutter 3.44 checks the finished .aab for libflutter.so.sym /
            // libapp.so.sym. NONE leaves those out and the build is rejected
            // as "failed to strip debug symbols". SYMBOL_TABLE keeps the
            // stripped .so files small and still satisfies that check.
            ndk {
                debugSymbolLevel = "SYMBOL_TABLE"
            }
        }
    }

    sourceSets {
        getByName("main") {
            assets.srcDir("../../third_party/myscript/recognition-assets")
        }
    }

    // MyScript reads recognition resources by seeking inside the apk.
    androidResources {
        noCompress += listOf("res", "conf")
    }
}

dependencies {
    implementation("com.myscript:iink:4.5.1")
    implementation("androidx.credentials:credentials:1.6.0")
    implementation("androidx.credentials:credentials-play-services-auth:1.6.0")
}

flutter {
    source = "../.."
}

val releaseSignatureDir = file("../signature")
val releaseVersion = android.defaultConfig.versionName?.substringBefore("+")?.ifBlank { null } ?: "0"

fun releaseArchiveName(extension: String): String {
    val stamp = LocalDate.now().format(DateTimeFormatter.ofPattern("yyMMdd"))
    return "sumlet-$releaseVersion-$stamp.$extension"
}

val copyReleaseBundleToSignature = tasks.register<Copy>("copyReleaseBundleToSignature") {
    group = "distribution"
    description = "Copy the release App Bundle into android/signature/."
    from(layout.buildDirectory.dir("outputs/bundle/release"))
    include("*.aab")
    into(releaseSignatureDir)
    rename { releaseArchiveName("aab") }
    duplicatesStrategy = DuplicatesStrategy.INCLUDE
    doFirst {
        File(releaseSignatureDir, "app-release.aab").delete()
    }
}

val copyReleaseApkToSignature = tasks.register<Copy>("copyReleaseApkToSignature") {
    group = "distribution"
    description = "Copy the release APK into android/signature/."
    from(layout.buildDirectory.dir("outputs/apk/release"))
    include("*.apk")
    into(releaseSignatureDir)
    rename { releaseArchiveName("apk") }
    duplicatesStrategy = DuplicatesStrategy.INCLUDE
    doFirst {
        File(releaseSignatureDir, "app-release.apk").delete()
    }
}

tasks.matching { it.name == "packageReleaseBundle" }.configureEach {
    doFirst {
        val bundle = layout.buildDirectory.file(
            "intermediates/intermediary_bundle/release/packageReleaseBundle/intermediary-bundle.aab",
        ).get().asFile
        if (bundle.exists()) {
            bundle.setWritable(true)
            bundle.delete()
        }
    }
}

tasks.matching { it.name == "bundleRelease" }.configureEach {
    finalizedBy(copyReleaseBundleToSignature)
}
tasks.matching { it.name == "assembleRelease" }.configureEach {
    finalizedBy(copyReleaseApkToSignature)
}
