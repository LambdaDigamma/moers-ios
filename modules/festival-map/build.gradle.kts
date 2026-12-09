plugins {
    id("com.android.library")
    alias(libs.plugins.detekt)
    alias(libs.plugins.junit)
    alias(libs.plugins.ksp)
    id("org.jetbrains.kotlin.plugin.parcelize")
    alias(libs.plugins.composeCompiler)
}

android {
    namespace = "com.lambdadigamma.map"
    compileSdk = 37

    with (defaultConfig) {
        minSdk = 24
    }

    defaultConfig {
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    buildFeatures {
        compose = true
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            consumerProguardFiles("proguard-rules.pro")
        }
    }

    compileOptions {
//        isCoreLibraryDesugaringEnabled = true

        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("androidTest") {
            kotlin.directories += project(":modules:core").file("src/androidTest/java").path
        }
        getByName("test") {
            kotlin.directories += project(":modules:core").file("src/test/java").path
            resources.srcDir(project(":modules:festival-api").file("src/test/resources"))
        }
    }
}

kotlin {
    compilerOptions {
        freeCompilerArgs.addAll(
            "-opt-in=kotlinx.coroutines.ExperimentalCoroutinesApi",
            "-opt-in=androidx.compose.material3.ExperimentalMaterial3Api"
        )
    }
}

dependencies {

    implementation(project(":modules:core"))
    implementation(project(":modules:festival-api"))

    implementation(platform(libs.compose.bom))
    implementation(libs.compose.material3)
    implementation(libs.hilt)
    implementation(libs.kotlin.coroutines)
    implementation(libs.lifecycle.runtime.compose)
    implementation(libs.navigation)
    implementation(libs.navigation.hilt)
    implementation(libs.okhttp)
    implementation(libs.room)
    implementation(libs.timber)
    implementation(libs.gson)
    implementation(libs.gms.location)
    implementation(libs.gms.services)
    implementation(libs.maps.compose)
    implementation(libs.compose.ui.preview)
    implementation(libs.compose.icons)
    implementation(libs.lifecycle.viewmodel.ktx)
    implementation(libs.android.maps.utils)
    implementation(libs.core.ktx)
    implementation(project(":modules:festival-events"))
    implementation(libs.flexible.bottomsheet.material3)
    testImplementation(libs.bundles.common.test)
    testRuntimeOnly(libs.test.junit.platform.launcher)
    testImplementation(libs.junit)
    androidTestImplementation(libs.bundles.common.android.test)
    debugImplementation(libs.debug.compose.manifest)

    ksp(libs.hilt.compiler)
    add("kspAndroidTest", libs.test.android.hilt.compiler)

//    coreLibraryDesugaring(libs.desugar)

    detektPlugins(libs.detekt.compose.rules)

}
