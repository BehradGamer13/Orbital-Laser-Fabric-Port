package dev.orbital.client;

import net.minecraft.client.DeltaTracker;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.core.BlockPos;
import net.minecraft.world.level.block.state.BlockState;

/** A light local-color wash over the first-person view to help the hand blend into nearby terrain. */
public final class AmbientTint {
	private static final BlockPos.MutableBlockPos POS = new BlockPos.MutableBlockPos();
	private static int sampledColor = 0xFFFFFF;
	private static long lastSample = Long.MIN_VALUE;

	private AmbientTint() {}

	public static void render(GuiGraphicsExtractor graphics, DeltaTracker deltaTracker) {
		Minecraft client = Minecraft.getInstance();
		if (client.player == null || client.level == null) {
			return;
		}
		long tick = client.level.getGameTime();
		if (tick - lastSample >= 10 || lastSample == Long.MIN_VALUE) {
			lastSample = tick;
			sampledColor = sample(client);
		}
		int alpha = 36;
		graphics.fill(0, 0, client.getWindow().getGuiScaledWidth(), client.getWindow().getGuiScaledHeight(),
				(alpha << 24) | (sampledColor & 0xFFFFFF));
	}

	private static int sample(Minecraft client) {
		int red = 0, green = 0, blue = 0, samples = 0;
		int baseX = client.player.blockPosition().getX();
		int baseY = client.player.blockPosition().getY();
		int baseZ = client.player.blockPosition().getZ();
		for (int x = -2; x <= 2; x++) {
			for (int z = -2; z <= 2; z++) {
				for (int y = -1; y <= 0; y++) {
					POS.set(baseX + x, baseY + y, baseZ + z);
					BlockState state = client.level.getBlockState(POS);
					if (state.isAir() || !state.getFluidState().isEmpty()) continue;
					int color = state.getMapColor(client.level, POS).col;
					red += (color >> 16) & 0xFF;
					green += (color >> 8) & 0xFF;
					blue += color & 0xFF;
					samples++;
				}
			}
		}
		if (samples == 0) return 0xFFFFFF;
		return ((red / samples) << 16) | ((green / samples) << 8) | (blue / samples);
	}
}
