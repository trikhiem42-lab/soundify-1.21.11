mkdir -p src/main/java/com/soundify/mod/mixin src/main/resources/assets/soundify

python3 -c '
import zlib, struct
w, h = 64, 64
rows = []
for y in range(h):
    row = bytearray([0])
    for x in range(w):
        dx, dy = x - 32, y - 32
        dist = (dx*dx + dy*dy) ** 0.5
        bg_r = int(180 + (y / 64.0) * 65)
        bg_g = int(35 + (y / 64.0) * 55)
        bg_b = 20
        if 25 <= dist <= 29:
            row.extend([255, 200, 60, 255])
        elif 22 <= dist <= 31:
            row.extend([255, 130, 30, 255])
        elif dist < 22 and ((18 <= x <= 21 and 26 <= y <= 38) or (24 <= x <= 27 and 20 <= y <= 44) or (30 <= x <= 34 and 15 <= y <= 49) or (37 <= x <= 40 and 20 <= y <= 44) or (43 <= x <= 46 and 26 <= y <= 38)):
            row.extend([255, 235, 150, 255])
        else:
            row.extend([bg_r, bg_g, bg_b, 255])
    rows.append(bytes(row))
raw = b"".join(rows)
def chunk(tag, data):
    return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack("!IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
open("src/main/resources/assets/soundify/icon.png", "wb").write(png)
'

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
{"schemaVersion":1,"id":"soundify","version":"${version}","name":"Soundify","description":"Soundify Reborn style: crisp weapon equip, punchy combat hits, block SFX & dynamic world audio.","authors":["SoundifyDev"],"license":"MIT","environment":"client","icon":"assets/soundify/icon.png","entrypoints":{"client":["com.soundify.mod.SoundifyClient"]},"mixins":["soundify.mixins.json"],"depends":{"fabricloader":">=0.18.0","minecraft":"~1.21.11","java":">=21","fabric-api":"*"}}
EOF

cat << 'EOF' > src/main/resources/soundify.mixins.json
{"required":true,"minVersion":"0.8","package":"com.soundify.mod.mixin","compatibilityLevel":"JAVA_21","refmap":"soundify-refmap.json","client":["SoundSystemMixin"],"injectors":{"defaultRequire":1}}
EOF
