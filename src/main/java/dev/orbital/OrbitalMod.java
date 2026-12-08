package dev.orbital;

import com.mojang.brigadier.arguments.BoolArgumentType;
import net.fabricmc.api.ModInitializer;
import net.fabricmc.fabric.api.command.v2.CommandRegistrationCallback;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.networking.v1.PayloadTypeRegistry;
import net.fabricmc.fabric.api.networking.v1.ServerPlayNetworking;
import net.fabricmc.fabric.api.networking.v1.ServerPlayConnectionEvents;
import net.minecraft.ChatFormatting;
import net.minecraft.commands.Commands;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.item.ItemStack;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

public class OrbitalMod implements ModInitializer {
	public static final String MOD_ID = "orbital";
	public static final Logger LOGGER = LoggerFactory.getLogger(MOD_ID);

	@Override
	public void onInitialize() {
		OrbitalSounds.register();
		OrbitalItems.register();
		ServerTickEvents.END_SERVER_TICK.register(server -> Strike.tickAll());
		ServerPlayConnectionEvents.JOIN.register((handler, sender, server) -> {
			ServerPlayer player = handler.getPlayer();
			Settings.Player settings = Settings.of(player.getUUID());
			if (settings.terrain && !mayDamageTerrain(player)) {
				settings.terrain = false;
				Settings.save(player.getUUID());
				player.sendSystemMessage(Component.literal("Terrain damage was turned off: operator permission is required"));
			}
			applyFlySpeed(player, settings.flySpeed);
			syncSettings(player);
		});

		PayloadTypeRegistry.serverboundPlay().register(Net.SelectLaser.TYPE, Net.SelectLaser.CODEC);
		PayloadTypeRegistry.serverboundPlay().register(Net.SetTerrain.TYPE, Net.SetTerrain.CODEC);
		PayloadTypeRegistry.serverboundPlay().register(Net.SetPreference.TYPE, Net.SetPreference.CODEC);
		PayloadTypeRegistry.serverboundPlay().register(Net.StopOwnedStrikes.TYPE, Net.StopOwnedStrikes.CODEC);
		PayloadTypeRegistry.clientboundPlay().register(Net.OpenWheel.TYPE, Net.OpenWheel.CODEC);
		PayloadTypeRegistry.clientboundPlay().register(Net.Shake.TYPE, Net.Shake.CODEC);
		PayloadTypeRegistry.clientboundPlay().register(Net.StrikeFx.TYPE, Net.StrikeFx.CODEC);
		PayloadTypeRegistry.clientboundPlay().register(Net.StrikeData.TYPE, Net.StrikeData.CODEC);
		PayloadTypeRegistry.clientboundPlay().register(Net.StopFx.TYPE, Net.StopFx.CODEC);
		PayloadTypeRegistry.clientboundPlay().register(Net.Flash.TYPE, Net.Flash.CODEC);
		PayloadTypeRegistry.clientboundPlay().register(Net.SettingsSync.TYPE, Net.SettingsSync.CODEC);
		ServerPlayNetworking.registerGlobalReceiver(Net.SelectLaser.TYPE, (payload, context) -> {
			if (Laser.byKey(payload.key()) != null) {
				Settings.of(context.player().getUUID()).setLaser(payload.key());
				Settings.save(context.player().getUUID());
				syncSettings(context.player());
			}
		});
		ServerPlayNetworking.registerGlobalReceiver(Net.SetTerrain.TYPE, (payload, context) -> {
			ServerPlayer player = context.player();
			if (payload.on() && !mayDamageTerrain(player)) {
				syncSettings(player);
				say(player, "Terrain damage needs operator permission");
				return;
			}
			Settings.of(player.getUUID()).terrain = payload.on();
			Settings.save(player.getUUID());
			syncSettings(player);
		});
		ServerPlayNetworking.registerGlobalReceiver(Net.SetPreference.TYPE, (payload, context) -> {
			ServerPlayer player = context.player();
			Settings.Player settings = Settings.of(player.getUUID());
			if (applyPreference(settings, payload.key(), payload.value(), payload.amount())) {
				Settings.save(player.getUUID());
				if (payload.key().equals("flyspeed")) applyFlySpeed(player, settings.flySpeed);
				syncSettings(player);
			}
		});
		ServerPlayNetworking.registerGlobalReceiver(Net.StopOwnedStrikes.TYPE, (payload, context) -> {
			ServerPlayer player = context.player();
			int count = Strike.stopOwned(player, context.server());
			say(player, count == 0 ? "No active strikes to stop" : "Stopped " + count + (count == 1 ? " strike" : " strikes"));
		});

		CommandRegistrationCallback.EVENT.register((dispatcher, registryAccess, environment) -> {
			var root = Commands.literal("orbital")
				.requires(Commands.hasPermission(Commands.LEVEL_GAMEMASTERS))
				.then(Commands.literal("give").executes(ctx -> {
					ServerPlayer p = ctx.getSource().getPlayerOrException();
					p.getInventory().add(new ItemStack(OrbitalItems.DESIGNATOR));
					p.getInventory().add(new ItemStack(OrbitalItems.REMOTE));
					say(p, "Orbital Laser Designator and Orbital Remote added to your inventory");
					return 1;
				}))
				.then(Commands.literal("terrain")
					.then(Commands.literal("on").executes(ctx -> terrain(ctx.getSource().getPlayerOrException(), true)))
					.then(Commands.literal("off").executes(ctx -> terrain(ctx.getSource().getPlayerOrException(), false))))
				.then(Commands.literal("stop").executes(ctx -> stop(ctx.getSource().getPlayerOrException(), ctx.getSource().getServer())))
				.then(Commands.literal("clear").executes(ctx -> stop(ctx.getSource().getPlayerOrException(), ctx.getSource().getServer())));
			for (Laser laser : Laser.ALL) {
				root = root.then(Commands.literal(laser.key()).executes(ctx -> {
					ServerPlayer p = ctx.getSource().getPlayerOrException();
					Settings.of(p.getUUID()).setLaser(laser.key());
					Settings.save(p.getUUID());
					syncSettings(p);
					boolean ported = Strike.isPorted(laser.key());
					say(p, "Loaded " + laser.title() + (ported ? "" : " (not ported to this Fabric version yet: it will not fire)"));
					return 1;
				}));
			}
			root = root
				.then(Commands.literal("wheel").executes(ctx -> {
					ServerPlayNetworking.send(ctx.getSource().getPlayerOrException(), new Net.OpenWheel());
					return 1;
				}))
				.then(choice("approach", new String[] {"ahead", "behind", "left", "right", "overhead"}, (s, i) -> s.approach = i))
				.then(choice("arrival", new String[] {"snap", "unfold", "warp"}, (s, i) -> s.arrival = i))
				.then(choice("colour", new String[] {"green", "red", "amber", "blue", "violet", "white"}, Settings.Player::setColour))
				.then(choice("quality", new String[] {"fast", "full"}, (s, i) -> s.quality = i == 1))
				.then(Commands.literal("seed")
					.executes(ctx -> seed(ctx.getSource().getPlayerOrException(), null))
					.then(Commands.literal("random").executes(ctx -> seed(ctx.getSource().getPlayerOrException(), 0)))
					.then(Commands.literal("lock").executes(ctx -> seed(ctx.getSource().getPlayerOrException(), -1)))
					.then(Commands.argument("value", com.mojang.brigadier.arguments.IntegerArgumentType.integer(1, 997))
						.executes(ctx -> seed(ctx.getSource().getPlayerOrException(), com.mojang.brigadier.arguments.IntegerArgumentType.getInteger(ctx, "value")))))
				.then(choice("payloadsound", new String[] {"main", "alt"}, (s, i) -> s.payloadAlt = i == 1))
				.then(choice("nukesound", new String[] {"main", "alt"}, (s, i) -> s.nukeAlt = i == 1))
				.then(choice("shadow", new String[] {"on", "off"}, (s, i) -> s.shadows = i == 0))
				.then(Commands.literal("knockback")
					.executes(ctx -> showKnockback(ctx.getSource().getPlayerOrException()))
					.then(Commands.literal("on").executes(ctx -> knockback(ctx.getSource().getPlayerOrException(), true)))
					.then(Commands.literal("off").executes(ctx -> knockback(ctx.getSource().getPlayerOrException(), false))))
				.then(choice("messages", new String[] {"on", "off"}, (s, i) -> s.messages = i == 0))
				.then(choice("hud", new String[] {"on", "off"}, (s, i) -> s.hud = i == 0))
				.then(Commands.literal("flyspeed")
					.executes(ctx -> showFlySpeed(ctx.getSource().getPlayerOrException()))
					.then(Commands.literal("reset").executes(ctx -> flySpeed(ctx.getSource().getPlayerOrException(), 1.0f)))
					.then(Commands.argument("times", com.mojang.brigadier.arguments.FloatArgumentType.floatArg(0.1f, 1000f))
						.executes(ctx -> flySpeed(ctx.getSource().getPlayerOrException(),
								com.mojang.brigadier.arguments.FloatArgumentType.getFloat(ctx, "times")))))
				.then(Commands.literal("skip")
					.then(Commands.argument("seconds", com.mojang.brigadier.arguments.FloatArgumentType.floatArg(0f, 120f))
						.executes(ctx -> {
							ServerPlayer p = ctx.getSource().getPlayerOrException();
							if (Settings.of(p.getUUID()).terrain) {
								say(p, "skip works with terrain damage off only");
								return 0;
							}
							Settings.of(p.getUUID()).skip = com.mojang.brigadier.arguments.FloatArgumentType.getFloat(ctx, "seconds");
							say(p, "The next strike starts " + Settings.of(p.getUUID()).skip + " s in");
							return 1;
						})));
			dispatcher.register(root);
		});
		LOGGER.info("Orbital Laser (Fabric port) loaded: Plasma, Godly, Black Hole and Meteor Storm so far");
	}

	/** `/orbital NAME option`: one literal per option, each storing its index in the player's settings. */
	private static com.mojang.brigadier.builder.LiteralArgumentBuilder<net.minecraft.commands.CommandSourceStack> choice(
			String name, String[] options, java.util.function.BiConsumer<Settings.Player, Integer> set) {
		var node = Commands.literal(name);
		for (int i = 0; i < options.length; i++) {
			final int idx = i;
			node = node.then(Commands.literal(options[i]).executes(ctx -> {
				ServerPlayer p = ctx.getSource().getPlayerOrException();
				set.accept(Settings.of(p.getUUID()), idx);
				Settings.save(p.getUUID());
				syncSettings(p);
				say(p, name + ": " + options[idx]);
				return 1;
			}));
		}
		return node;
	}

	private static int flySpeed(ServerPlayer p, float times) {
		Settings.of(p.getUUID()).flySpeed = times;
		Settings.save(p.getUUID());
		applyFlySpeed(p, times);
		syncSettings(p);
		say(p, "Fly speed " + times + "x");
		return 1;
	}

	private static int showFlySpeed(ServerPlayer p) {
		say(p, "Fly speed " + Settings.of(p.getUUID()).flySpeed + "x (/orbital flyspeed N or reset)");
		return 1;
	}

	private static void applyFlySpeed(ServerPlayer p, float times) {
		p.getAbilities().setFlyingSpeed(0.05f * times);
		p.onUpdateAbilities();
	}

	private static void syncSettings(ServerPlayer p) {
		Settings.Player s = Settings.of(p.getUUID());
		ServerPlayNetworking.send(p, new Net.SettingsSync(s.laser, s.terrain, s.approach, s.arrival, s.colour, s.messages,
				s.hud, s.quality, s.payloadAlt, s.nukeAlt, s.shadows, s.seedLock == null ? 0 : s.seedLock, s.knockback, s.flySpeed));
	}

	private static int knockback(ServerPlayer p, boolean enabled) {
		Settings.of(p.getUUID()).knockback = enabled;
		Settings.save(p.getUUID());
		syncSettings(p);
		say(p, "Knockback " + (enabled ? "ON" : "OFF"));
		return 1;
	}

	private static int showKnockback(ServerPlayer p) {
		say(p, "Knockback " + (Settings.of(p.getUUID()).knockback ? "ON" : "OFF") + " (/orbital knockback on|off)");
		return 1;
	}

	/** Accept only known per-player choices and validate every value at the server boundary. */
	private static boolean applyPreference(Settings.Player s, String key, int value, float amount) {
		return switch (key) {
			case "approach" -> { if (value < 0 || value > 4) yield false; s.approach = value; yield true; }
			case "arrival" -> { if (value < 0 || value > 2) yield false; s.arrival = value; yield true; }
			case "colour" -> { if (value < 0 || value > 5) yield false; s.setColour(value); yield true; }
			case "quality" -> { if (value < 0 || value > 1) yield false; s.quality = value == 1; yield true; }
			case "payloadsound" -> { if (value < 0 || value > 1) yield false; s.payloadAlt = value == 1; yield true; }
			case "nukesound" -> { if (value < 0 || value > 1) yield false; s.nukeAlt = value == 1; yield true; }
			case "shadow" -> { if (value < 0 || value > 1) yield false; s.shadows = value == 1; yield true; }
			case "messages" -> { if (value < 0 || value > 1) yield false; s.messages = value == 1; yield true; }
			case "hud" -> { if (value < 0 || value > 1) yield false; s.hud = value == 1; yield true; }
			case "knockback" -> { if (value < 0 || value > 1) yield false; s.knockback = value == 1; yield true; }
			case "seedLock" -> {
				if (value < -1 || value > 997) yield false;
				s.seedLock = value == -1 ? s.lastSeed : value == 0 ? null : value;
				yield true;
			}
			case "flyspeed" -> {
				if (!Float.isFinite(amount) || amount < 0.1f || amount > 1000f) yield false;
				s.flySpeed = amount;
				yield true;
			}
			default -> false;
		};
	}

	private static int terrain(ServerPlayer p, boolean on) {
		Settings.of(p.getUUID()).terrain = on;
		Settings.save(p.getUUID());
		syncSettings(p);
		say(p, on ? "Terrain damage ON" : "Terrain damage off");
		return 1;
	}

	private static int seed(ServerPlayer p, Integer value) {
		Settings.Player settings = Settings.of(p.getUUID());
		if (value == null) {
			say(p, settings.seedLock == null
					? "Seed: random; last strike used " + settings.lastSeed + " (/orbital seed lock to keep it)"
					: "Seed: locked at " + settings.seedLock + " (/orbital seed random to free it)");
			return 1;
		}
		settings.seedLock = value == 0 ? null : value == -1 ? settings.lastSeed : value;
		Settings.save(p.getUUID());
		syncSettings(p);
		say(p, settings.seedLock == null ? "Seed: random" : "Seed: locked at " + settings.seedLock);
		return 1;
	}

	private static int stop(ServerPlayer player, net.minecraft.server.MinecraftServer server) {
		int count = Strike.count();
		Strike.stopAll(server);
		say(player, count == 0 ? "No strikes on" : "Stopped " + count + (count == 1 ? " strike" : " strikes"));
		return count;
	}

	private static void say(ServerPlayer p, String text) {
		p.sendSystemMessage(Component.literal(text).withStyle(ChatFormatting.AQUA), false);
	}

	public static Identifier id(String path) {
		return Identifier.fromNamespaceAndPath(MOD_ID, path);
	}

	/** Whether this player may enable the permanent world-edit stage. */
	public static boolean mayDamageTerrain(ServerPlayer player) {
		return Commands.hasPermission(Commands.LEVEL_GAMEMASTERS).test(player.createCommandSourceStack());
	}
}
