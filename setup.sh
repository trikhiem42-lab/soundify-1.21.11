mkdir -p src/main/java/com/soundify/mod/mixin src/main/resources/assets/soundify/sounds

sudo apt-get update -qq && sudo apt-get install -y -qq ffmpeg

python3 -c '
import zlib, struct, math, random, subprocess

# 1. Ve icon cam-vang Soundify
w, h = 64, 64
rows = []
for y in range(h):
    row = bytearray([0])
    for x in range(w):
        dx, dy = x - 32, y - 32
        dist = (dx*dx + dy*dy) ** 0.5
        bg_r, bg_g, bg_b = int(180 + (y/64.0)*65), int(35 + (y/64.0)*55), 20
        if 25 <= dist <= 29: row.extend([255, 200, 60, 255])
        elif 22 <= dist <= 31: row.extend([255, 130, 30, 255])
        elif dist < 22 and ((18 <= x <= 21 and 26 <= y <= 38) or (24 <= x <= 27 and 20 <= y <= 44) or (30 <= x <= 34 and 15 <= y <= 49) or (37 <= x <= 40 and 20 <= y <= 44) or (43 <= x <= 46 and 26 <= y <= 38)):
            row.extend([255, 235, 150, 255])
        else: row.extend([bg_r, bg_g, bg_b, 255])
    rows.append(bytes(row))
raw = b"".join(rows)
def chunk(tag, data): return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack("!IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
open("src/main/resources/assets/soundify/icon.png", "wb").write(png)

# 2. Tao 4 file am thanh WAV va chuyen sang OGG chuan Minecraft
sr = 44100
def make_ogg(name, samples):
    wav_path = f"/tmp/{name}.wav"
    ogg_path = f"src/main/resources/assets/soundify/sounds/{name}.ogg"
    data = bytearray()
    for s in samples:
        v = max(-32767, min(32767, int(s * 32767)))
        data.extend(struct.pack("<h", v))
    with open(wav_path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt " + struct.pack("<IHHIIHH", 16, 1, 1, sr, sr*2, 2, 16) + b"data" + struct.pack("<I", len(data)) + data)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "5", ogg_path], check=True)

# Tieng rut kiem kim loai sac lem (sword_equip)
s_equip = []
for i in range(int(sr * 0.22)):
    t = i / sr
    env = math.exp(-t * 18.0) * min(1.0, t * 120.0)
    freq = 1650.0 + 950.0 * math.exp(-t * 25.0)
    ring = math.sin(2*math.pi*freq*t)*0.5 + math.sin(2*math.pi*(freq*1.48)*t)*0.3 + (random.random()*2-1)*0.15*math.exp(-t*35.0)
    s_equip.append(ring * env * 0.75)
make_ogg("sword_equip", s_equip)

# Tieng danh trung co luc bass tram + chat (punchy_hit)
s_hit = []
for i in range(int(sr * 0.18)):
    t = i / sr
    sub_freq = 145.0 * math.exp(-t * 22.0) + 42.0
    sub = math.sin(2*math.pi*sub_freq*t) * math.exp(-t * 16.0) * 0.85
    snap = (random.random()*2 - 1) * math.exp(-t * 48.0) * 0.65
    s_hit.append((sub + snap) * min(1.0, t * 300.0))
make_ogg("punchy_hit", s_hit)

# Tieng click UI ban phim co gion (crisp_click)
s_click = []
for i in range(int(sr * 0.05)):
    t = i / sr
    env = math.exp(-t * 95.0)
    tone = math.sin(2*math.pi*2400.0*t)*0.5 + math.sin(2*math.pi*4100.0*t)*0.3 + (random.random()*2-1)*0.4
    s_click.append(tone * env * 0.7)
make_ogg("crisp_click", s_click)

# Tieng dat/pha block bop tram am (block_pop)
s_pop = []
for i in range(int(sr * 0.09)):
    t = i / sr
    freq = 280.0 + 360.0 * math.exp(-t * 45.0)
    env = math.exp(-t * 36.0) * min(1.0, t * 250.0)
    s_pop.append((math.sin(2*math.pi*freq*t)*0.8 + (random.random()*2-1)*0.15*math.exp(-t*60.0)) * env * 0.8)
make_ogg("block_pop", s_pop)
'

cat << 'EOF' > src/main/resources/assets/soundify/sounds.json
{
  "sword_equip": { "sounds": ["soundify:sword_equip"] },
  "punchy_hit": { "sounds": ["soundify:punchy_hit"] },
  "crisp_click": { "sounds": ["soundify:crisp_click"] },
  "block_pop": { "sounds": ["soundify:block_pop"] }
}
EOF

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
{"schemaVersion":1,"id":"soundify","version":"${version}","name":"Soundify","description":"Soundify custom OGG audio overhaul: sword draw, punchy hits, mechanical UI & block pop.","authors":["SoundifyDev"],"license":"MIT","environment":"client","icon":"assets/soundify/icon.png","entrypoints":{"client":["com.soundify.mod.SoundifyClient"]},"mixins":["soundify.mixins.json"],"depends":{"fabricloader":">=0.18.0","minecraft":"~1.21.11","java":">=21","fabric-api":"*"}}
EOF

cat << 'EOF' > src/main/resources/soundify.mixins.json
{"required":true,"minVersion":"0.8","package":"com.soundify.mod.mixin","compatibilityLevel":"JAVA_21","client":["SoundManagerMixin"],"injectors":{"defaultRequire":1}}
EOF
