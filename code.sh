cat << 'EOF' > src/main/java/com/soundify/mod/SoundifyConfig.java
package com.soundify.mod;
import com.google.gson.*;
import net.fabricmc.loader.api.FabricLoader;
import java.io.*;
public class SoundifyConfig {
    public boolean enableSoundReplacement = true, enableCaveReverb = true, enableWindSound = true, enableArmorFoley = true, enableHotbarEquipSound = true;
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
import net.fabricmc.fabric.api.event.player.AttackEntityCallback;
import net.fabricmc.fabric.api.event.player.UseBlockCallback;
import net.fabricmc.fabric.api.event.player.PlayerBlockBreakEvents;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.EquipmentSlot;
import net.minecraft.item.*;
import net.minecraft.registry.tag.ItemTags;
import net.minecraft.sound.*;
import net.minecraft.util.ActionResult;
import net.minecraft.util.math.BlockPos;

public class SoundifyClient implements ClientModInitializer {
    private int ticks = 0;
    private double lastDist = 0;
    private boolean wasUsingItem = false;
    private boolean wasSwinging = false;
    private int lastSelectedSlot = -1;
    private boolean wasScreenOpen = false;

    @Override
    public void onInitializeClient() {
        SoundifyConfig.load();

        AttackEntityCallback.EVENT.register((player, world, hand, entity, hitResult) -> {
            if (world.isClient() && SoundifyConfig.INSTANCE.enableSoundReplacement) {
                float m = SoundifyConfig.INSTANCE.masterEffectVolume;
                world.playSound(player, entity.getX(), entity.getY(), entity.getZ(), SoundEvents.ENTITY_PLAYER_ATTACK_CRIT, SoundCategory.PLAYERS, 0.9f * m, 1.35f);
                world.playSound(player, entity.getX(), entity.getY(), entity.getZ(), SoundEvents.BLOCK_ANVIL_LAND, SoundCategory.PLAYERS, 0.22f * m, 1.85f);
                if (isPlayerInCave(MinecraftClient.getInstance())) {
                    world.playSound(player, entity.getX(), entity.getY(), entity.getZ(), SoundEvents.ENTITY_PLAYER_ATTACK_SWEEP, SoundCategory.PLAYERS, 0.5f * m, 0.65f);
                }
            }
            return ActionResult.PASS;
        });

        UseBlockCallback.EVENT.register((player, world, hand, hitResult) -> {
            if (world.isClient() && SoundifyConfig.INSTANCE.enableSoundReplacement) {
                float m = SoundifyConfig.INSTANCE.masterEffectVolume;
                BlockPos pos = hitResult.getBlockPos();
                world.playSound(player, pos.getX(), pos.getY(), pos.getZ(), SoundEvents.BLOCK_NOTE_BLOCK_HAT.value(), SoundCategory.BLOCKS, 0.65f * m, 1.35f);
                world.playSound(player, pos.getX(), pos.getY(), pos.getZ(), SoundEvents.BLOCK_BAMBOO_WOOD_PLACE, SoundCategory.BLOCKS, 0.45f * m, 1.4f);
            }
            return ActionResult.PASS;
        });

        PlayerBlockBreakEvents.AFTER.register((world, player, pos, state, blockEntity) -> {
            if (world.isClient() && SoundifyConfig.INSTANCE.enableSoundReplacement) {
                float m = SoundifyConfig.INSTANCE.masterEffectVolume;
                world.playSound(player, pos.getX(), pos.getY(), pos.getZ(), SoundEvents.BLOCK_AMETHYST_BLOCK_BREAK, SoundCategory.BLOCKS, 0.7f * m, 1.25f);
                if (isPlayerInCave(MinecraftClient.getInstance())) {
                    world.playSound(player, pos.getX(), pos.getY(), pos.getZ(), SoundEvents.BLOCK_BASALT_BREAK, SoundCategory.BLOCKS, 0.5f * m, 0.6f);
                }
            }
        });

        ClientTickEvents.END_CLIENT_TICK.register(c -> {
            if (c.player == null || c.world == null) return;
            float m = SoundifyConfig.INSTANCE.masterEffectVolume;

            boolean isScreenOpen = c.currentScreen != null;
            if (SoundifyConfig.INSTANCE.enableSoundReplacement && isScreenOpen != wasScreenOpen) {
                c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.BLOCK_WOODEN_BUTTON_CLICK_ON, SoundCategory.MASTER, 0.45f * m, isScreenOpen ? 1.55f : 1.25f);
            }
            wasScreenOpen = isScreenOpen;

            if (c.isPaused()) return;
            ticks++;

            int currentSlot = c.player.getInventory().getSelectedSlot();
            if (SoundifyConfig.INSTANCE.enableHotbarEquipSound && lastSelectedSlot != -1 && currentSlot != lastSelectedSlot) {
                ItemStack stack = c.player.getMainHandStack();
                Item held = stack.getItem();
                if (stack.isIn(ItemTags.SWORDS) || held instanceof AxeItem || held instanceof TridentItem || held instanceof MaceItem) {
                    c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ITEM_ARMOR_EQUIP_IRON.value(), SoundCategory.PLAYERS, 0.65f * m, 1.45f);
                    c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.BLOCK_CHAIN_PLACE, SoundCategory.PLAYERS, 0.4f * m, 1.6f);
                } else if (held instanceof BowItem || held instanceof CrossbowItem) {
                    c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ITEM_CROSSBOW_LOADING_START.value(), SoundCategory.PLAYERS, 0.55f * m, 1.4f);
                } else if (!stack.isEmpty()) {
                    c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.BLOCK_NOTE_BLOCK_HAT.value(), SoundCategory.PLAYERS, 0.35f * m, 1.65f);
                }
            }
            lastSelectedSlot = currentSlot;

            boolean isSwinging = c.player.handSwinging;
            if (SoundifyConfig.INSTANCE.enableSoundReplacement && isSwinging && !wasSwinging) {
                c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ENTITY_PLAYER_ATTACK_SWEEP, SoundCategory.PLAYERS, 0.4f * m, 1.45f);
            }
            wasSwinging = isSwinging;

            boolean isUsing = c.player.isUsingItem();
            if (SoundifyConfig.INSTANCE.enableSoundReplacement) {
                if (isUsing && ticks % 6 == 0) {
                    if (c.player.getActiveItem().getItem() instanceof BowItem) {
                        c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.BLOCK_NOTE_BLOCK_HARP.value(), SoundCategory.PLAYERS, 0.4f * m, 1.65f);
                    } else {
                        c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ENTITY_EXPERIENCE_ORB_PICKUP, SoundCategory.PLAYERS, 0.35f * m, 1.55f);
                    }
                }
                if (wasUsingItem && !isUsing && c.player.getMainHandStack().getItem() instanceof BowItem) {
                    c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ENTITY_ARROW_SHOOT, SoundCategory.PLAYERS, 0.85f * m, 1.45f);
                }
            }
            wasUsingItem = isUsing;

            if (SoundifyConfig.INSTANCE.enableWindSound && (c.player.isGliding() || c.player.getY() > 130.0) && ticks % 16 == 0) {
                double spd = c.player.getVelocity().length();
                c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ITEM_ELYTRA_FLYING, SoundCategory.WEATHER, (float)Math.min(0.85f, spd * 0.75f + 0.25f) * m, (float)Math.min(1.6f, 0.8f + spd * 0.5f));
            }

            double dist = c.player.distanceTraveled;
            if (dist - lastDist > 1.75) {
                lastDist = dist;
                if (SoundifyConfig.INSTANCE.enableSoundReplacement && c.player.isOnGround()) {
                    c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.BLOCK_AMETHYST_BLOCK_STEP, SoundCategory.PLAYERS, 0.35f * m, 1.15f);
                    if (SoundifyConfig.INSTANCE.enableCaveReverb && isPlayerInCave(c)) {
                        c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.BLOCK_DEEPSLATE_STEP, SoundCategory.PLAYERS, 0.45f * m, 0.65f);
                    }
                }
                if (SoundifyConfig.INSTANCE.enableArmorFoley) {
                    int pieces = 0;
                    for (EquipmentSlot s : new EquipmentSlot[]{EquipmentSlot.HEAD, EquipmentSlot.CHEST, EquipmentSlot.LEGS, EquipmentSlot.FEET}) {
                        if (!c.player.getEquippedStack(s).isEmpty()) pieces++;
                    }
                    if (pieces > 0) {
                        c.world.playSound(c.player, c.player.getX(), c.player.getY(), c.player.getZ(), SoundEvents.ITEM_ARMOR_EQUIP_CHAIN.value(), SoundCategory.PLAYERS, 0.2f * pieces * m, 1.3f + c.world.random.nextFloat() * 0.2f);
                    }
                }
            }
        });
    }

    public static boolean isPlayerInCave(MinecraftClient c) {
        if (c.player == null || c.world == null) return false;
        BlockPos p = c.player.getBlockPos();
        return p.getY() < 55 && !c.world.isSkyVisible(p);
    }
}
EOF

cat << 'EOF' > src/main/java/com/soundify/mod/mixin/SoundSystemMixin.java
package com.soundify.mod.mixin;
