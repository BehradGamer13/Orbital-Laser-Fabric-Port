package dev.orbital;

import java.util.ArrayList;
import java.util.List;
import java.util.PriorityQueue;
import net.fabricmc.fabric.api.networking.v1.ServerPlayNetworking;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.server.permissions.LevelBasedPermissionSet;
import net.minecraft.world.level.Level;
import net.minecraft.world.phys.Vec3;

/**
 * Strikes: the plans' commands played out in time order by the server tick. As many strikes as you like can be on at
 * once; they share the original's per-tick budgets (20,000 blocks and 400 commands a tick), taking turns, so a pile of big
 * craters does not freeze the game.
 */
public final class Strike {
	// Keep per-tick command bursts bounded. Backlogged timeline events continue on later ticks.
	private static final int BLOCK_BUDGET = 20_000;
	private static final int CMD_BUDGET = 400;
	private static final List<Strike> ACTIVE = new ArrayList<>();
	private static int turn;

	private record Node(long seq, Plan.Ev ev) {}

	/** What is left of this tick's allowance, shared by every strike that is on. */
	private static final class Budget {
		int blocks = BLOCK_BUDGET, cmds = CMD_BUDGET;
	}

	private final ServerPlayer player;
	private final Vec3 target;
	private final PriorityQueue<Node> queue = new PriorityQueue<>((a, b) -> {
		int c = Float.compare(a.ev.t(), b.ev.t());
		return c != 0 ? c : Long.compare(a.seq, b.seq);
	});
	private long seq;
	private int tick;
	private final int endTick;

	private Strike(ServerPlayer player, Vec3 target, List<Plan.Ev> events, float length) {
		this.player = player;
		this.target = target;
		this.endTick = (int) (length * 20);
		add(events);
	}

	private void add(List<Plan.Ev> events) {
		for (Plan.Ev e : events) {
			queue.add(new Node(seq++, e));
		}
	}

	/** The lasers whose plans are ported so far (the rest say so when loaded or fired). */
	public static boolean isPorted(String key) {
		return switch (key) {
			case "plasma", "godly", "blackhole", "meteor", "mothership", "planetkiller", "downfall", "payload", "nuke", "rod", "carpetbomb", "crystalbloom", "sinkhole" -> true;
			default -> false;
		};
	}

	/** How many strikes are on. */
	public static int count() {
		return ACTIVE.size();
	}

	/**
	 * /orbital stop: every strike ends now. What it still had waiting (blocks, sounds, particles, messages) is dropped, the chunks it
	 * had force-loaded are let go, its sounds are cut, and every player is told to clear its picture.
	 */
	public static void stopAll(MinecraftServer server) {
		for (Strike s : ACTIVE) {
			var src = s.player.createCommandSourceStack().withPermission(LevelBasedPermissionSet.OWNER).withSuppressedOutput();
			var commands = server.getCommands();
			for (Node n : s.queue) {
				if (n.ev.cmd() != null && n.ev.cmd().startsWith("forceload remove")) {
					try {
						commands.performPrefixedCommand(src, n.ev.cmd());
					} catch (RuntimeException ex) {
						OrbitalMod.LOGGER.warn("could not release chunks: {}", n.ev.cmd());
					}
				}
			}
			s.queue.clear();
		}
		ACTIVE.clear();
		for (ServerPlayer p : server.getPlayerList().getPlayers()) {
			ServerPlayNetworking.send(p, new Net.StopFx());
			var src = p.createCommandSourceStack().withPermission(LevelBasedPermissionSet.OWNER).withSuppressedOutput();
			for (String sound : OrbitalSounds.cutOnStop()) {
				try {
					server.getCommands().performPrefixedCommand(src, "stopsound @s * " + sound);
				} catch (RuntimeException ignored) {
					// (a sound that is not there)
				}
			}
		}
	}

	/** The wheel's stop control ends only this player's strikes and their sounds and picture. */
	public static int stopOwned(ServerPlayer owner, MinecraftServer server) {
		List<Strike> owned = ACTIVE.stream().filter(s -> s.player.getUUID().equals(owner.getUUID())).toList();
		var commands = server.getCommands();
		for (Strike s : owned) {
			var src = s.player.createCommandSourceStack().withPermission(LevelBasedPermissionSet.OWNER).withSuppressedOutput();
			for (Node n : s.queue) {
				if (n.ev.cmd() != null && n.ev.cmd().startsWith("forceload remove")) {
					try {
						commands.performPrefixedCommand(src, n.ev.cmd());
					} catch (RuntimeException ex) {
						OrbitalMod.LOGGER.warn("could not release chunks: {}", n.ev.cmd(), ex);
					}
				}
			}
			s.queue.clear();
		}
		ACTIVE.removeAll(owned);
		ServerPlayNetworking.send(owner, new Net.StopFx());
		var src = owner.createCommandSourceStack().withPermission(LevelBasedPermissionSet.OWNER).withSuppressedOutput();
		for (String sound : OrbitalSounds.cutOnStop()) {
			try {
				commands.performPrefixedCommand(src, "stopsound @s * " + sound);
			} catch (RuntimeException ignored) {
				// A sound may not have started for this player.
			}
		}
		return owned.size();
	}

	/** Plan a strike with the player's loaded laser at the hit, and start it. Returns false if it can't. */
	public static boolean start(ServerPlayer player, Vec3 point, int bx, int by, int bz, boolean terrain) {
		Laser laser = Laser.byKey(Settings.of(player.getUUID()).laser);
		ServerLevel level = (ServerLevel) player.level();
		String dim = level.dimension() == Level.OVERWORLD ? "minecraft:overworld"
				: level.dimension() == Level.NETHER ? "minecraft:the_nether" : "minecraft:the_end";
		Settings.Player opts = Settings.of(player.getUUID());
		if (terrain && !OrbitalMod.mayDamageTerrain(player)) {
			terrain = false;
			opts.terrain = false;
			Settings.save(player.getUUID());
			player.sendSystemMessage(net.minecraft.network.chat.Component.literal("Terrain damage was skipped: operator permission is required"));
		}
		if (terrain && (laser.key().equals("carpetbomb") || laser.key().equals("rod"))) {
			terrain = false;
			String limitation = laser.key().equals("carpetbomb")
					? "Carpet Bomb runs without terrain edits in this port; its source-derived visuals and effects still play."
					: "Rod from God runs without terrain edits in this port; its source-derived visuals and effects still play.";
			player.sendSystemMessage(net.minecraft.network.chat.Component.literal(limitation));
		}
		int seed = opts.seedLock != null ? opts.seedLock : (int) Math.floorMod(level.getGameTime(), 997L) + 1;
		opts.lastSeed = seed;
		float shaderSeed = seed;
		double[] me = {player.getX(), player.getY(), player.getZ()};
		List<Plan.Ev> events;
		switch (laser.key()) {
			case "plasma", "godly", "blackhole" ->
				events = StandardPlan.plan(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, shaderSeed, me);
			case "planetkiller" -> events = BigPlans.planetKiller(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, shaderSeed, me);
			case "downfall" -> events = BigPlans.downfall(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, shaderSeed, me, opts.approach);
			case "payload" -> events = BigPlans.payload(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, shaderSeed, me, opts.payloadAlt);
			case "nuke" -> events = BigPlans.nuke(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, shaderSeed, me, opts.nukeAlt);
			case "rod" -> events = RodPlan.plan(laser, bx, by, bz, point.x, point.y, point.z, shaderSeed, me);
			case "carpetbomb" -> events = CarpetPlan.plan(laser, bx, by, bz, point.x, point.y, point.z, shaderSeed, me);
			case "crystalbloom" -> events = BigPlans.crystalBloom(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, shaderSeed, me);
			case "sinkhole" -> events = BigPlans.sinkhole(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, shaderSeed, me);
			case "mothership" -> events = MothershipPlan.plan(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, me, opts.approach, shaderSeed);
			case "meteor" -> events = MeteorPlan.plan(laser, bx, by, bz, point.x, point.y, point.z, terrain, dim, shaderSeed, me);
			default -> {
				return false;
			}
		}
		events = new ArrayList<>(events);
		// A far target (out where only Voxy's distant terrain shows) is not loaded on the server: keep the land the strike works
		// on loaded while it works. (The big lasers already do this for themselves.)
		double dist = Math.sqrt(Math.pow(me[0] - point.x, 2) + Math.pow(me[2] - point.z, 2));
		int ownRadius = switch (laser.key()) {
			case "plasma", "godly", "blackhole" -> 70;
			case "meteor" -> 260;
			default -> 0;
		};
		if (ownRadius > 0 && terrain && dist > 80) {
			int tile = 192;
			for (int x = (int) Math.floor(point.x - ownRadius); x < point.x + ownRadius; x += tile) {
				for (int z = (int) Math.floor(point.z - ownRadius); z < point.z + ownRadius; z += tile) {
					int x1 = (int) Math.min(x + tile - 1, Math.floor(point.x + ownRadius));
					int z1 = (int) Math.min(z + tile - 1, Math.floor(point.z + ownRadius));
					events.add(new Plan.Ev(0.0f, "forceload add " + x + " " + z + " " + x1 + " " + z1, null));
					events.add(new Plan.Ev(laser.length() - 0.2f, "forceload remove " + x + " " + z + " " + x1 + " " + z1, null));
				}
			}
		}
		Strike s = new Strike(player, point, events, laser.length());
		if (laser.index() <= 6 || laser.index() == 9 || laser.index() == 10 || laser.index() == 11 || laser.index() == 18) {
			// The translated screen passes: strike.wgsl covers indices 0-4, Downfall and Planet Killer have dedicated passes,
			// and Payload, Nuke, Rod and Carpet Bomb have table-driven passes.
			double wing = Math.atan2(player.getZ() - point.z, player.getX() - point.x);
			float offset = !terrain && opts.skip > 0f ? opts.skip : 0f;
			if (laser.index() == 9 || laser.index() == 10 || laser.index() == 11 || laser.index() == 18) {
				boolean nuke = laser.index() == 10;
				double gy = by + 1.0;
				double[] rel = {player.getX() - (bx + 0.5), player.getY() - gy, player.getZ() - (bz + 0.5)};
				var ground = (java.util.function.BiFunction<Integer, Integer, Double>) (x, z) ->
						level.hasChunk(x >> 4, z >> 4)
								? Double.valueOf(level.getHeight(net.minecraft.world.level.levelgen.Heightmap.Types.MOTION_BLOCKING_NO_LEAVES, x, z) - gy)
								: null;
				int[] words = switch (laser.index()) {
					case 11 -> ShaderTables.buildRod(shaderSeed, rel, bx, bz, ground);
					case 18 -> ShaderTables.buildCarpetBomb(shaderSeed, rel, bx, bz, ground);
					default -> ShaderTables.build(nuke, shaderSeed, rel, bx, bz, ground);
				};
				ServerPlayNetworking.send(player, new Net.StrikeData(words));
			}
			ServerPlayNetworking.send(player, new Net.StrikeFx(laser.index(), point.x, point.y, point.z, bx, by, bz, (float) wing,
					shaderSeed, opts.approach, opts.arrival, opts.colour, offset, laser.length(),
					(float) player.getX(), (float) player.getY(), (float) player.getZ(), opts.shadows ? 0 : 1));
		}
		if (!terrain && opts.skip > 0f) {
			// look at one moment without sitting through the rest: start that far in, dropping what came before
			s.tick = (int) (opts.skip * 20);
			s.queue.removeIf(n -> n.ev.t() < opts.skip && n.ev.job() == null);
			opts.skip = 0f;
		}
		ACTIVE.add(s);
		return true;
	}

	/** Called every server tick: each strike takes its turn at the shared budget, the one that went first rotating. */
	public static void tickAll() {
		if (ACTIVE.isEmpty()) {
			return;
		}
		Budget budget = new Budget();
		int n = ACTIVE.size();
		for (int k = 0; k < n; k++) {
			Strike s = ACTIVE.get((turn + k) % n);
			s.step(budget);
			s.tick++;
		}
		turn++;
		ACTIVE.removeIf(s -> s.tick > s.endTick && s.queue.isEmpty());
	}

	private void step(Budget budget) {
		float now = tick / 20f;
		var src = player.createCommandSourceStack().withPermission(LevelBasedPermissionSet.OWNER).withSuppressedOutput();
		var commands = ((ServerLevel) player.level()).getServer().getCommands();
		while (!queue.isEmpty() && queue.peek().ev.t() <= now) {
			Plan.Ev due = queue.peek().ev;
			boolean internalEffect = due.job() == null && due.cmd() != null && due.cmd().startsWith("@");
			if (!internalEffect && (budget.cmds <= 0 || budget.blocks <= 0)) {
				break;
			}
			Plan.Ev e = queue.poll().ev;
			if (e.job() != null) {
				add(e.job().get());
				continue;
			}
			if (e.cmd().startsWith("title @s actionbar") && !Settings.of(player.getUUID()).messages) {
				continue;
			}
			if (e.cmd().startsWith("@")) {
				if (e.cmd().startsWith("@shove ")) {
					applyKnockback(e.cmd());
				} else {
					clientEffect(e.cmd());
				}
				continue;
			}
			String command = e.cmd();
			if (!Settings.of(player.getUUID()).quality) {
				command = reduceParticleCount(command);
			}
			budget.blocks -= volume(command);
			budget.cmds--;
			try {
				commands.performPrefixedCommand(src, command);
			} catch (RuntimeException ex) {
				OrbitalMod.LOGGER.warn("strike command failed: {}", e.cmd(), ex);
			}
		}
	}

	/** Apply the Horizon Nuke's blast-front push to its owner when knockback is enabled. */
	private void applyKnockback(String command) {
		if (!Settings.of(player.getUUID()).knockback) {
			return;
		}
		String[] t = command.split(" ");
		try {
			if (t.length != 7) return;
			double fromX = Double.parseDouble(t[1]);
			double fromZ = Double.parseDouble(t[3]);
			float out = Float.parseFloat(t[4]);
			float up = Float.parseFloat(t[5]);
			double reach = Math.max(1.0, Double.parseDouble(t[6]));
			double dx = player.getX() - fromX;
			double dz = player.getZ() - fromZ;
			double distance = Math.hypot(dx, dz);
			double u = Math.max(0.0, Math.min(1.0, (distance - reach / 3.0) / (reach * 2.0 / 3.0)));
			double close = 1.0 + 0.125 * Math.max(0.0, 1.0 - distance / (reach / 3.0));
			double share = close * (1.0 - u * u * (3.0 - 2.0 * u));
			if (share < 0.03) return;
			double ux = distance > 0.5 ? dx / distance : 0.0;
			double uz = distance > 0.5 ? dz / distance : 1.0;
			player.push(ux * out * share, up * (0.35 + 0.65 * Math.min(share, 1.0)), uz * out * share);
		} catch (RuntimeException ex) {
			OrbitalMod.LOGGER.warn("bad knockback effect: {}", command, ex);
		}
	}

	/** Fast quality retains the particle effect while asking clients to render roughly one quarter as many particles. */
	private static String reduceParticleCount(String command) {
		if (!command.startsWith("particle ")) {
			return command;
		}
		String[] parts = command.split(" ");
		if (parts.length < 10) {
			return command;
		}
		try {
			int count = Integer.parseInt(parts[9]);
			if (count > 1) {
				parts[9] = Integer.toString(Math.max(1, count / 4));
				return String.join(" ", parts);
			}
		} catch (NumberFormatException ignored) {
			// Leave unfamiliar particle syntax untouched.
		}
		return command;
	}

	/** Effects on the player's own screen: @shake strength seconds / @flash rgb alpha in hold out. */
	private void clientEffect(String cmd) {
		String[] t = cmd.split(" ");
		try {
			if (t[0].equals("@shake")) {
				ServerPlayNetworking.send(player, new Net.Shake(Float.parseFloat(t[1]), Float.parseFloat(t[2])));
			} else if (t[0].equals("@flash")) {
				// a flash seen from far off is dimmer: the further the strike, the fainter (never quite nothing)
				double dist = player.position().distanceTo(target);
				float vis = (float) Math.max(0.04, Math.min(1.0, 1.6 / (1.0 + dist / 120.0)));
				ServerPlayNetworking.send(player, new Net.Flash(Integer.parseInt(t[1]), Float.parseFloat(t[2]) * vis,
						Float.parseFloat(t[3]), Float.parseFloat(t[4]), Float.parseFloat(t[5])));
			}
		} catch (RuntimeException ex) {
			OrbitalMod.LOGGER.warn("bad client effect: {}", cmd);
		}
	}

	/** Blocks a /fill command touches (others count as 1). */
	private static int volume(String cmd) {
		if (!cmd.startsWith("fill ")) {
			return 1;
		}
		String[] t = cmd.split(" ");
		if (t.length < 8) {
			return 1;
		}
		try {
			long v = 1;
			for (int i = 0; i < 3; i++) {
				v *= Math.abs(coord(t[4 + i]) - coord(t[1 + i])) + 1;
			}
			return (int) Math.min(v, Integer.MAX_VALUE);
		} catch (NumberFormatException ex) {
			return 1;
		}
	}

	private static long coord(String s) {
		if (s.startsWith("~")) {
			return s.length() == 1 ? 0 : Long.parseLong(s.substring(1));
		}
		return Long.parseLong(s);
	}
}
