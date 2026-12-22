plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
    id("org.jetbrains.kotlin.plugin.serialization")
}

android {
    namespace = "com.garynunez.mobilelogicpro"
    compileSdk { version = release(37) { minorApiLevel = 1 } }
    ndkVersion = "30.0.16248370"
    defaultConfig {
        applicationId = "com.garynunez.mobilelogicpro"
        // Android 13, the version of the Moto G72.
        minSdk = 33
        targetSdk = 37
        versionCode = 1
        versionName = "0.1"
        // The Swift library exists only for 64-bit ARM.
        ndk { abiFilters += "arm64-v8a" }
    }
    buildFeatures { compose = true }
    // build.sh puts the Swift library here.
    sourceSets["main"].jniLibs.directories.add("build/swift")
    // The drum sounds of the iPhone app.
    sourceSets["main"].assets.directories.add("../../App/Drums")
}

dependencies {
    implementation(platform("androidx.compose:compose-bom:2026.12.00"))
    implementation("androidx.compose.material3:material3")
    implementation("androidx.activity:activity-compose:1.13.1")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.13.0")
}
