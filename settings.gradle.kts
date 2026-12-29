rootProject.name = "Moers"
enableFeaturePreview("TYPESAFE_PROJECT_ACCESSORS")

pluginManagement {
    repositories {
        google {
            mavenContent {
                includeGroupAndSubgroups("androidx")
                includeGroupAndSubgroups("com.android")
                includeGroupAndSubgroups("com.google")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
    plugins {
        kotlin("jvm") version "2.4.21"
    }
}
dependencyResolutionManagement {
    repositories {
        google {
            mavenContent {
                includeGroupAndSubgroups("androidx")
                includeGroupAndSubgroups("com.android")
                includeGroupAndSubgroups("com.google")
            }
        }
        mavenCentral()
    }
}

include(":moers-android")
project(":moers-android").projectDir = file("android/city")

include(":moers-festival-android")
project(":moers-festival-android").projectDir = file("android/festival")

include(":modules")
project(":modules").projectDir = file("android/modules")
include(
    ":modules:core",
    ":modules:events",
    ":modules:festival-api",
    ":modules:festival-events",
    ":modules:festival-map",
    ":modules:festival-news",
    ":modules:fuel",
    ":modules:news",
    ":modules:pages",
    ":modules:parking",
    ":modules:prosemirror",
    ":modules:radio",
    ":modules:rubbish",
)
