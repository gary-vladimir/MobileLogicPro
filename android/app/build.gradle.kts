plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "com.garynunez.mobilelogicpro"
    compileSdk { version = release(37) { minorApiLevel = 1 } }
    ndkVersion = "30.0.16248370"
    defaultConfig {
        applicationId = "com.garynunez.mobilelogicpro"
        // Android 12, the first version of the Moto G72.
        minSdk = 31
        targetSdk = 37
        versionCode = 1
        versionName = "0.1"
        // The Swift library exists only for 64-bit ARM.
        ndk { abiFilters += "arm64-v8a" }
    }
    buildFeatures { compose = true }
    // build.sh puts the Swift library here.
    sourceSets["main"].jniLibs.directories.add("build/swift")
}

dependencies {
    implementation(platform("androidx.compose:compose-bom:2026.12.00"))
    implementation("androidx.compose.material3:material3")
    implementation("androidx.activity:activity-compose:1.13.1")
}
