import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "cn.edu.buaa.ginkgo.ginkgo_mirror"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "cn.edu.buaa.ginkgo.ginkgo_mirror"
        // Flutter includes three ABIs by default, even for transitive scanner
        // libraries in a single-target APK. Leave emulators and splits alone.
        if (project.findProperty("target-platform") == "android-arm64" &&
            project.findProperty("split-per-abi")?.toString()?.toBoolean() != true &&
            project.findProperty("disable-abi-filtering")?.toString()?.toBoolean() != true
        ) {
            ndk {
                abiFilters.clear()
                abiFilters.add("arm64-v8a")
            }
        }
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val signingFile = file(System.getenv("GINKGO_ANDROID_SIGNING_PROPERTIES")
        ?: "${System.getProperty("user.home")}/.config/ginkgo/android-alpha/signing.properties")
    if (signingFile.exists()) {
        val signing = Properties().apply { signingFile.inputStream().use { load(it) } }
        signingConfigs {
            create("alpha") {
                storeFile = file(signing.getProperty("storeFile"))
                storePassword = signing.getProperty("storePassword")
                keyAlias = signing.getProperty("keyAlias")
                keyPassword = signing.getProperty("keyPassword")
            }
        }
    }
    // Publishing must never silently fall back to the debug signing key.
    if (gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }) {
        require(signingFile.exists()) { "Configure GINKGO_ANDROID_SIGNING_PROPERTIES before a release build" }
    }
    buildTypes {
        release {
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            if (signingFile.exists()) signingConfig = signingConfigs.getByName("alpha")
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
