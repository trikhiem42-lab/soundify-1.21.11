mkdir -p src/main/java/com/soundify/mod/mixin src/main/resources

cat << 'EOF' > settings.gradle
pluginManagement { repositories { maven { name = 'Fabric'; url = "https://maven." + "fabricmc.net/" }; mavenCentral(); gradlePluginPortal() } }
EOF

cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2G
minecraft_version=1.21.11
yarn_mappings=1.21.11+build.4
loader_version=0.18.1
fabric_version=0.141.7+1.21.11
loom_version=1.14.10
mod_version=1.0.0
maven_group=com.soundify
archives_base_name=soundify-1.21.11
EOF

cat << 'EOF' > build.gradle
plugins { id 'fabric-loom' version "${loom_version}" }
version = project.mod_version; group = project.maven_group; base { archivesName = project.archives_base_name }
loom {
    mixin {
        defaultRefmapName = "soundify-refmap.json"
    }
}
dependencies {
    minecraft "com.mojang:minecraft:${project.minecraft_version}"
    mappings "net.fabricmc:yarn:${project.yarn_mappings}:v2"
    modImplementation "net.fabricmc:fabric-loader:${project.loader_version}"
    modImplementation "net.fabricmc.fabric-api:fabric-api:${project.fabric_version}"
}
processResources { inputs.property "version", project.version; filesMatching("fabric.mod.json") { expand "version": project.version } }
tasks.withType(JavaCompile).configureEach { it.options.release = 21 }
EOF

cat << 'EOF' > src/main/resources/fabric.mod.json
{"schemaVersion":1,"id":"soundify","version":"${version}","name":"Soundify","description":"Dynamic sound effects and combat/world audio replacement.","authors":["SoundifyDev"],"license":"MIT","environment":"client","entrypoints":{"client":["com.soundify.mod.SoundifyClient"]},"mixins":["soundify.mixins.json"],"depends":{"fabricloader":">=0.18.0","minecraft":"~1.21.11","java":">=21","fabric-api":"*"}}
EOF

cat << 'EOF' > src/main/resources/soundify.mixins.json
{"required":true,"minVersion":"0.8","package":"com.soundify.mod.mixin","compatibilityLevel":"JAVA_21","refmap":"soundify-refmap.json","client":["SoundSystemMixin"],"injectors":{"defaultRequire":1}}
EOF
