package dev.orbital.client;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import net.fabricmc.loader.api.FabricLoader;

/** What the wheel last chose, remembered between sessions in config/orbital.txt. */
public final class ClientState {
	public static String laser = "plasma";
	public static boolean terrain = false;
	/** Whether the Payload's and the Nuke's alternative blast sound is picked (see /orbital payloadsound, nukesound). */
	public static boolean payloadAlt = false;
	public static boolean nukeAlt = false;
	public static boolean quality = false;
	public static boolean messages = true;
	public static boolean hud = true;
	public static boolean shadows = true;
	public static boolean knockback = true;
	public static float flySpeed = 1.0f;
	public static int approach = 0;
	public static int arrival = 0;
	public static int colour = 0;
	/** Zero follows the reference's random-per-strike seed; -1 locks the server's most recent seed. */
	public static int seedLock = 0;

	private ClientState() {}

	private static Path file() {
		return FabricLoader.getInstance().getConfigDir().resolve("orbital.txt");
	}

	public static void load() {
		try {
			for (String line : Files.readAllLines(file())) {
				if (line.startsWith("laser:")) {
					laser = line.substring(6).trim();
				} else if (line.startsWith("quality:")) {
					quality = Boolean.parseBoolean(line.substring(8).trim());
				} else if (line.startsWith("messages:")) {
					messages = Boolean.parseBoolean(line.substring(9).trim());
				} else if (line.startsWith("hud:")) {
					hud = Boolean.parseBoolean(line.substring(4).trim());
				} else if (line.startsWith("approach:")) {
					approach = parseIndex(line.substring(9));
				} else if (line.startsWith("arrival:")) {
					arrival = parseIndex(line.substring(8));
				} else if (line.startsWith("colour:")) {
					colour = parseIndex(line.substring(7));
				} else if (line.startsWith("seedLock:")) {
					seedLock = parseSeedLock(line.substring(9));
				} else if (line.startsWith("shadows:")) {
					shadows = Boolean.parseBoolean(line.substring(8).trim());
				} else if (line.startsWith("knockback:")) {
					knockback = Boolean.parseBoolean(line.substring(10).trim());
				} else if (line.startsWith("flySpeed:")) {
					flySpeed = parseFlySpeed(line.substring(9), flySpeed);
				}
			}
		} catch (IOException ignored) {
			// first run
		}
	}

	public static void save() {
		try {
			Files.write(file(), List.of("laser:" + laser, "quality:" + quality, "messages:" + messages, "hud:" + hud,
					"approach:" + approach, "arrival:" + arrival, "colour:" + colour, "seedLock:" + seedLock,
					"shadows:" + shadows, "knockback:" + knockback, "flySpeed:" + flySpeed));
		} catch (IOException ignored) {
			// not worth failing for
		}
	}

	private static int parseIndex(String value) {
		try { return Math.max(0, Integer.parseInt(value.trim())); }
		catch (NumberFormatException ignored) { return 0; }
	}

	private static int parseSeedLock(String value) {
		try {
			int parsed = Integer.parseInt(value.trim());
			return parsed == -1 || (parsed >= 0 && parsed <= 997) ? parsed : 0;
		} catch (NumberFormatException ignored) {
			return 0;
		}
	}

	private static float parseFlySpeed(String value, float fallback) {
		try {
			float parsed = Float.parseFloat(value.trim());
			return Float.isFinite(parsed) ? Math.max(0.1f, Math.min(1000f, parsed)) : fallback;
		} catch (NumberFormatException ignored) {
			return fallback;
		}
	}
}
