import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.openapitools.generator.gradle.plugin.tasks.GenerateTask

plugins {
    id("com.android.library")
    alias(libs.plugins.junit)
    id("org.jetbrains.kotlin.android")
    alias(libs.plugins.ksp)
    alias(libs.plugins.kotlin.serialization)
    alias(libs.plugins.openapi.generator)
}

val festivalApiDocument = rootProject.layout.projectDirectory.file("api/openapi-festival.yml")
val generatedClientDirectory = layout.buildDirectory.dir("generated/festival-api")
val generateFestivalClient = tasks.named<GenerateTask>("openApiGenerate")

/** The `info.version` of the document, which every request sends as `Moers-Version`. */
val festivalApiVersion: String = providers.fileContents(festivalApiDocument).asText.map { document ->
    Regex("""^info:\s*$(?:\n[ \t]+.*$)*?\n[ \t]+version:\s*'?([^'\s]+)'?\s*$""", RegexOption.MULTILINE)
        .find(document)
        ?.groupValues
        ?.get(1)
        ?: error("api/openapi-festival.yml has no info.version")
}.get()

/** The API server: production, or another one (such as a local backend) with `-PfestivalApiBaseUrl=<…/api/>`. */
val festivalApiBaseUrl: String = providers.gradleProperty("festivalApiBaseUrl").getOrElse("https://moers.app/api/")

android {
    namespace = "com.lambdadigamma.festival.api"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
        buildConfigField("String", "MOERS_VERSION", "\"$festivalApiVersion\"")
        buildConfigField("String", "BASE_URL", "\"$festivalApiBaseUrl\"")
    }

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

kotlin {
    sourceSets.named("main") {
        kotlin.srcDir(generateFestivalClient.flatMap { it.outputDir.dir("src/main/kotlin") })
    }
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
        freeCompilerArgs.addAll(
            "-opt-in=kotlin.time.ExperimentalTime",
            "-opt-in=kotlinx.serialization.ExperimentalSerializationApi",
        )
    }
}

openApiGenerate {
    generatorName.set("kotlin")
    library.set("jvm-retrofit2")
    inputSpec.set(festivalApiDocument.asFile.path)
    outputDir.set(generatedClientDirectory.get().asFile.path)
    packageName.set("com.lambdadigamma.festival.api.generated")
    apiPackage.set("com.lambdadigamma.festival.api.generated.apis")
    modelPackage.set("com.lambdadigamma.festival.api.generated.models")
    globalProperties.set(
        mapOf(
            "apis" to "",
            "models" to "",
            "supportingFiles" to "CollectionFormats.kt",
            "apiDocs" to "false",
            "modelDocs" to "false",
            "apiTests" to "false",
            "modelTests" to "false",
        )
    )
    configOptions.set(
        mapOf(
            "serializationLibrary" to "kotlinx_serialization",
            "useCoroutines" to "true",
            "enumUnknownDefaultCase" to "false",
            "dateLibrary" to "kotlinx-datetime",
            "omitGradleWrapper" to "true",
        )
    )
    typeMappings.set(mapOf("URI" to "kotlin.String", "UUID" to "kotlin.String", "date" to "kotlin.String"))
    schemaMappings.set(
        mapOf(
            "ContentBlock" to "com.lambdadigamma.festival.api.ContentBlock",
            "PageBlock" to "com.lambdadigamma.festival.api.PageBlock",
            "RichTextNode" to "com.lambdadigamma.festival.api.RichTextNode",
            "RichTextMark" to "com.lambdadigamma.festival.api.RichTextMark",
        )
    )
    ignoreFileOverride.set(layout.projectDirectory.file("openapi-generator-ignore").asFile.path)
    cleanupOutput.set(true)
}

dependencies {
    api(libs.okhttp)
    api(libs.retrofit)
    api(libs.kotlin.serialization)
    implementation(libs.kotlin.serialization.converter)
    implementation(libs.okhttp.logging.interceptor)
    implementation(libs.hilt)
    implementation(libs.kotlin.coroutines)

    ksp(libs.hilt.compiler)

    testImplementation(libs.bundles.common.test)
}
