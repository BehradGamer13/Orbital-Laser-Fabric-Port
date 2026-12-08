package dev.orbital.client;

import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.Button;
import net.minecraft.client.gui.components.EditBox;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.client.input.KeyEvent;
import net.minecraft.network.chat.Component;

/** Small numeric editor for the saved player flight-speed multiplier. */
public final class FlySpeedScreen extends Screen {
	private final Screen parent;
	private NumericEditBox value;
	private String error = "";

	public FlySpeedScreen(Screen parent) {
		super(Component.literal("Orbital Flight Speed"));
		this.parent = parent;
	}

	@Override
	protected void init() {
		int cx = this.width / 2;
		int cy = this.height / 2;
		this.value = this.addRenderableWidget(new NumericEditBox(this.font, cx - 82, cy - 13, 164, 20,
				Component.literal("Flight speed multiplier")));
		this.value.setMaxLength(9);
		this.value.setValue(Float.toString(ClientState.flySpeed));
		this.setFocused(this.value);
		this.addRenderableWidget(Button.builder(Component.literal("APPLY"), button -> apply())
				.bounds(cx - 82, cy + 16, 78, 20).build());
		this.addRenderableWidget(Button.builder(Component.literal("RESET 1x"), button -> this.value.setValue("1"))
				.bounds(cx + 4, cy + 16, 78, 20).build());
		this.addRenderableWidget(Button.builder(Component.literal("BACK"), button -> returnToParent())
				.bounds(cx - 82, cy + 43, 164, 20).build());
	}

	private void apply() {
		try {
			float multiplier = Float.parseFloat(this.value.getValue());
			if (!Float.isFinite(multiplier) || multiplier < 0.1f || multiplier > 1000f) {
				this.error = "Enter a value from 0.1 to 1000.";
				return;
			}
			Minecraft mc = Minecraft.getInstance();
			if (mc.player == null) {
				this.error = "Join a world before applying this setting.";
				return;
			}
			ClientState.flySpeed = multiplier;
			ClientState.save();
			WheelScreen.setPreference("flyspeed", 0, multiplier);
			returnToParent();
		} catch (NumberFormatException ex) {
			this.error = "Enter a value from 0.1 to 1000.";
		}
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
		g.fill(cx - 118, cy - 64, cx + 118, cy + 76, 0xFF64778D);
		g.fill(cx - 114, cy - 60, cx + 114, cy + 72, 0xFF111924);
		g.centeredText(this.font, "FLY SPEED", cx, cy - 50, 0xFFF4F7FB);
		g.centeredText(this.font, "Multiplier from 0.1x to 1000x", cx, cy - 35, 0xFF9DAFC3);
		super.extractRenderState(g, mouseX, mouseY, delta);
		if (!this.error.isEmpty()) {
			g.centeredText(this.font, this.error, cx, cy + 69, 0xFFFF837D);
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

	/** The 26.3 EditBox uses insertText for typing, selection replacement, and paste. */
	private static final class NumericEditBox extends EditBox {
		private NumericEditBox(net.minecraft.client.gui.Font font, int x, int y, int width, int height, Component narration) {
			super(font, x, y, width, height, narration);
		}

		@Override
		public void insertText(String text) {
			if (text.matches("[0-9.]*")) {
				super.insertText(text);
			}
		}
	}
}
