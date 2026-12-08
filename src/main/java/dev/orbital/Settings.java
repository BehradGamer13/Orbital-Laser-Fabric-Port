package dev.orbital;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.util.HashMap;
import java.util.Map;
import java.util.Properties;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import net.fabricmc.loader.api.FabricLoader;

/** Per-player choices (the loaded laser, terrain damage). Terrain damage starts OFF: strikes are permanent. */
public final class Settings {
	public static final class Player {
		public String laser = "plasma";
		public boolean terrain = false;
		public int approach = 0;            // ahead, behind, left, right, overhead
		public int arrival = 0;             // snap, unfold, warp
		public int colour = 0;              // green, red, amber, blue, violet, white
		public final Map<String, Integer> laserColours = new HashMap<>();
		public boolean messages = true;
		public boolean hud = true;
		public boolean quality = false;     // false = fast, true = full
		public boolean payloadAlt = false;
		public boolean nukeAlt = false;
		public boolean shadows = true;
		public boolean knockback = true;
		public float flySpeed = 1.0f;
		public float skip = 0f;             // start the next strike this many seconds in (terrain off only)
		public Integer seedLock = null;      // 1..997, or null for a fresh game-time seed on each strike
		public int lastSeed = 1;

		public int colourFor(String laserKey) {
			return laserColours.getOrDefault(laserKey, laserKey.equals("downfall") ? 1 : 0);
		}

		public void setLaser(String laserKey) {
			this.laser = laserKey;
			this.colour = colourFor(laserKey);
		}

		public void setColour(int index) {
			this.colour = index;
			this.laserColours.put(this.laser, index);
		}
	}

	private static final Map<UUID, Player> ALL = new ConcurrentHashMap<>();

	private Settings() {}

	public static Player of(UUID id) {
		return ALL.computeIfAbsent(id, Settings::load);
	}

	/** Persist the settings the Horizon version keeps in its mod storage, keyed by player on this server. */
	public static void save(UUID id) {
		Player player = of(id);
		Properties properties = new Properties();
		properties.setProperty("laser", player.laser);
		properties.setProperty("terrain", Boolean.toString(player.terrain));
		properties.setProperty("approach", Integer.toString(player.approach));
		properties.setProperty("arrival", Integer.toString(player.arrival));
		properties.setProperty("colour", Integer.toString(player.colour));
		for (Laser laser : Laser.ALL) {
			properties.setProperty("colour_" + laser.key(), Integer.toString(player.colourFor(laser.key())));
		}
		properties.setProperty("messages", Boolean.toString(player.messages));
		properties.setProperty("hud", Boolean.toString(player.hud));
		properties.setProperty("quality", Boolean.toString(player.quality));
		properties.setProperty("payloadAlt", Boolean.toString(player.payloadAlt));
		properties.setProperty("nukeAlt", Boolean.toString(player.nukeAlt));
		properties.setProperty("shadows", Boolean.toString(player.shadows));
		properties.setProperty("knockback", Boolean.toString(player.knockback));
		properties.setProperty("flySpeed", Float.toString(player.flySpeed));
		properties.setProperty("seedLock", player.seedLock == null ? "random" : player.seedLock.toString());
		Path file = file(id);
		try {
			Files.createDirectories(file.getParent());
			try (var writer = Files.newBufferedWriter(file, StandardOpenOption.CREATE, StandardOpenOption.TRUNCATE_EXISTING)) {
				properties.store(writer, "Orbital Laser player settings");
			}
		} catch (IOException ex) {
			OrbitalMod.LOGGER.warn("Could not save Orbital Laser settings for player {}", id, ex);
		}
	}

	private static Player load(UUID id) {
		Player player = new Player();
		Path file = file(id);
		if (!Files.isRegularFile(file)) {
			return player;
		}
		Properties properties = new Properties();
		try (var reader = Files.newBufferedReader(file)) {
			properties.load(reader);
			String laser = properties.getProperty("laser", player.laser);
			if (Laser.byKey(laser) != null) player.laser = laser;
			player.terrain = bool(properties, "terrain", player.terrain);
			player.approach = bounded(properties, "approach", player.approach, 0, 4);
			player.arrival = bounded(properties, "arrival", player.arrival, 0, 2);
			int legacyColour = bounded(properties, "colour", player.colour, 0, 5);
			for (Laser laserEntry : Laser.ALL) {
				int defaultColour = laserEntry.key().equals("downfall") ? 1 : 0;
				int savedColour = bounded(properties, "colour_" + laserEntry.key(), defaultColour, 0, 5);
				if (laserEntry.key().equals(player.laser) && !properties.containsKey("colour_" + laserEntry.key())
						&& properties.containsKey("colour")) {
					savedColour = legacyColour;
				}
				player.laserColours.put(laserEntry.key(), savedColour);
			}
			player.colour = player.colourFor(player.laser);
			player.messages = bool(properties, "messages", player.messages);
			player.hud = bool(properties, "hud", player.hud);
			player.quality = bool(properties, "quality", player.quality);
			player.payloadAlt = bool(properties, "payloadAlt", player.payloadAlt);
			player.nukeAlt = bool(properties, "nukeAlt", player.nukeAlt);
			player.shadows = bool(properties, "shadows", player.shadows);
			player.knockback = bool(properties, "knockback", player.knockback);
			player.flySpeed = boundedFloat(properties, "flySpeed", player.flySpeed, 0.1f, 1000.0f);
			String seed = properties.getProperty("seedLock", "random");
			if (!seed.equals("random")) {
				try {
					int value = Integer.parseInt(seed);
					if (value >= 1 && value <= 997) player.seedLock = value;
				} catch (NumberFormatException ignored) {
					OrbitalMod.LOGGER.warn("Ignoring invalid saved Orbital Laser seed '{}' for player {}", seed, id);
				}
			}
		} catch (IOException ex) {
			OrbitalMod.LOGGER.warn("Could not load Orbital Laser settings for player {}", id, ex);
		}
		return player;
	}

	private static Path file(UUID id) {
		return FabricLoader.getInstance().getConfigDir().resolve("orbital").resolve("players").resolve(id + ".properties");
	}

	private static boolean bool(Properties properties, String key, boolean fallback) {
		String value = properties.getProperty(key);
		return value == null ? fallback : Boolean.parseBoolean(value);
	}

	private static int bounded(Properties properties, String key, int fallback, int min, int max) {
		try {
			return Math.max(min, Math.min(max, Integer.parseInt(properties.getProperty(key, Integer.toString(fallback)))));
		} catch (NumberFormatException ignored) {
			return fallback;
		}
	}

	private static float boundedFloat(Properties properties, String key, float fallback, float min, float max) {
		try {
			float value = Float.parseFloat(properties.getProperty(key, Float.toString(fallback)));
			return Float.isFinite(value) ? Math.max(min, Math.min(max, value)) : fallback;
		} catch (NumberFormatException ignored) {
			return fallback;
		}
	}
}
