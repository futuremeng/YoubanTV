// 一个仓一个 Gradle 工程（学 StudyOnTV：一条 `make build` / `make test`，不手搓 aapt2 与 kotlinc）。
// 现在只有 :core（Kotlin JVM，纯逻辑，不起 Android）。`:tv` 在 docs/CLEANUP.md 第 1 步的后半。
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        mavenCentral()
    }
}

rootProject.name = "YoubanTV"
include(":core")
