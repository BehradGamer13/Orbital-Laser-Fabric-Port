package dev.orbital;

import static dev.orbital.Plan.f2;
import static dev.orbital.Plan.num;
import static dev.orbital.Plan.surf;

import java.util.List;

/** Source-derived Carpet Bomb timing, audio cues and impact effects (Horizon strike/carpet.rs). */
public final class CarpetPlan {
	private static final int BOMBS = 13;
	private static final double GROUND_SPEED = 343.0 / 5.0;

	private CarpetPlan() {}

	public static List<Plan.Ev> plan(Laser laser, int bx, int by, int bz, double px, double py, double pz,
			float shaderSeed, double[] me) {
		long planSeed = (long) bx * 73_856_093L ^ (long) bz * 19_349_663L ^ by;
		Plan p = new Plan(laser, new Rng(planSeed), bx, by, bz);
		p.setListener(me, new double[] {px, py, pz});
		double cx = bx + 0.5, cz = bz + 0.5, gy = by + 1.0;
		double[] rel = {me[0] - cx, me[1] - gy, me[2] - cz};
		ShaderTables.CarpetGeo geo = ShaderTables.carpetGeo(shaderSeed, rel);
		addSounds(p, geo, cx, cz, gy, me);
		for (int i = 0; i < BOMBS; i++) {
			ShaderTables.CarpetBomb bomb = geo.bombs()[i];
			boolean big = i == BOMBS - 1;
			double wx = cx + bomb.x(), wz = cz + bomb.z();
			int ix = (int) Math.floor(wx), iz = (int) Math.floor(wz);
			double d = distance(wx, gy, wz, me);
			float arrive = bomb.time() + (float) (d / 343.0);
			float ground = bomb.time() + (float) (d / GROUND_SPEED);
			float force = (float) Math.max(0.15, Math.min(1.0, 1.5 / (1.0 + d / 300.0))) * (big ? 1.0f : 0.6f);
			if (arrive - ground > 0.08f) p.shake(ground, 0.4f * force, 0.3f);
			if (big) nukeJolt(p, arrive, (float) Math.max(0.35, Math.min(1.0, 2.4 / (1.0 + d / 500.0))));
			else payloadJolt(p, arrive, force);
			if (big) {
				float t = arrive + 2.6f;
				while (t < arrive + 7.0f) {
					p.shake(t, (float) p.rng.uniform(0.04, 0.1) * force, (float) p.rng.uniform(0.3, 0.6));
					t += (float) p.rng.uniform(0.5, 1.2);
				}
				p.at(arrive, "@shove " + num(wx) + " " + num(gy) + " " + num(wz) + " 0.75 0.5 320");
			}
			int kill = (int) Math.round(bomb.size() * (big ? 80.0 : 40.0));
			for (float offset : (big ? new float[] {0.1f, 1.5f, 4.0f} : new float[] {0.1f, 1.5f})) {
				p.at(bomb.time() + offset, surf(ix, iz, "kill @e[type=!minecraft:player,type=!minecraft:falling_block,distance=.." + kill + "]"));
			}
			p.at(bomb.time() + 0.1f, surf(ix, iz, "particle minecraft:explosion_emitter ~ ~2 ~ "
					+ (big ? "5 2 5 0 6" : "3 2 3 0 3") + " force"));
			p.at(bomb.time() + 0.2f, surf(ix, iz, "particle minecraft:block{block_state:\"minecraft:dirt\"} ~ ~4 ~ "
					+ (big ? "12 4 12 0.8 300" : "7 4 7 0.8 120") + " force"));
			for (int k = 0; k < (big ? 6 : 2); k++) {
				p.at(bomb.time() + 1.0f + 1.6f * k,
						surf(ix, iz, "particle minecraft:campfire_signal_smoke ~ ~1 ~ 6 2 6 0.02 16 force"));
			}
		}
		p.ev.sort((a, b) -> Float.compare(a.t(), b.t()));
		return p.ev;
	}

	private static void addSounds(Plan p, ShaderTables.CarpetGeo geo, double cx, double cz, double gy, double[] me) {
		float[] times = {0.1f, 3.3f, 6.2f, 9.1f, 12.0f};
		float[] volumes = {0.45f, 0.7f, 1.0f, 0.7f, 0.4f};
		float[] pitches = {1.04f, 1.03f, 1.0f, 0.95f, 0.92f};
		for (int i = 0; i < times.length; i++) cue(p, times[i], "carpetbomb.drone", volumes[i], pitches[i]);
		ShaderTables.CarpetBomb[] bombs = geo.bombs();
		double lastDistance = Math.max(1.0, distance(cx + bombs[BOMBS - 1].x(), gy, cz + bombs[BOMBS - 1].z(), me));
		for (int b = 0; b < BOMBS; b++) {
			ShaderTables.CarpetBomb bomb = bombs[b];
			double d = distance(cx + bomb.x(), gy, cz + bomb.z(), me);
			float arrive = bomb.time() + (float) (d / 343.0);
			if (b == BOMBS - 1) {
				float ground = bomb.time() + (float) (d / GROUND_SPEED);
				double gap = arrive - ground;
				double gv = (0.45 + 0.55 / (1.0 + d / 200.0)) * Math.pow(clamp((gap - 0.05) / 0.9, 0.3, 1.0), 1.2);
				cue(p, ground - 0.02f, "payload.ground_alt", (float) Math.max(0.7, gv), 0.9f);
				double far = payloadFar(d);
				cue(p, arrive - 0.02f, "payload.blast_alt", (float) (1.0 - far), 0.92f);
				cue(p, arrive - 0.02f, "payload.blast_alt_far", (float) far, 0.92f);
				cue(p, arrive - 0.02f, "nuke.blast_alt", 0.8f, 1.0f);
				cue(p, arrive - 0.02f, "nuke.blast_alt", 0.5f, 0.8f);
				cue(p, arrive - 0.15f, "payload.rush", 1.0f, 1.0f);
				cue(p, arrive + 2.4f, "payload.tail", 1.0f, 1.0f);
			} else {
				int bi = b;
				java.util.function.IntToDoubleFunction h = k -> ShaderTables.hash(bi, geo.seed(), 0xe10 + k);
				double v = 0.35 + 0.6 * Math.pow(Math.min(lastDistance / d, 1.0), 1.3);
				double far = blastFar(d), pitch = 0.94 + 0.1 * h.applyAsDouble(3);
				cue(p, arrive - 0.03f, "carpetbomb.blast" + (1 + b % 4), (float) (v * (1.0 - far)), (float) pitch);
				cue(p, arrive - 0.03f, "carpetbomb.blast_far" + (1 + b % 3), (float) (v * far), (float) pitch);
			}
		}
		float span = bombs[BOMBS - 2].time() - bombs[0].time();
		for (int k = 0; k < 9; k++) {
			int ki = k;
			java.util.function.IntToDoubleFunction h = j -> ShaderTables.hash(ki, geo.seed(), 0xe80 + j);
			float t = bombs[0].time() + 0.25f + (span + 0.6f) * (k + 0.3f + 0.4f * (float) h.applyAsDouble(0)) / 9.0f
					+ (float) (650.0 + 250.0 * h.applyAsDouble(1)) / 343.0f - 0.6f;
			cue(p, t, "carpetbomb.blast_far" + (1 + k % 3), (float) (0.22 + 0.15 * h.applyAsDouble(2)),
				(float) (0.9 + 0.08 * h.applyAsDouble(3)));
		}
	}

	private static void cue(Plan p, float t, String event, float volume, float pitch) {
		if (volume > 0.001f) p.at(Math.max(0.0f, t), "playsound orbital:" + event + " master @s ~ ~ ~ " + num(Math.min(volume, 1.0f)) + " " + f2(pitch));
	}

	private static void payloadJolt(Plan p, float t, float force) {
		p.shake(t, force, 0.8f); p.shake(t + 0.05f, 0.45f * force, 3.5f);
		for (int n = 0; n < 6; n++) p.shake(t + 0.1f * (n + 1), (1.0f - 0.05f * n) * force, 0.14f);
		for (int n = 0; n < 17; n++) {
			float u = n / 17.0f;
			p.shake(t + 0.7f + 0.1f * n, (float) (0.62 * Math.pow(1.0 - u, 1.2) + 0.08) * force, 0.1f);
		}
	}

	private static void nukeJolt(Plan p, float t, float force) {
		p.shake(t, force, 2.6f);
		for (int n = 0; n < 18; n++) p.shake(t + 0.06f + 0.09f * n, (1.0f - 0.35f * n / 18.0f) * force, 0.22f);
		p.shake(t + 0.4f, 0.8f * force, 9.0f);
		float ts = t + 1.7f;
		while (ts < t + 9.0f) {
			float u = (ts - t - 1.7f) / 7.3f;
			p.shake(ts, (float) (0.75 * Math.pow(1.0 - u, 1.3) + 0.12) * force, 0.3f);
			ts += 0.12f + 0.1f * u;
		}
	}

	private static double distance(double x, double y, double z, double[] me) {
		return Math.sqrt(Math.pow(x - me[0], 2) + Math.pow(y - me[1], 2) + Math.pow(z - me[2], 2));
	}

	private static double clamp(double v, double lo, double hi) { return Math.max(lo, Math.min(hi, v)); }
	private static double payloadFar(double d) { double u = clamp((d - 500.0) / 1000.0, 0.0, 1.0); return u * u * (3.0 - 2.0 * u); }
	private static double blastFar(double d) { double u = clamp((d - 220.0) / 260.0, 0.0, 1.0); return u * u * (3.0 - 2.0 * u); }
}
