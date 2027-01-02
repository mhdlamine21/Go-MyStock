import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Active le plugin Firebase uniquement si google-services.json est present (evite de casser la CI).
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Charge la signature release depuis android/key.properties s'il existe (jamais committe dans Git).
val proprietesCle = Properties()
val fichierCle = rootProject.file("key.properties")
val signatureReleasePrete = fichierCle.exists()
if (signatureReleasePrete) {
    fichierCle.inputStream().use { proprietesCle.load(it) }
}

// Refuse de construire un APK/bundle release sans key.properties, sauf demande explicite en CI.
val autoriserSignatureDebug = project.findProperty("autoriserSignatureDebug") == "true"
val estTacheRelease = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}
if (estTacheRelease && !signatureReleasePrete && !autoriserSignatureDebug) {
    throw GradleException(
        "Signature release impossible : le fichier android/key.properties est introuvable. " +
        "Copiez android/key.properties.exemple vers android/key.properties et renseignez votre cle. " +
        "En CI uniquement, passez -PautoriserSignatureDebug=true."
    )
}

android {
    namespace = "com.gomystock.go_mystock"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.gomystock.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (signatureReleasePrete) {
            create("release") {
                keyAlias = proprietesCle.getProperty("keyAlias")
                keyPassword = proprietesCle.getProperty("keyPassword")
                storeFile = file(proprietesCle.getProperty("storeFile"))
                storePassword = proprietesCle.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Utilise la cle release si android/key.properties est present, sinon la cle debug (CI / test local).
            signingConfig = if (signatureReleasePrete) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // Conserve false pour eviter que R8 casse la camera mobile_scanner en release.
            isMinifyEnabled = false
            isShrinkResources = false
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
