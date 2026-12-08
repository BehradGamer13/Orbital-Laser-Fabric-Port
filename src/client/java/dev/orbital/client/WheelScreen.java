package dev.orbital.client;

import dev.orbital.Laser;
import dev.orbital.Net;
import java.util.List;
import net.fabricmc.fabric.api.client.networking.v1.ClientPlayNetworking;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.Button;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.client.input.KeyEvent;
import net.minecraft.client.input.MouseButtonEvent;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;

/** Radial laser selector inspired by the original Orbital Laser wheel. */
public final class WheelScreen extends Screen {
	private static final String[] CATEGORIES = {"BEAMS", "ORBIT", "BOMBS", "STORMS", "EARTH"};
	private static final List<List<String>> CATEGORY_KEYS = List.of(
			List.of("plasma", "godly", "blackhole", "planetkiller"),
			List.of("mothership", "downfall"),
			List.of("payload", "nuke", "rod", "carpetbomb"),
			List.of("meteor"),
			List.<String>of());
	private int category;
	private boolean settingsOpen;

	public WheelScreen() { super(Component.literal("Orbital Laser")); }
	@Override public boolean isPauseScreen() { return false; }

	@Override
	protected void init() {
		int cx = this.width / 2, cy = this.height / 2 - 22;
		int radius = wheelRadius();
		if (settingsOpen) {
			int left = cx - 160, top = cy - 85;
			addSettingsButton(left, top, "PARTICLE QUALITY: " + (ClientState.quality ? "FULL" : "FAST"), () -> {
				ClientState.quality = !ClientState.quality;
				setPreference("quality", ClientState.quality ? 1 : 0);
			});
			addSettingsButton(left, top + 16, "MESSAGES: " + (ClientState.messages ? "ON" : "OFF"), () -> {
				ClientState.messages = !ClientState.messages;
				setPreference("messages", ClientState.messages ? 1 : 0);
			});
			addSettingsButton(left, top + 32, "STATUS PANEL: " + (ClientState.hud ? "ON" : "OFF"), () -> {
				ClientState.hud = !ClientState.hud;
				setPreference("hud", ClientState.hud ? 1 : 0);
			});
			addSettingsButton(left, top + 48, "SEED: " + (ClientState.seedLock == 0 ? "RANDOM" : ClientState.seedLock == -1 ? "LOCK LAST" : ClientState.seedLock) + "  (EDIT)", () ->
				Minecraft.getInstance().gui.setScreen(new SeedScreen(this)));
			addSettingsButton(left, top + 64, "APPROACH: " + new String[] {"AHEAD", "BEHIND", "LEFT", "RIGHT", "OVERHEAD"}[ClientState.approach], () -> {
				ClientState.approach = (ClientState.approach + 1) % 5;
				setPreference("approach", ClientState.approach);
			});
			addSettingsButton(left, top + 80, "ARRIVAL: " + new String[] {"SNAP", "UNFOLD", "WARP"}[ClientState.arrival], () -> {
				ClientState.arrival = (ClientState.arrival + 1) % 3;
				setPreference("arrival", ClientState.arrival);
			});
			addSettingsButton(left, top + 96, "COLOUR: " + new String[] {"GREEN", "RED", "AMBER", "BLUE", "VIOLET", "WHITE"}[ClientState.colour], () -> {
				ClientState.colour = (ClientState.colour + 1) % 6;
				setPreference("colour", ClientState.colour);
			});
			addSettingsButton(left, top + 112, "CLOUD SHADOWS: " + (ClientState.shadows ? "ON" : "OFF"), () -> {
				ClientState.shadows = !ClientState.shadows;
				setPreference("shadow", ClientState.shadows ? 1 : 0);
			});
			addSettingsButton(left, top + 128, "KNOCKBACK: " + (ClientState.knockback ? "ON" : "OFF"), () -> {
				ClientState.knockback = !ClientState.knockback;
				setPreference("knockback", ClientState.knockback ? 1 : 0);
			});
			addSettingsButton(left, top + 144, "PAYLOAD BLAST: " + (ClientState.payloadAlt ? "ALT" : "MAIN"), () -> {
				ClientState.payloadAlt = !ClientState.payloadAlt;
				setPreference("payloadsound", ClientState.payloadAlt ? 1 : 0);
			});
			addSettingsButton(left, top + 160, "NUKE BLAST: " + (ClientState.nukeAlt ? "ALT" : "MAIN"), () -> {
				ClientState.nukeAlt = !ClientState.nukeAlt;
				setPreference("nukesound", ClientState.nukeAlt ? 1 : 0);
			});
			addSettingsButton(left, top + 176, "FLY SPEED: " + ClientState.flySpeed + "x  (EDIT)", () ->
				Minecraft.getInstance().gui.setScreen(new FlySpeedScreen(this)));
			this.addRenderableWidget(Button.builder(Component.literal("DONE"), b -> {
				settingsOpen = false;
				ClientState.save();
				this.rebuildWidgets();
			}).bounds(cx - 160, top + 204, 320, 18).build());
			return;
		}
		this.addRenderableWidget(Button.builder(Component.empty(), b -> {
			ClientState.terrain = !ClientState.terrain;
			setTerrain();
		}).bounds(38, 20, 182, 29).build());
		this.addRenderableWidget(Button.builder(Component.empty(), b -> {
			settingsOpen = true;
			this.rebuildWidgets();
		})
				.bounds(this.width - 142, 20, 104, 29).build());
		this.addRenderableWidget(Button.builder(Component.empty(), b ->
				ClientPlayNetworking.send(new Net.StopOwnedStrikes()))
				.bounds(cx - 52, 20, 104, 29).build());
		this.addRenderableWidget(Button.builder(Component.empty(), b -> {
			category = Math.floorMod(category - 1, CATEGORIES.length);
			this.rebuildWidgets();
		}).bounds(cx - radius - 68, cy - 22, 54, 50).build());
		this.addRenderableWidget(Button.builder(Component.empty(), b -> {
			category = (category + 1) % CATEGORIES.length;
			this.rebuildWidgets();
		}).bounds(cx + radius + 14, cy - 22, 54, 50).build());
		List<Laser> items = lasers();
		for (int i = 0; i < items.size(); i++) {
			Laser laser = items.get(i);
			double angle = (Math.PI * 2.0 * i / items.size()) - Math.PI / 2.0;
			int x = cx + (int) (Math.sin(angle) * radius * 0.77);
			int y = cy - (int) (Math.cos(angle) * radius * 0.77);
			this.addRenderableWidget(Button.builder(Component.empty(), b -> select(laser))
					.bounds(x - 46, y - 19, 92, 38).build());
		}
	}

	private void addSettingsButton(int x, int y, String label, Runnable action) {
		this.addRenderableWidget(Button.builder(Component.literal(label), button -> {
			action.run();
			ClientState.save();
			this.rebuildWidgets();
		}).bounds(x, y, 320, 16).build());
	}

	private int wheelRadius() {
		return Math.max(112, Math.min(174, Math.min(this.height / 2 - 92, this.width / 3 - 25)));
	}

	private void select(Laser selected) {
		ClientState.laser = selected.key();
		ClientState.save();
		ClientPlayNetworking.send(new Net.SelectLaser(selected.key()));
	}

	private List<Laser> lasers() {
		return CATEGORY_KEYS.get(category).stream().map(Laser::byKey)
				.filter(laser -> laser != null && Laser.READY.contains(laser)).toList();
	}

	static void setPreference(String key, int value) {
		setPreference(key, value, 0.0f);
	}

	static void setPreference(String key, int value, float amount) {
		if (Minecraft.getInstance().player != null) {
			ClientPlayNetworking.send(new Net.SetPreference(key, value, amount));
		}
	}

	private static void setTerrain() {
		if (Minecraft.getInstance().player != null) {
			ClientPlayNetworking.send(new Net.SetTerrain(ClientState.terrain));
		}
	}

	@Override
	public boolean mouseClicked(MouseButtonEvent event, boolean doubleClick) {
		double mouseX = event.x(), mouseY = event.y();
		int button = event.button();
		if (button != 0) return super.mouseClicked(event, doubleClick);
		int cx = this.width / 2;
		int cy = this.height / 2 - 22;
		if (settingsOpen) return super.mouseClicked(event, doubleClick);
		if (super.mouseClicked(event, doubleClick)) return true;
		if (mouseY < 52 && mouseX < 250) {
			ClientState.terrain = !ClientState.terrain;
			setTerrain();
			return true;
		}
		if (mouseY < 52 && mouseX > this.width - 170) { settingsOpen = true; return true; }
		if (mouseY > cy - 24 && mouseY < cy + 24 && Math.abs(mouseX - cx) > 180) {
			category = Math.floorMod(category + (mouseX < cx ? -1 : 1), CATEGORIES.length);
			return true;
		}
		double dx = mouseX - cx, dy = mouseY - cy;
		double radius = Math.sqrt(dx * dx + dy * dy);
		int count = lasers().size();
		if (radius > 48 && radius < 200 && count > 0) {
			double angle = Math.atan2(dy, dx) + Math.PI / 2.0;
			if (angle < 0) angle += Math.PI * 2.0;
			int index = Math.floorMod((int) Math.floor(angle / (Math.PI * 2.0) * count + 0.5), count);
			Laser selected = lasers().get(index);
			select(selected);
			return true;
		}
		return super.mouseClicked(event, doubleClick);
	}

	@Override
	public boolean keyPressed(KeyEvent event) {
		int keyCode = event.key();
		if (keyCode == 263) { category = Math.floorMod(category - 1, CATEGORIES.length); return true; }
		if (keyCode == 262) { category = (category + 1) % CATEGORIES.length; return true; }
		if (keyCode == 256) { this.onClose(); return true; }
		return super.keyPressed(event);
	}

	@Override
	public boolean mouseScrolled(double mouseX, double mouseY, double horizontalAmount, double verticalAmount) {
		if (verticalAmount != 0) category = Math.floorMod(category + (verticalAmount < 0 ? 1 : -1), CATEGORIES.length);
		return true;
	}

	@Override
	public void extractRenderState(GuiGraphicsExtractor g, int mx, int my, float delta) {
		int cx = this.width / 2, cy = this.height / 2 - 22;
		if (settingsOpen) {
			g.fill(0, 0, this.width, this.height, 0xC8080C12);
			super.extractRenderState(g, mx, my, delta);
			drawSettings(g, cx, cy);
			return;
		}
		super.extractRenderState(g, mx, my, delta);
		int radius = wheelRadius();
		g.fill(0, 0, this.width, this.height, 0x66040A12);
		g.fill(38, 20, 220, 49, 0xEE080C12);
		g.text(this.font, Component.literal("TERRAIN DAMAGE  " + (ClientState.terrain ? "ON" : "OFF")), 49, 30,
				ClientState.terrain ? 0xFFFF766D : 0xFF70D99A);
		g.fill(this.width - 142, 20, this.width - 38, 49, 0xEE080C12);
		g.centeredText(this.font, "SETTINGS", this.width - 90, 30, 0xFFF1F2F4);
		g.fill(cx - 52, 20, cx + 52, 49, 0xEE180D12);
		g.centeredText(this.font, "STOP STRIKES", cx, 30, 0xFFFF9188);

		// Concentric disk and radar rings. Drawing only narrow spans keeps this inexpensive.
		disk(g, cx, cy, radius + 3, 0xAA75849A);
		disk(g, cx, cy, radius, 0xEF0B1018);
		disk(g, cx, cy, radius - 5, 0xFF18212E);
		disk(g, cx, cy, radius - 18, 0xFF080D14);
		for (int ring : new int[] {84, 66, 48, 30}) {
			disk(g, cx, cy, ring, 0xFF26313F);
			disk(g, cx, cy, ring - 2, 0xFF0A1018);
		}
		Laser preview = Laser.byKey(ClientState.laser);
		if (preview != null) {
			int craterRadius = Math.max(5, Math.min(37, preview.bowlR() * 37 / 240));
			disk(g, cx, cy, craterRadius + 5, 0xA8845532);
			disk(g, cx, cy, craterRadius, 0xC9211512);
			g.centeredText(this.font, "CRATER", cx, cy - 15, 0xFFFFD18B);
			g.centeredText(this.font, "~" + (preview.bowlR() * 2) + " BLOCKS", cx, cy + 2, 0xFFE7D8C6);
		}
		for (int i = 0; i < 72; i++) {
			double a = i * Math.PI / 36.0;
			int r1 = radius - (i % 6 == 0 ? 10 : 5);
			int x = cx + (int) (Math.sin(a) * r1), y = cy - (int) (Math.cos(a) * r1);
			g.fill(x, y, x + 2, y + 2, 0x887D91AA);
		}
		g.fill(cx - 1, cy - 72, cx + 1, cy + 72, 0x555C7692);
		g.fill(cx - 72, cy - 1, cx + 72, cy + 1, 0x555C7692);
		g.fill(cx - 3, cy - 3, cx + 4, cy + 4, 0xFFFFD18B);
		g.centeredText(this.font, "YOU", cx, cy + 54, 0xFFDEE5ED);

		List<Laser> items = lasers();
		if (items.isEmpty()) {
			g.centeredText(this.font, "MORE LASERS", cx, cy - 7, 0xFFB7C2CF);
			g.centeredText(this.font, "BEING PORTED", cx, cy + 8, 0xFF8291A2);
		}
		for (int i = 0; i < items.size(); i++) {
			Laser laser = items.get(i);
			double angle = (Math.PI * 2.0 * i / items.size()) - Math.PI / 2.0;
			int x = cx + (int) (Math.sin(angle) * radius * 0.77);
			int y = cy - (int) (Math.cos(angle) * radius * 0.77);
			boolean loaded = laser.key().equals(ClientState.laser);
			g.fill(x - 48, y - 27, x + 48, y + 27, loaded ? 0xE7444C56 : 0xD90A1018);
			g.blit(icon(laser), x - 8, y - 24, 16, 16, 0, 0, 16, 16);
			g.centeredText(this.font, laser.title(), x, y - 5, loaded ? 0xFFFFD18B : 0xFFF0F2F5);
			g.centeredText(this.font, loaded ? "LOADED" : "SELECT", x, y + 9, loaded ? 0xFFFFC45C : 0xFF8DA0B4);
		}
		g.fill(cx - 32, cy - radius - 23, cx + 32, cy - radius - 5, 0xEE0A1018);
		g.centeredText(this.font, CATEGORIES[category], cx, cy - radius - 17, 0xFFFFFFFF);
		g.fill(cx - radius - 68, cy - 22, cx - radius - 14, cy + 28, 0xDD080D15);
		g.centeredText(this.font, "‹", cx - radius - 41, cy - 7, 0xFFFFFFFF);
		g.centeredText(this.font, "PREV", cx - radius - 41, cy + 9, 0xFF9BAABC);
		g.fill(cx + radius + 14, cy - 22, cx + radius + 68, cy + 28, 0xDD080D15);
		g.centeredText(this.font, "›", cx + radius + 41, cy - 7, 0xFFFFFFFF);
		g.centeredText(this.font, "NEXT", cx + radius + 41, cy + 9, 0xFF9BAABC);

		int plateTop = this.height - 82;
		g.fill(this.width / 2 - 330, plateTop, this.width / 2 + 330, this.height - 12, 0xE9090D13);
		Laser loaded = Laser.byKey(ClientState.laser);
		if (loaded != null) {
			g.blit(icon(loaded), this.width / 2 - 316, plateTop + 10, 48, 48, 0, 0, 16, 16);
			g.text(this.font, loaded.title(), this.width / 2 - 258, plateTop + 10, 0xFFF3F4F7);
			g.textWithWordWrap(this.font, Component.literal(loaded.blurb()), this.width / 2 - 258, plateTop + 28, 335, 0xFFB7C2CF);
			g.text(this.font, "RUNS  " + loaded.length() + "s", this.width / 2 + 100, plateTop + 20, 0xFFCCD4DF);
			g.text(this.font, "RANGE  " + loaded.range() + " blocks", this.width / 2 + 100, plateTop + 34, 0xFFCCD4DF);
			g.text(this.font, "CRATER  " + (loaded.bowlR() * 2) + " blocks", this.width / 2 + 100, plateTop + 48, 0xFFCCD4DF);
		}
	}

	private void drawSettings(GuiGraphicsExtractor g, int cx, int cy) {
		int left = cx - 180, top = cy - 125;
		roundedPanel(g, left, top, cx + 180, cy + 148, 0xFF64778D, 0xF20C121B);
		g.centeredText(this.font, "ORBITAL SETTINGS", cx, top + 13, 0xFFF4F7FB);
		g.centeredText(this.font, "Click an option to cycle through its values", cx, top + 28, 0xFF9DAFC3);
		int x = cx - 160, y = cy - 85;
		String[] labels = {
			"PARTICLE QUALITY: " + (ClientState.quality ? "FULL" : "FAST"),
			"MESSAGES: " + (ClientState.messages ? "ON" : "OFF"),
			"STATUS PANEL: " + (ClientState.hud ? "ON" : "OFF"),
			"SEED: " + (ClientState.seedLock == 0 ? "RANDOM" : ClientState.seedLock == -1 ? "LOCK LAST" : ClientState.seedLock),
			"APPROACH: " + new String[] {"AHEAD", "BEHIND", "LEFT", "RIGHT", "OVERHEAD"}[ClientState.approach],
			"ARRIVAL: " + new String[] {"SNAP", "UNFOLD", "WARP"}[ClientState.arrival],
			"COLOUR: " + new String[] {"GREEN", "RED", "AMBER", "BLUE", "VIOLET", "WHITE"}[ClientState.colour],
			"CLOUD SHADOWS: " + (ClientState.shadows ? "ON" : "OFF"),
			"KNOCKBACK: " + (ClientState.knockback ? "ON" : "OFF"),
			"PAYLOAD BLAST: " + (ClientState.payloadAlt ? "ALT" : "MAIN"),
			"NUKE BLAST: " + (ClientState.nukeAlt ? "ALT" : "MAIN"),
			"FLY SPEED: " + ClientState.flySpeed + "x  (EDIT)"
		};
		for (int i = 0; i < labels.length; i++) {
			int rowY = y + i * 16;
			roundedPanel(g, x, rowY, x + 320, rowY + 16, 0xFF39475A, 0xFF171F2A);
			g.centeredText(this.font, labels[i], cx, rowY + 3, 0xFFF1F3F6);
		}
		int doneY = y + 204;
		roundedPanel(g, x, doneY, x + 320, doneY + 18, 0xFF506D65, 0xFF17251F);
		g.centeredText(this.font, "DONE", cx, doneY + 4, 0xFFB7E7C6);
	}

	private static void roundedPanel(GuiGraphicsExtractor g, int left, int top, int right, int bottom, int border, int fill) {
		roundedRect(g, left, top, right, bottom, 9, border);
		roundedRect(g, left + 2, top + 2, right - 2, bottom - 2, 7, fill);
	}

	private static void roundedRect(GuiGraphicsExtractor g, int left, int top, int right, int bottom, int radius, int color) {
		for (int y = 0; y < radius; y++) {
			int inset = radius - (int) Math.sqrt((long) radius * radius - (long) (radius - y) * (radius - y));
			g.fill(left + inset, top + y, right - inset, top + y + 1, color);
			g.fill(left + inset, bottom - y - 1, right - inset, bottom - y, color);
		}
		g.fill(left, top + radius, right, bottom - radius, color);
	}

	private static void disk(GuiGraphicsExtractor g, int cx, int cy, int r, int color) {
		for (int y = -r; y <= r; y++) {
			int half = (int) Math.sqrt((long) r * r - (long) y * y);
			g.fill(cx - half, cy + y, cx + half + 1, cy + y + 1, color);
		}
	}

	private static Identifier icon(Laser laser) {
		return Identifier.fromNamespaceAndPath("orbital", "textures/item/" + laser.key() + "_icon.png");
	}
}
