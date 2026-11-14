// 内核是纯 Kotlin JVM：不依赖 Android，也不感知执行手段（CI 有一道守这条）。
// 字节码留在 1.8：这一份要能被 d8 打进 APK 跑在 Android 5–9 上（device/android/build-apk.sh）。
// 编译用的 JDK 是 17，只影响编译器自己，不改变产物目标。
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    kotlin("jvm")
}

// 输出不进 core/build/classes：那一个是 device/android/build-apk.sh 与 tools/align-core.rb 读的位置
// （kotlinc 扫平写在那里）。Gradle 默认写 core/build/classes/kotlin/main，build-apk.sh 递归扫
// core/build/classes/** 就会把同一份 Kernel.class 递两份给 d8 —— 真机装机在第 1 步就碎。
layout.buildDirectory.set(file("build/gradle"))

// 目标定在 1.8：跑在 Android 5–9 上（Java 与 Kotlin 两边的 target 必须一致，不然 Gradle 直接报错）。
java {
    sourceCompatibility = JavaVersion.VERSION_1_8
    targetCompatibility = JavaVersion.VERSION_1_8
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_1_8)
    }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
}

tasks.test {
    useJUnit()
    // 契约不在 :core 的源码里，测试是运行时读它的（KernelStateTest）。不声明这一行，
    // 改了 contract/contract.json 测试会“UP-TO-DATE”而绿——那就是假绿。
    inputs.file(projectDir.parentFile.resolve("contract/contract.json"))
        .withPathSensitivity(PathSensitivity.RELATIVE)
    testLogging {
        events("passed", "failed", "skipped")
    }
}
