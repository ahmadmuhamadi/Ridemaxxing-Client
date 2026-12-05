pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }

    // AGP / Kotlin versions are NOT hardcoded: we take the higher of our floor
    // below and the minimum that the Flutter SDK installed on this machine
    // demands, so teammates on different Flutter versions can all build.
    val floorAgp = "8.11.1"
    val floorKotlin = "2.2.20"

    val checkerSrc = file("$flutterSdkPath/packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt")
        .let { if (it.exists()) it.readText() else "" }
    fun flutterMin(name: String): String? =
        Regex("""val $name\s*:\s*\w+\s*=\s*\w+\((\d+),\s*(\d+),\s*(\d+)\)""")
            .find(checkerSrc)?.destructured?.let { (a, b, c) -> "$a.$b.$c" }
    fun maxOf(floor: String, other: String?): String {
        if (other == null) return floor
        val f = floor.split(".").map { it.toInt() }
        val o = other.split(".").map { it.toInt() }
        for (i in 0 until 3) if (f[i] != o[i]) return if (f[i] > o[i]) floor else other
        return floor
    }
    val agpVersion = maxOf(floorAgp, flutterMin("errorAGPVersion"))
    val kotlinVersion = maxOf(floorKotlin, flutterMin("errorKGPVersion"))

    resolutionStrategy {
        eachPlugin {
            when (requested.id.id) {
                "com.android.application" -> useVersion(agpVersion)
                "org.jetbrains.kotlin.android" -> useVersion(kotlinVersion)
            }
        }
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") apply false // version: see pluginManagement
    id("org.jetbrains.kotlin.android") apply false // version: see pluginManagement
    id("com.google.gms.google-services") version "4.5.0" apply false
}

include(":app")
