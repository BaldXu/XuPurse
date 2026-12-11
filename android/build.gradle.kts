allprojects {
    repositories {
        // 国内镜像优先：dl.google.com / repo.maven.apache.org 直连经常握手失败
        // （TLS 被掐），artifact 有缓存时不下载，缺一个新版本就整个构建挂掉。
        // 镜像命中不了会自动落到下面的 google()/mavenCentral()。
        maven("https://maven.aliyun.com/repository/google")
        maven("https://maven.aliyun.com/repository/public")
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
