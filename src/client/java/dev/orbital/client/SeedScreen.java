package dev.orbital.client;

import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.Button;
import net.minecraft.client.gui.components.EditBox;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.client.input.KeyEvent;
import net.minecraft.network.chat.Component;

/** The reference's 1–997 strike seed choice, with random and lock-last shortcuts. */
public final class SeedScreen extends Screen {
	private final Screen parent;
	private SeedEditBox value;
	private String error = "";

	public SeedScreen(Screen parent) {
		super(Component.literal("Orbital Strike Seed"));
		this.parent = parent;
	}

	@Override
	protected void init() {
		int cx = this.width / 2;
		int cy = this.height / 2;
		this.value = this.addRenderableWidget(new SeedEditBox(this.font, cx - 82, cy - 16, 164, 20,
				Component.literal("Strike seed from 1 to 997")));
		this.value.setMaxLength(3);
		if (ClientState.seedLock > 0) this.value.setValue(Integer.toString(ClientState.seedLock));
		this.setFocused(this.value);
		this.addRenderableWidget(Button.builder(Component.literal("APPLY LOCK"), button -> apply())
				.bounds(cx - 82, cy + 10, 164, 20).build());
		this.addRenderableWidget(Button.builder(Component.literal("RANDOM"), button -> setSeed(0))
				.bounds(cx - 82, cy + 36, 78, 20).build());
		this.addRenderableWidget(Button.builder(Component.literal("LOCK LAST"), button -> setSeed(-1))
				.bounds(cx + 4, cy + 36, 78, 20).build());
		this.addRenderableWidget(Button.builder(Component.literal("BACK"), button -> returnToParent())
				.bounds(cx - 82, cy + 63, 164, 20).build());
	}

	private void apply() {
		try {
			int seed = Integer.parseInt(this.value.getValue());
			if (seed < 1 || seed > 997) {
				this.error = "Enter a seed from 1 to 997.";
				return;
			}
			setSeed(seed);
		} catch (NumberFormatException ex) {
			this.error = "Enter a seed from 1 to 997.";
		}
	}

	private void setSeed(int seed) {
		ClientState.seedLock = seed == -1 ? -1 : seed;
		ClientState.save();
		WheelScreen.setPreference("seedLock", seed);
		returnToParent();
	}

	private void returnToParent() {
		Minecraft.getInstance().gui.setScreen(this.parent);
	}

	@Override
	public void onClose() {
		returnToParent();
	}

	@Override
	public void extractRenderState(GuiGraphicsExtractor g, int mouseX, int mouseY, float delta) {
		g.fill(0, 0, this.width, this.height, 0xC8080C12);
		int cx = this.width / 2;
		int cy = this.height / 2;
		g.fill(cx - 118, cy - 78, cx + 118, cy + 91, 0xFF64778D);
		g.fill(cx - 114, cy - 74, cx + 114, cy + 87, 0xFF111924);
		g.centeredText(this.font, "STRIKE SEED", cx, cy - 63, 0xFFF4F7FB);
		g.centeredText(this.font, "Lock a seed from 1 to 997, or choose random", cx, cy - 48, 0xFF9DAFC3);
		super.extractRenderState(g, mouseX, mouseY, delta);
		if (!this.error.isEmpty()) {
			g.centeredText(this.font, this.error, cx, cy + 84, 0xFFFF837D);
		}
	}

	@Override
	public boolean keyPressed(KeyEvent event) {
		if (event.key() == 256) {
			returnToParent();
			return true;
		}
		if (event.key() == 257) {
			apply();
			return true;
		}
		return super.keyPressed(event);
	}

	private static final class SeedEditBox extends EditBox {
		private SeedEditBox(net.minecraft.client.gui.Font font, int x, int y, int width, int height, Component narration) {
			super(font, x, y, width, height, narration);
		}

		@Override
		public void insertText(String text) {
			if (text.matches("[0-9]*")) super.insertText(text);
		}
	}
}
