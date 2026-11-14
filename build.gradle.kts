// 根工程只做一件事：把 Kotlin 插件的版本钉在这里，各模块不管版本。
plugins {
    kotlin("jvm") version "2.1.20" apply false
}
