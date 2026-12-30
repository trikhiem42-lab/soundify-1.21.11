cat << 'EOF' > src/main/java/com/soundify/mod/SoundifyConfig.java
package com.soundify.mod;
import com.google.gson.*;
import net.fabricmc.loader.api.FabricLoader;
import java.io.*;
public class SoundifyConfig {
    public boolean enableSoundReplacement = true, enableCaveReverb = true, enableWindSound = true, enableArmorFoley = true;
    public float masterEffectVolume = 1.0f;
    private static final File FILE = new File(FabricLoader.getInstance().getConfigDir().toFile(), "soundify.json");
    private static final Gson GSON = new GsonBuilder().setPrettyPrinting().create();
    public static SoundifyConfig INSTANCE = new SoundifyConfig();
    public static void load() {
        if (FILE.exists()) { try (FileReader r = new FileReader(FILE)) { INSTANCE = GSON.fromJson(r, SoundifyConfig.class); } catch (Exception e) { save(); } }
        else { save(); }
    }
    public static void save() { try (FileWriter w = new FileWriter(FILE)) { GSON.toJson(INSTANCE, w); } catch (Exception ignored) {} }
}
EOF

cat << 'EOF' > src/main/java/com/soundify/mod/SoundifyClient.java
package com.soundify.mod;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.EquipmentSlot;
import net.minecraft.sound.*;
import net.minecraft.util.math.BlockPos;
public class SoundifyClient implements ClientModInitializer {
    private int ticks = 0; private double lastDist = 0;
    @Override public void onInitializeClient() {
        SoundifyConfig.load();
        ClientTickEvents.END_CLIENT_TICK.register(c -> {
            if (c.player == null || c.world == null || c.isPaused()) return;
            ticks++;
            if (SoundifyConfig.INSTANCE.enableWindSound && (c.player.isGliding() || c.player.getY() > 140.0) && ticks % 18 == 0) {
                double spd = c.player.getVelocity().length();
                c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ITEM_ELYTRA_FLYING, SoundCategory.WEATHER, (float)Math.min(0.65f, spd*0.6f + 0.1f) * SoundifyConfig.INSTANCE.masterEffectVolume, (float)Math.min(1.6f, 0.75f + spd*0.5f));
            }
            if (SoundifyConfig.INSTANCE.enableArmorFoley && c.player.distanceTraveled - lastDist > 1.85) {
                lastDist = c.player.distanceTraveled; int pieces = 0;
                for (EquipmentSlot s : new EquipmentSlot[]{EquipmentSlot.HEAD, EquipmentSlot.CHEST, EquipmentSlot.LEGS, EquipmentSlot.FEET}) if (!c.player.getEquippedStack(s).isEmpty()) pieces++;
                if (pieces > 0) c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ITEM_ARMOR_EQUIP_CHAIN.value(), SoundCategory.PLAYERS, 0.08f * pieces * SoundifyConfig.INSTANCE.masterEffectVolume, 1.25f + c.world.random.nextFloat()*0.25f);
            }
        });
    }
    public static boolean isPlayerInCave(MinecraftClient c) { BlockPos p = c.player.getBlockPos(); return p.getY() < 55 && !c.world.isSkyVisible(p); }
}
EOF

cat << 'EOF' > src/main/java/com/soundify/mod/mixin/SoundSystemMixin.java
package com.soundify.mod.mixin;
import com.soundify.mod.*;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.sound.*;
import net.minecraft.sound.*;
import net.minecraft.util.math.random.Random;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.*;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
@Mixin(SoundSystem.class)
public abstract class SoundSystemMixin {
    private static boolean echo = false;
    @Inject(method = {"play(Lnet/minecraft/client/sound/SoundInstance;)V", "method_4873"}, at = @At("HEAD"), remap = false, require = 0)
    private void onPlay(SoundInstance s, CallbackInfo ci) {
        if (s == null || echo) return;
        MinecraftClient c = MinecraftClient.getInstance();
        if (c.world == null || c.player == null) return;
        String id = s.getId().getPath(); SoundSystem sys = (SoundSystem)(Object)this; float m = SoundifyConfig.INSTANCE.masterEffectVolume;
        if (SoundifyConfig.INSTANCE.enableSoundReplacement) {
            if (id.contains("entity.player.attack")) layer(sys, SoundEvents.ENTITY_PLAYER_ATTACK_CRIT.id(), SoundCategory.PLAYERS, 0.45f*m, 1.35f, s);
            else if (id.contains("entity.arrow.shoot")) layer(sys, SoundEvents.BLOCK_NOTE_BLOCK_HARP.value().id(), SoundCategory.PLAYERS, 0.35f*m, 1.75f, s);
            else if (id.contains("entity.generic.eat") || id.contains("entity.generic.drink")) layer(sys, SoundEvents.ENTITY_EXPERIENCE_ORB_PICKUP.id(), SoundCategory.PLAYERS, 0.25f*m, 1.45f, s);
            else if (id.contains(".place") || id.contains(".break")) layer(sys, SoundEvents.BLOCK_NOTE_BLOCK_HAT.value().id(), SoundCategory.BLOCKS, 0.22f*m, 1.25f, s);
            else if (id.contains("entity.generic.explode")) layer(sys, SoundEvents.ENTITY_WARDEN_SONIC_BOOM.id(), SoundCategory.BLOCKS, 0.55f*m, 0.65f, s);
            else if (id.contains(".step")) layer(sys, SoundEvents.BLOCK_AMETHYST_BLOCK_STEP.id(), SoundCategory.PLAYERS, 0.18f*m, 1.15f, s);
        }
        if (SoundifyConfig.INSTANCE.enableCaveReverb && SoundifyClient.isPlayerInCave(c) && (s.getCategory() == SoundCategory.PLAYERS || s.getCategory() == SoundCategory.BLOCKS || s.getCategory() == SoundCategory.HOSTILE) && s.getVolume() > 0.15f) {
            layer(sys, s.getSound().getIdentifier(), s.getCategory(), s.getVolume()*0.38f*m, Math.max(0.5f, s.getPitch()*0.78f), s);
        }
    }
    private void layer(SoundSystem sys, net.minecraft.util.Identifier id, SoundCategory cat, float vol, float pitch, SoundInstance o) {
        echo = true;
        try { sys.play(new PositionedSoundInstance(id, cat, vol, pitch, Random.create(), false, 0, SoundInstance.AttenuationType.LINEAR, o.getX(), o.getY(), o.getZ(), false)); } finally { echo = false; }
    }
}
EOF
