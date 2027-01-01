plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.kotlin.serialization)
}

android {
    namespace = "com.izzatismail.visi"
    compileSdk {
        version = release(37) { minorApiLevel = 1 }
    }

    defaultConfig {
        applicationId = "com.izzatismail.visi"
        minSdk = 29
        targetSdk = 37
        versionCode = 1
        versionName = "1.0"

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    buildFeatures {
        compose = true
    }

    // The fonts and artwork both apps share are packaged as they are (ADR-001, plan B02).
    sourceSets {
        getByName("main") {
            assets.directories += "../../shared/fonts"
            assets.directories += "../../shared/artwork"
        }
        // The shared fixtures run on the development machine and on a phone, from the same test classes.
        getByName("test") {
            kotlin.directories += "src/testShared/kotlin"
        }
        getByName("androidTest") {
            kotlin.directories += "src/testShared/kotlin"
            assets.directories += "../../shared/fixtures"
        }
        // scripts/check-transfer.sh only. It changes the debug build, so a release can never be made without rules.
        if (providers.gradleProperty("visiTransferReceiver").isPresent) {
            getByName("debug") {
                manifest.srcFile("src/transferReceiver/AndroidManifest.xml")
            }
        }
    }

    buildTypes {
        release {
            optimization {
                enable = true
            }
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
}

dependencies {
    implementation(project(":domain"))

    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.material3)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    implementation(libs.androidx.lifecycle.viewmodel.navigation3)
    implementation(libs.androidx.navigation3.runtime)
    implementation(libs.androidx.navigation3.ui)
    implementation(libs.kotlinx.serialization.json)
    implementation(libs.androidx.datastore)
    implementation(libs.kotlinx.coroutines.android)

    testImplementation(libs.junit)

    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.androidx.compose.ui.test.junit4)
    androidTestImplementation(libs.androidx.junit)
}

// BackupRulesTest reads these files itself, so Gradle must rerun it when they change or a copy appears.
tasks.withType<Test>().configureEach {
    inputs
        .files(fileTree("src") { include("**/res/xml*/*.xml", "**/res/values*/*.xml") })
        .withPathSensitivity(PathSensitivity.RELATIVE)
    // DesignTokensTest and ArtworkTest read these.
    inputs
        .files("../../docs/02-design/DESIGN-SYSTEM.md", "../../shared/artwork/artwork.json")
        .withPathSensitivity(PathSensitivity.RELATIVE)
    // TextFixturesTest and LibraryFixturesTest read these.
    inputs
        .files(fileTree("../../shared/fixtures"))
        .withPathSensitivity(PathSensitivity.RELATIVE)
}
