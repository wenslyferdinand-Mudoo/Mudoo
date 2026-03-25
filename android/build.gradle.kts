allprojects {
    repositories {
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
    project.evaluationDependsOn(":app")
    
    // Workaround désactivé - cause des erreurs afterEvaluate
    /*
    afterEvaluate {
        val androidExtension = extensions.findByType<com.android.build.gradle.LibraryExtension>()
        if (androidExtension != null) {
            if (androidExtension.namespace == null || androidExtension.namespace!!.isEmpty()) {
                val namespaceValue = when {
                    group.toString().isNotEmpty() -> group.toString().replace("-", "_")
                    project.name.isNotEmpty() -> "com.example.${project.name.replace("-", "_")}"
                    else -> "com.example.unknown"
                }
                androidExtension.namespace = namespaceValue
                println("[Namespace Fix] Setting namespace for ${project.name}: $namespaceValue")
            }
        }
    }
    */
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
