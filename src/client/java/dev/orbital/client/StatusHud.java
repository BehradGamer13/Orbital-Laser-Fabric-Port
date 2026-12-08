package dev.orbital.client;

import dev.orbital.Laser;
import dev.orbital.OrbitalItems;
import net.minecraft.client.DeltaTracker;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;
import net.minecraft.world.item.ItemStack;

/** The loaded-laser mark shown while an Orbital Laser item is in hand, like Horizon's status overlay. */
public final class StatusHud {
	private StatusHud() {}

	public static void render(GuiGraphicsExtractor g, DeltaTracker deltaTracker) {
		Minecraft mc = Minecraft.getInstance();
		if (!ClientState.hud || mc.player == null || mc.gui.screen() != null || !holdingOrbitalItem(mc)) {
			return;
		}
		Laser laser = Laser.byKey(ClientState.laser);
		if (laser == null) {
			return;
		}

		int right = mc.getWindow().getGuiScaledWidth() - 10;
		int left = right - 168;
		int top = 12;
		g.fill(left, top, right, top + 44, 0xD9080C12);
		g.fill(left, top, right, top + 2, 0xFF687A91);
		g.blit(Identifier.fromNamespaceAndPath("orbital", "textures/item/" + laser.key() + "_icon.png"),
				left + 8, top + 8, 24, 24, 0, 0, 16, 16);
		g.text(mc.font, Component.literal(laser.title()), left + 38, top + 8, 0xFFF3F5F8);
		g.text(mc.font, Component.literal("TERRAIN " + (ClientState.terrain ? "ON" : "OFF")), left + 38, top + 24,
				ClientState.terrain ? 0xFFFF766D : 0xFF70D99A);
	}

	private static boolean holdingOrbitalItem(Minecraft mc) {
		ItemStack main = mc.player.getMainHandItem();
		ItemStack off = mc.player.getOffhandItem();
		return main.is(OrbitalItems.DESIGNATOR) || main.is(OrbitalItems.REMOTE)
				|| off.is(OrbitalItems.DESIGNATOR) || off.is(OrbitalItems.REMOTE);
	}
}
