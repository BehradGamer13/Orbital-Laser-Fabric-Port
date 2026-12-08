# Parity checklist

Every feature of the Horizon version (the Rust mod at `v0.5.20`), and where the Java port stands. This is the
detailed version of [../PARITY.md](../PARITY.md). Update both with every change.

**Status:** **done** (looks, sounds and plays the same) · **partial** (there, but simplified or incomplete) · **not
started**. "Check" means nobody has compared it with the original yet.

The project build and the shaderc checks were run on Windows. Gameplay comparison was done for the passes marked done;
Downfall and Planet Killer still need in-game checks. Linux, macOS, AMD, Intel, Distant Horizons and multiplayer are
untried.

## Lasers

"Look" is the screen shader. "World" is what the strike does to the land and mobs. "Sound" is the sounds and their
timings. The port reproduces the original's plans in Java (same numbers and timelines); "simplified" means the world
changes were reduced (the original does them through `world.edit-blocks` and other capabilities Minecraft has no
equivalent of here; the port uses commands only).

| Laser | Look | Sound | World | Notes |
|---|---|---|---|---|
| Plasma | done | done | done | |
| Godly | done | done | done | |
| Black Hole | done | done | done | |
| Meteor Storm | done | done | done | |
| Mothership | done | done | done | approach, arrival and colour options work |
| Downfall | partial (source shader translated; in-game comparison pending) | partial | partial (simplified) | |
| Planet Killer | partial (source shader translated; in-game comparison pending) | partial | partial (simplified) | |
| Crystal Bloom | **not started** (stand-in) | partial | partial (simplified) | its own pass is not ported |
| Sinkhole | **not started** (stand-in) | partial | partial (simplified) | its own pass is not ported; needs `world.read-columns`-style reads |
| Payload | done | done | partial (simplified) | main and alt blast sounds work |
| Nuke | done | done | partial (simplified) | default-on knockback is ported; terrain stages remain simplified |
| Rod from God | partial (source shader and data table; in-game comparison pending) | partial (source cue timing and impact FX) | not started | selectable; crater and standing rod are not ported and terrain edits are disabled |
| Supercell | not started | not started | not started | new in 0.5.7; no plan, pass or command |
| Hurricane | not started | not started | not started | new in 0.5.8; no plan, pass or command; it carries the player round its eye (the fork's `world.carry-player`), which needs a Java equivalent |
| Tsunami | not started | not started | not started | added after v0.5.8; player surge, custom pass and swept terrain |
| The Fold | not started | not started | not started | added after v0.5.8; custom world warp and terrain plan |
| Supervolcano | not started | not started | not started | added after v0.5.8; custom pass and staged terrain plan |
| The Sky Breaks | not started | not started | not started | added after v0.5.8; falling sky panels and custom pass |
| Carpet Bomb | partial (source shader and data table; in-game comparison pending) | partial (source cue timing and impact FX) | not started | selectable; staged terrain shaping is not ported and is disabled |
| World Eater | not started | not started | not started | added after v0.5.8; staged creature, path, terrain and custom passes |
| Convergence | not started | not started | not started | added after v0.5.8; custom pass and staged world plan |
| Earthquake | not started | not started | not started | added after v0.5.8; world warp, plates, terrain and eruption plan |
| Six Stars | not started | not started | not started | added after v0.5.8; custom pass and plan |
| Colossi | not started | not started | not started | added after v0.5.8; custom pass and plan |
| Unloading | not started | not started | not started | new in v0.5.20; stages chunks and sky, removes terrain and can carry the player |

Shader status: the pass for `strike.wgsl` (Plasma, Godly, Black Hole, Meteor Storm, Mothership), `payload.wgsl`,
`nuke.wgsl`, `downfall.wgsl`, `planetkiller.wgsl`, `carpetbomb.wgsl` and `rod.wgsl` is translated. Downfall, Planet
Killer, Rod and Carpet Bomb are not yet checked in game. Not translated: `crystalbloom.wgsl`, `sinkhole.wgsl`,
`supercell.wgsl`, `hurricane.wgsl`, and the other multi-pass shaders. The translator (`tools/build_shader.py`) supports
the new self-contained passes; each table-driven or multi-pass shader needs its own data/render integration and an
in-game check on OpenGL 3.3 (see
[MINECRAFT-26.3-NOTES.md](MINECRAFT-26.3-NOTES.md)).

## Items and input

| Feature | Status | Notes |
|---|---|---|
| Orbital Laser Designator item (hold right-click to fire) | done | held 12 ticks (0.6 s), range 1000 blocks |
| Orbital Remote item (right-click opens the wheel) | done | |
| `R` opens the wheel, rebindable under Controls | done | |
| Item models, textures, names | partial | v0.5.20 icons, item models and names imported; new lasers are in the command catalog, but not the wheel |
| Sounds: source `sounds.json` and 930 files | partial | v0.5.20 sound assets are imported; many events are unused until their plans are ported |
| Registry content for each laser (laser-coloured item names, etc.) | check | |

## The wheel

The Rust wheel is a ring with classes, laser artwork, a crater preview, a status plate, and a settings page. The Java
wheel has category tabs and a crater/status approximation, with all 25 catalog records and eleven selectable translated passes.

| Feature | Status | Notes |
|---|---|---|
| Pick a laser | partial | a list; only the 11 lasers with translated shaders are listed |
| Five laser classes and class navigation | partial | tabs/arrows exist; membership and full 25-laser catalog are incomplete |
| Terrain damage switch | done | centre of the Rust wheel; a button here |
| BLAST SOUND row (Payload, Nuke: MAIN or ALT) | partial | settings page toggles both sounds; the reference's per-laser rows are not reproduced |
| FLY SPEED row (bar, typed number, 1x to 1000x) | partial | settings has a numeric editor; no bar; value is saved and synced on reconnect |
| SEED field and LOCK SEED | partial | settings editor accepts 1–997 and has random/lock-last shortcuts; not compared in game |
| KNOCKBACK switch (Nuke, Rod) | partial | `/orbital knockback on|off` and the settings toggle control both source-derived blast pushes |
| FOLLOW switch (Nuke, Payload) | not started | |
| MESSAGES switch | not started | `/orbital messages on\|off` works |
| PANEL switch | partial | status mark shows selected laser and terrain state while holding an Orbital item; no charge meter yet |
| QUALITY switch (FULL or FAST) | not started | `/orbital quality` stores it; the shaders have no half-size stage |
| STOP STRIKE button | partial | wheel stops the caller's active strikes; operator `/orbital stop` still stops all server strikes |
| IMPACT FX row (Rod) | not started | Rod's screen pass does not yet expose the Horizon impact-frame choices |
| Approach, arrival and colour rows for the ships | not started | `/orbital approach`, `arrival`, `colour` work |

## Commands

| Command | Rust | Java |
|---|---|---|
| `/orbital give` | yes | done |
| `/orbital wheel` | yes | done |
| `/orbital plasma`, `godly`, `blackhole`, `meteor`, `mothership` | yes | done |
| `/orbital downfall`, `planetkiller`, `crystalbloom`, `sinkhole`, `payload`, `nuke`, `rod`, `carpetbomb` | yes | done or partial (their looks vary as above; Rod and Carpet Bomb terrain edits are disabled) |
| `/orbital supercell`, `/orbital hurricane` | yes | not started |
| `/orbital terrain on\|off` | yes | done |
| `/orbital stop` | yes | done: clears every strike's blocks, sounds, particles, picture, force-loaded chunks |
| `/orbital skip SECONDS` | yes | done (terrain off only, up to 120 s) |
| `/orbital approach ahead\|behind\|left\|right\|overhead` | yes | done |
| `/orbital arrival snap\|unfold\|warp` | yes | done |
| `/orbital colour green\|red\|amber\|blue\|violet\|white` | yes | partial: Java stores a choice per loaded laser; ship shader colours still need side-by-side comparison |
| `/orbital flyspeed N\|reset` | yes (also with no argument: prints it) | partial: query, saved value, settings editor, and reconnect sync; Java caps at 1000 |
| `/orbital messages on\|off` | yes | done |
| `/orbital quality full\|fast` | yes | partial: FAST lowers Java particle command counts; no Horizon half-resolution shader stage |
| `/orbital payloadsound main\|alt`, `/orbital nukesound main\|alt` | yes | done |
| `/orbital hud on\|off` (the wheel's PANEL) | yes | partial: toggles the loaded-laser status mark |
| `/orbital seed N\|random\|lock` | yes | partial: 1–997 seed feeds implemented plan RNG and shader; side-by-side behavior not checked |
| `/orbital knockback on\|off` | yes | partial: persisted default-on Nuke and Rod blast-front pushes; in-game comparison pending |
| `/orbital follow on\|off`, `follow distance N` | yes | not started |
| `/orbital impactframes kanada\|blackflash\|cinematic\|off` | yes | not started |
| `/orbital shadow on\|off` | yes | partial: Payload and Nuke pass flag; applies when the next strike starts |
| `/orbital meter`, `trace` (developer commands) | yes | not applicable |

## Settings and behaviour

| Feature | Status | Notes |
|---|---|---|
| Terrain damage off at start | done | |
| No pop-up messages; "NO TARGET IN RANGE" and the designator's countdown (0.5.8) | not started | the port still shows its action-bar messages (on by default) |
| Settings kept between sessions | partial | server settings save per UUID under `config/orbital/players`; no in-game comparison yet |
| Several strikes at once | done | each has its own clock, parameters and table; they share the per-tick budgets |
| Per-tick budgets (20,000 blocks, 400 commands) | done | shared across strikes |
| Paced block edits (wait while frames are slow) | not started | `pace.rs`; the Java budget is fixed |
| Fuel metering (the Rust mod's sandbox limit) | not applicable | Java has no fuel limit; big stages can still hitch a tick |
| Force-load the chunks a big strike works on | done | released on `/orbital stop` |
| Kill mobs and items within the strike's radius | done | per plan; the original spares players |
| Far targets (land drawn by Voxy and similar, not loaded) | done | `FarTarget`; a pick may load a few chunks |
| Distance-aware sound (late, quieter, from the strike's direction) | done | about 343 blocks a second; flashes dim with distance |
| Camera shake and flashes | done | `Net.Shake`, `Net.Flash`, `ClientFx`; due-time effects are not delayed by the terrain command budget |
| Picture jolt inside the shader (`pl_jolt`, `nk_jolt`) | check | the shader has it; the Java side hands it the same parameters |
| Follow camera | not started | |
| Nuke and Rod knockback | partial | both pushes use the reference's distance falloff at shock-front arrival; in-game comparison pending |
| Impact frames (Kanada, Black Flash, Cinematic) | not started | Rod only |
| QUALITY FAST (half-size smoke) | not started | needs the `fs_half` and `fs_join` stages and a second pass |
| Cloud shadows (`/orbital shadow`) | not started | |
| Iris shader packs | done | drawn after the pack's final picture, bob-inclusive projection |
| Sodium | done | |
| Voxy | done | |
| Distant Horizons | check | untried |
| Multiplayer (others see the strike) | not started | the effects draw only for the player who fired, as in the Rust mod; the server-side world changes work on a server, untested |
| Linux, macOS | check | untried; macOS is known to be a problem for the Rust mod's Downfall pass |
| AMD, Intel GPUs | check | untried |

## Loaders

| Loader | Status |
|---|---|
| Fabric | partial: this port |
| Quilt | not started (try the Fabric build first) |
| NeoForge | not started |
| Forge | not started |

## Keeping this honest

- When a row's status changes, change it here and in [../PARITY.md](../PARITY.md) in the same commit.
- "Done" needs a side-by-side check with the Horizon version at the same seed and distance (see
  [BUILD-AND-TEST.md](BUILD-AND-TEST.md)), not just "it runs".
- The "check" rows are unknowns: resolve them before relying on them.
