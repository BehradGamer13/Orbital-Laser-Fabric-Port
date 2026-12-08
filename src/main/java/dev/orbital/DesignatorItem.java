package dev.orbital;

import net.minecraft.ChatFormatting;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResult;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.Item;
import net.minecraft.world.level.Level;

/**
 * Hold right-click on a target for under a second and a strike comes down where the crosshair is: as many as you like, one
 * after another or at once, and as far as you can see (out past the loaded world, over a distance mod's terrain).
 */
public class DesignatorItem extends Item {
	private static final double RANGE = 1000.0;

	public DesignatorItem(Item.Properties properties) {
		super(properties);
	}

	@Override
	public InteractionResult use(Level level, Player player, InteractionHand hand) {
		if (level.isClientSide() || !(player instanceof ServerPlayer serverPlayer)) {
			return InteractionResult.SUCCESS;
		}
		FarTarget.Hit hit = FarTarget.pick(serverPlayer, RANGE);
		if (hit == null) {
			serverPlayer.sendSystemMessage(Component.literal("NO TARGET IN RANGE — aim at a block and right-click again")
					.withStyle(ChatFormatting.RED, ChatFormatting.BOLD), true);
			return InteractionResult.SUCCESS;
		}
		Settings.Player s = Settings.of(serverPlayer.getUUID());
		var bp = hit.block();
		if (!Strike.start(serverPlayer, hit.point(), bp.getX(), bp.getY(), bp.getZ(), s.terrain)) {
			serverPlayer.sendSystemMessage(Component.literal(s.laser.toUpperCase() + " is not available")
					.withStyle(ChatFormatting.RED, ChatFormatting.BOLD), true);
			return InteractionResult.SUCCESS;
		}
		serverPlayer.sendSystemMessage(Component.literal("STRIKE INITIATED — " + s.laser.toUpperCase())
				.withStyle(ChatFormatting.AQUA, ChatFormatting.BOLD), true);
		return InteractionResult.SUCCESS;
	}
}
