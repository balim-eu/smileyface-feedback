plugins {
    alias(libs.plugins.android.library)
    // Android Gradle Plugin builds Kotlin itself, this only picks the version of Kotlin it uses.
    alias(libs.plugins.kotlin.android) apply false
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.spotless)
}

// The coordinates an app's build depends on, which the library's build stands in for when the app includes it.
group = "dev.smileyface"
version = "0.6.0"

android {
    namespace = "dev.smileyface.feedback"
    compileSdk = 37

    defaultConfig {
        minSdk = 26
        consumerProguardFiles("consumer-rules.pro")
    }

    buildFeatures {
        compose = true
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    lint {
        warningsAsErrors = true
        abortOnError = true
    }
}

kotlin {
    explicitApi()
}

dependencies {
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.compose.foundation)
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.kotlinx.coroutines.android)

    testImplementation(platform(libs.androidx.compose.bom))
    testImplementation(libs.androidx.compose.ui.test.junit4)
    testImplementation(libs.androidx.test.ext.junit)
    testImplementation(libs.junit)
    testImplementation(libs.kotlinx.coroutines.test)
    testImplementation(libs.robolectric)
    debugImplementation(libs.androidx.compose.ui.test.manifest)
}

// Formatting and linting with ktlint and the rules of Compose, the settings of smileyface/android-app.
spotless {
    val ktlint = libs.versions.ktlint.get()
    val settings = mapOf(
        "ktlint_code_style" to "android_studio",
        "max_line_length" to 120,
        "ij_kotlin_allow_trailing_comma" to true,
        "ij_kotlin_allow_trailing_comma_on_call_site" to true,
        "ktlint_function_naming_ignore_when_annotated_with" to "Composable",
    )
    kotlin {
        target("src/**/*.kt")
        ktlint(ktlint)
            .editorConfigOverride(settings)
            .customRuleSets(listOf("io.nlopez.compose.rules:ktlint:${libs.versions.composeRules.get()}"))
    }
    kotlinGradle {
        target("*.gradle.kts")
        ktlint(ktlint).editorConfigOverride(settings)
    }
}
