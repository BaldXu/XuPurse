import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 读取 release 签名配置（android/key.properties，已被 .gitignore 忽略，
// 不随仓库提交；keystore 文件 android/app/upload-keystore.jks 同样被忽略）。
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.xupurse.xupurse"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications 10+ 依赖 Java 8+ API desugaring
        // （定时/延时通知在旧系统上的兼容实现），不开会直接编译失败。
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.xupurse.xupurse"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // 通知插件（desugar 后的 JDK 库）+ 现有依赖已越过单 dex 上限。
        multiDexEnabled = true
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // 正式签名：key.properties 缺失时回退 debug 签名（本地开发可用）。
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }

    // ML Kit 中文识别是 bundled 模型（.tflite 打进 APK），不能被压缩，
    // 否则模型要在运行时解压/映射，识别会变慢甚至失败。
    androidResources {
        noCompress += "tflite"
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Java 8+ API desugaring 运行时库（compileOptions 里开启的对偶项）。
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // 自动记账 OCR：bundled 中文模型，完全离线、不依赖 Google Play 服务。
    implementation("com.google.mlkit:text-recognition-chinese:16.0.1")
}
