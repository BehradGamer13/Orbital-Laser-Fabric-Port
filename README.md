# Orbital-Laser-Fabric-Port
An experimental, unofficial Fabric port of Stink-O’s Orbital Laser. Developed primarily with OpenAI Codex, with testing and bug reports guiding development. Some lasers and UI features are broken, and significant performance issues remain. Expect bugs!
# Orbital Laser: Fabric version

Call down an **orbital laser strike** in Minecraft. Pick a laser from a menu, hold the Designator on a target, and a strike
comes down from orbit: a beam, a crater, a mushroom cloud, a shockwave. This is the **Fabric** version of
[Orbital Laser](https://github.com/Stink-O/orbital-laser) by Stink-O.

> **Strikes destroy the land for good.** Always try it in a brand new test world. Terrain damage starts **off**, so your
> first strikes are only light and sound.

## Screenshots

Minecraft 26.3 on Fabric, with the Tectonic terrain mod, Sodium, Voxy and the Complementary Reimagined shader pack (Iris).
Click a picture to see it full size.

| | |
|:---:|:---:|
| [<img src="docs/1-tracking.jpg" alt="A glowing object descending from the sky">](docs/1-tracking.jpg)<br>**1. Tracking:** the object appears | [<img src="docs/2-inbound.jpg" alt="A burning payload falling toward the ground">](docs/2-inbound.jpg)<br>**2. Inbound:** the payload falls |
| [<img src="docs/3-impact-shaders.jpg" alt="A mushroom cloud rising from a crater, with shaders on">](docs/3-impact-shaders.jpg)<br>**3. Impact,** with a shader pack | [<img src="docs/4-impact-vanilla.jpg" alt="A mushroom cloud over icy terrain, without shaders">](docs/4-impact-vanilla.jpg)<br>**4. Impact,** without shaders |

## What you need

| | Version |
|---|---|
| **Minecraft: Java Edition** | **26.3** |
| **Mod loader: Fabric Loader** | **0.20.1** or newer (this is *Fabric* only, not Forge, NeoForge or Quilt) |
| **Required mod: Fabric API** | **0.165.0+26.3** (or a newer build made for Minecraft 26.3) |
| Java | 25. The Minecraft launcher installs it for you; you only need it yourself to build from source |

## Download and play

1. **Install Minecraft Java Edition 26.3** with the official launcher, and start it once so it downloads the game.
2. **Install Fabric.** Download the installer from <https://fabricmc.net/use/installer/>, open it, choose **Minecraft version
   26.3**, and click **Install**. It adds a **Fabric** profile to your launcher.
3. **Download Fabric API** from <https://modrinth.com/mod/fabric-api>. Choose the file for **Minecraft 26.3** (version
   `0.165.0+26.3`).
4. **Download Orbital Laser:** the file `orbital-laser-0.1.0.jar` from the
   [Releases page](https://github.com/Stink-O/orbital-laser/releases). If there is no release there yet, build the jar
   yourself with the short steps under **Build it yourself** below.
5. **Put both `.jar` files in your `mods` folder.** Press `Windows key + R`, type `%appdata%\.minecraft\mods`, and press Enter.
   (If there is no `mods` folder, make one.) On Mac or Linux it is `.minecraft/mods` in your home folder.
6. **Start the launcher, pick the Fabric profile, and play.** If you use another launcher (Prism, ATLauncher and so on),
   make a Fabric 26.3 instance and drop both jars in its `mods` folder.

Do not put the file ending in `-sources.jar` in `mods`: that one is only the source code.

## Your first strike (safe test)

1. Make a **new Creative world** and turn **Allow Cheats: ON**. Do not use a world you care about.
2. Press **T** and type `/orbital give`. You get the **Designator** and the **Remote**.
3. Press **R** (or right-click with the Remote) to open the laser menu, and click a laser, for example **Plasma**.
4. Hold the Designator, aim at the ground, and **hold right-click for about half a second**. A strike comes down.
5. When you want the real thing, type `/orbital terrain on`. It **permanently** digs craters and flattens land.
6. `/orbital stop` ends every strike at once and clears its smoke, sounds and effects.

You can fire as many strikes as you like, at once. You can also aim at far-away land (for example terrain drawn by a
distance mod such as Voxy); the strike's sounds then arrive late and quiet, from its direction.

## All the commands

For reproducible looks, use `/orbital seed 1-997` to choose a seed, `/orbital seed lock` to keep the last one used, or
`/orbital seed random` to choose a fresh seed for each strike.
`/orbital shadow on|off` controls Payload and Nuke cloud shadows. `/orbital knockback on|off` toggles the Nuke and Rod blast-front pushes (on by default). Running `/orbital flyspeed` prints the saved flight-speed multiplier.

`/orbital give`, `/orbital terrain on|off`, `/orbital stop` (or `/orbital clear` to stop active effects), `/orbital wheel` (opens the menu), one command per catalog laser
(`plasma`, `godly`, `blackhole`, `meteor`, `mothership`, `downfall`, `planetkiller`, `crystalbloom`, `sinkhole`, `payload`, `nuke`, `rod`, `supercell`, `hurricane`, `tsunami`, `fold`, `supervolcano`, `skybreak`, `carpetbomb`, `worldeater`, `convergence`, `earthquake`, `sixstars`, `colossi`, `unloading`). Commands for unported strikes report that they are not ported yet. `/orbital payloadsound main|alt` and
`/orbital nukesound main|alt` (the alternative blast sounds), `/orbital flyspeed N|reset`, `/orbital messages on|off`,
`/orbital skip SECONDS` (jump a strike ahead, terrain damage off only). Fast quality now emits about one quarter of the planned particles, and server command bursts are capped per tick. Rebind **R** under *Options, Controls, Key Binds*.

The wheel saves personal settings through validated server packets, so those menu controls do not need command permission.
Turning **terrain damage on** still needs operator permission; it is off by default.
The wheel's **STOP STRIKES** control ends the caller's active strikes; operator `/orbital stop` ends every player's active strikes.

## Works with

Tested together with Sodium, **Iris shader packs** (Complementary Reimagined), Voxy and the Tectonic terrain mod, on
Windows with an NVIDIA graphics card. The effects are drawn after the shader pack, so they show with shaders on.
**Not tried:** Distant Horizons, Linux, macOS, AMD or Intel graphics, and multiplayer.

Seed control is available as `/orbital seed 1-997`, `/orbital seed lock` (hold the last used seed), or
`/orbital seed random`.

## Port status against Horizon v0.5.20

The reference is [Stink-O/orbital-laser v0.5.20](https://github.com/Stink-O/orbital-laser/tree/v0.5.20). This Fabric
project is a partial port, not the complete Horizon mod. The Java catalog has records for all 25 reference lasers.
Thirteen have strike plans or partial plans, and eleven have translated screen shaders and appear in the wheel. Downfall,
Planet Killer, Rod from God and Carpet Bomb now use source-derived passes, though none has been compared in-game yet.
Rod and Carpet Bomb have source-derived flight and impact sequences, but their terrain shaping is not ported and stays
off. The newer Horizon release also has a multi-page wheel,
additional settings and commands, and more complete strike plans. The Java port saves its supported player settings,
but does not yet match Horizon's full menu, option set, or strike coverage.

### Port limitations

- Horizon's Rust mod uses renderer and world-edit APIs that Fabric does not provide. Their behavior must be re-created
  with Minecraft's Java rendering and world APIs; directly copying the Rust implementation cannot work.
- Large terrain edits in this port are issued as timed server commands with a shared per-tick budget. The Horizon mod
  uses a different block-edit path, so large strikes may take longer and can affect server performance differently.
- The 1–997 seed now drives screen and plan randomness for implemented Java strikes. Simplified strike stages can still
  differ from Horizon even when the same seed is selected.
- Horizon's newer screen effects need their own shader passes, data tables, and render integration. Eleven source-derived
  passes are selectable. Downfall, Planet Killer, Rod and Carpet Bomb need in-game comparisons; the remaining 14 lasers
  do not yet have their Horizon visuals here.
- Horizon APIs do not map one-to-one to Fabric. `world.edit-blocks` has no equivalent bulk-edit call in this port, so
  terrain is changed through timed vanilla commands with a shared budget. The Rod and Carpet Bomb passes, tables and
  impact sequences are translated, but their staged land models (`world.read-columns` plus `world.edit-blocks`) are
  missing; both strikes disable terrain edits instead of presenting incomplete craters as the original.
- Horizon's player-carry and follow-camera behavior also need custom server/client code. Those controls are not
  implemented yet; they depend on matching player-movement and camera hooks.
- Nuke and Rod knockback and their default-on setting are ported. The follow camera, carry effects, impact frames,
  and the other Horizon-only settings that depend on those laser plans remain unavailable until their plans are ported.
- The settings page exposes the Payload and Nuke alternate blast sounds, knockback, cloud shadows, seed choice, and the
  other currently supported choices. It does not reproduce the Horizon wheel's per-laser settings layout or all controls.
- The wheel does not yet show firing counts or `UNFIRED` marks, or a fly-speed bar. Numeric seed and fly-speed editors
  are available from settings. Follow-camera controls, Rod impact-frame choices, and the Fold, World Eater, and carry-mode options are also
  unavailable because their corresponding plans and rendering behavior are not ported.
- `QUALITY FAST` currently reduces particle counts in Java commands. Horizon uses half-resolution shader stages for
  several smoke effects; those rendering stages are not implemented here.
- The Unloading effect depends on chunk and sky staging, a full-screen pass, and optional player carrying. Those
  behaviors have not been ported; the Fabric version does not simulate them as if they were complete.
- Only the Fabric 26.3 build is targeted. The port is tested on Windows with NVIDIA/OpenGL; Linux, macOS, AMD/Intel,
  multiplayer, and Distant Horizons remain unverified.

### Current laser coverage

| | Look (screen effects) | World changes and sounds |
|---|---|---|
| Plasma, Godly, Black Hole, Meteor Storm, Mothership | translated shaders | world plans are ported with the Java command-based implementation |
| Payload, Nuke | ported shaders | simplified world plans; some Horizon-only settings/effects are missing |
| Downfall, Planet Killer | source-derived shaders; in-game comparison pending | simplified world plans |
| Rod from God | source-derived shader, table and impact sequence; in-game comparison pending | crater and standing rod not ported; strike disables terrain edits |
| Carpet Bomb | source-derived shader, table and impact sequence; in-game comparison pending | terrain shaping not ported; strike disables terrain edits |
| Crystal Bloom, Sinkhole | stand-in visuals | simplified world plans |
| Supercell, Hurricane, Tsunami, Fold, Supervolcano, Sky Breaks, World Eater, Convergence, Earthquake, Six Stars, Colossi, Unloading | not ported | not ported |

The feature-by-feature list is in [docs/PARITY-CHECKLIST.md](docs/PARITY-CHECKLIST.md). The menu lists only the lasers
with translated shader passes. Existing commands and settings are documented below; a command being present does not mean
its strike is fully ported. Player settings are saved in `config/orbital/players/<player-uuid>.properties` on the active
Minecraft instance or server; use `/orbital terrain off` to disable permanent terrain edits.

## Something wrong?

- **The game says a mod is missing (fabric-api):** install Fabric API (step 3).
- **The game won't start:** check the table above. Everything must be for **Minecraft 26.3**.
- **`/orbital` does nothing:** cheats must be on in that world.
- **A strike doesn't fire:** hold right-click for about half a second, and aim at land, not the sky.
- **No effects with a shader pack:** this should work. If it doesn't, please report it and include `logs/latest.log`.

## Build it yourself

For Windows developers, install **Java 25**, open PowerShell in the project folder (the folder containing
`gradlew.bat`), and run:

```sh
.\gradlew.bat build
```

The mod is `build\libs\orbital-laser-0.1.0.jar` (put that one in `mods`). The first build downloads Minecraft's build
files, Fabric Loader and Fabric API by itself; none of them is in this repository.

The strike plans are in `src/main/java/dev/orbital`, and the client (menu, screen effects) in `src/client/java/dev/orbital/client`.
The `.fsh` shaders are **generated** from the original's WGSL shaders; see [tools/README.md](tools/README.md) to regenerate them.

## For contributors and AI agents

- [AGENTS.md](AGENTS.md): a short, factual briefing (layout, commands, how it maps to the Rust mod, gotchas, how to verify).
- [docs/](docs/README.md): the design, a parity checklist of every feature of the Horizon version, build and test notes,
  notes on Minecraft 26.3, and a roadmap. [PARITY.md](PARITY.md) is the short status table.
- Pull requests go against the `java` branch, and Java work stays inside `java/`.

## Licence and credit

Copyright (c) 2026 Ramingen, MIT License. This is a port of Orbital Laser by Stink-O (also MIT, Copyright (c) 2026 Stink-O),
and the licence requires the original's copyright notice to stay: see [LICENSE](LICENSE), [NOTICE](NOTICE), and the
upstream v0.5.20 credits for sound and other source material in `THIRD-PARTY-NOTICES/ORBITAL-LASER-v0.5.20.txt`.
An independent fan project, not affiliated with Mojang or Microsoft. Nothing from Minecraft is included.
