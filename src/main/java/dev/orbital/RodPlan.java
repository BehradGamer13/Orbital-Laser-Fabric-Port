package dev.orbital;

import static dev.orbital.Plan.num;

import java.util.List;

/** Source-derived Rod from God fall and impact cues (Horizon strike/rod.rs). */
public final class RodPlan {
	private static final float HIT = 7.0f;
	private static final double GROUND_SPEED = 5.0 * 343.0;

	private RodPlan() {}

	public static List<Plan.Ev> plan(Laser laser, int bx, int by, int bz, double px, double py, double pz,
			float shaderSeed, double[] me) {
		long planSeed = (long) bx * 73_856_093L ^ (long) bz * 19_349_663L ^ by;
		Plan p = new Plan(laser, new Rng(planSeed), bx, by, bz);
		double cx = bx + 0.5, cz = bz + 0.5, gy = by + 1.0;
		p.setListener(me, new double[] {cx, gy, cz});
		double distance = Math.sqrt(Math.pow(cx - me[0], 2) + Math.pow(gy - me[1], 2) + Math.pow(cz - me[2], 2));
		float late = (float) (distance / 343.0);
		float force = (float) Math.max(0.3, Math.min(1.0, 2.0 / (1.0 + distance / 400.0)));
		p.csound(1.2f, "hiss", 10.0f, 1.0f);
		float ground = HIT + (float) (distance / GROUND_SPEED);
		float gap = HIT + late - ground;
		float groundVolume = (float) (Math.max(0.35, Math.min(1.0, 1.0 / (1.0 + distance / 1200.0))
				* Math.pow(clamp((gap - 0.05) / 0.9, 0.3, 1.0), 1.2)));
		p.csound(ground - 0.02f, "ground", 10.0f * groundVolume, 1.0f);
		if (gap > 0.08f) p.shake(ground, 0.45f * (float) Math.max(0.35, Math.min(1.0, 2.0 / (1.0 + distance / 400.0))), 0.5f);
		float arrive = HIT + late;
		double far = far(distance);
		if (far < 1.0) p.csound(arrive - 0.02f, "blast", (float) (10.0 * (1.0 - far)), 1.0f);
		if (far > 0.0) p.csound(arrive - 0.02f, "blast_far", (float) (10.0 * far * Math.min(1.25 / (1.0 + distance / 2000.0), 1.0)), 1.0f);
		p.csound(arrive + 1.0f, "rumble", 10.0f, 1.0f);
		p.at(arrive + 1.0f, "playsound " + laser.sound("hum") + " master @a " + num(cx) + " " + num(gy - 20.0) + " " + num(cz) + " 1 1");
		rodJolt(p, arrive, force);
		p.at(arrive, "@shove " + num(cx) + " " + num(gy) + " " + num(cz) + " 0.65 0.5 450");
		float shakeAt = arrive + 6.0f;
		while (shakeAt < arrive + 12.0f) {
			p.shake(shakeAt, (float) p.rng.uniform(0.04, 0.11) * Plan.falloff(distance * 0.4), (float) p.rng.uniform(0.4, 0.9));
			shakeAt += (float) p.rng.uniform(0.5, 1.2);
		}
		if (distance < 500.0) {
			float near = (float) (1.0 - distance / 500.0);
			p.csound(arrive + 2.5f, "debris", 10.0f * (0.5f + 0.5f * near), 1.0f);
			if (near > 0.3f) p.csound(arrive + 7.0f, "debris", 10.0f * (0.25f + 0.4f * near), 0.9f);
			float t = arrive + 2.7f;
			int pieces = (int) (6.0 + 12.0 * near);
			for (int i = 0; i < pieces; i++) {
				int count = (int) (12.0 + 50.0 * near * p.rng.next());
				p.at(t, "execute at @s run particle minecraft:block{block_state:\"minecraft:cobblestone\"} ~ ~14 ~ 16 6 16 0.6 " + count + " force @s");
				p.at(t + 0.1f, "execute at @s run particle minecraft:falling_dust{block_state:\"minecraft:gravel\"} ~ ~10 ~ 14 6 14 0 " + (count * 2) + " force @s");
				t += (float) p.rng.uniform(0.25, 0.9);
			}
		}
		for (float t : new float[] {HIT + 0.1f, HIT + 1.0f, HIT + 3.0f, HIT + 6.0f}) {
			p.at(t, "execute positioned " + num(cx) + " " + num(gy) + " " + num(cz)
					+ " run kill @e[type=!minecraft:player,type=!minecraft:falling_block,distance=..200]");
		}
		p.at(HIT + 0.05f, "particle minecraft:explosion_emitter " + num(cx) + " " + num(gy + 2.0) + " " + num(cz) + " 12 4 12 0 12 force");
		p.at(HIT + 0.1f, "particle minecraft:block{block_state:\"minecraft:stone\"} " + num(cx) + " " + num(gy + 4.0) + " " + num(cz) + " 25 10 25 1.2 800 force");
		for (int i = 0; i < 8; i++) {
			p.at(HIT + 1.0f + i * 1.5f, "particle minecraft:campfire_signal_smoke " + num(cx) + " " + num(gy + 1.0) + " " + num(cz) + " 25 3 25 0.03 50 force");
		}
		p.ev.sort((a, b) -> Float.compare(a.t(), b.t()));
		return p.ev;
	}

	private static void rodJolt(Plan p, float t, float force) {
		p.shake(t, force, 1.8f);
		for (int n = 0; n < 12; n++) p.shake(t + 0.05f + 0.08f * n, (1.0f - 0.4f * n / 12.0f) * force, 0.2f);
		p.shake(t + 0.3f, 0.65f * force, 6.0f);
		float ts = t + 1.2f;
		while (ts < t + 6.0f) {
			float u = (ts - t - 1.2f) / 4.8f;
			p.shake(ts, (float) (0.6 * Math.pow(1.0 - u, 1.4) + 0.08) * force, 0.28f);
			ts += 0.13f + 0.1f * u;
		}
	}

	private static double far(double distance) {
		double u = clamp((distance - 250.0) / 550.0, 0.0, 1.0);
		return u * u * (3.0 - 2.0 * u);
	}
	private static double clamp(double v, double lo, double hi) { return Math.max(lo, Math.min(hi, v)); }
}
