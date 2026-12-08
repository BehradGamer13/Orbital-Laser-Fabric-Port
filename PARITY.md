# Parity with the Horizon version

What the Java port has against the Horizon version (the Rust mod, v0.5.20). Update this table with every
change. "Done" means it looks, sounds and plays the same.

The detailed, feature-by-feature version is [docs/PARITY-CHECKLIST.md](docs/PARITY-CHECKLIST.md).

**Status:** done · partial · missing

## Loaders

| Loader | Status |
|---|---|
| Fabric | partial (the starting point) |
| NeoForge | missing |
| Forge | missing |
| Quilt | missing (try the Fabric build first) |

## Lasers

| Laser | Visuals | Sound | World changes | Notes |
|---|---|---|---|---|
| Plasma | done | done | done | |
| Godly | done | done | done | |
| Black Hole | done | done | done | |
| Meteor Storm | done | done | done | |
| Mothership | done | done | done | |
| Downfall | partial (source shader translated; in-game comparison pending) | partial | partial (simplified) | |
| Planet Killer | partial (source shader translated; in-game comparison pending) | partial | partial (simplified) | |
| Crystal Bloom | missing (stand-in particles) | partial | partial (simplified) | its own pass not ported |
| Sinkhole | missing (stand-in particles) | partial | partial (simplified) | its own pass not ported |
| Payload | done | done | partial (simplified) | |
| Nuke | done | done | partial (simplified) | knockback is ported; terrain stages remain simplified |
| Rod from God | partial (source pass and table; in-game comparison pending) | partial (source cues and impact timing) | missing | playable and selectable; terrain shaping and the standing rod are not ported |
| Supercell | missing | missing | missing | new in 0.5.7 |
| Hurricane | missing | missing | missing | new in 0.5.8; carries the player (the fork's `world.carry-player`) |
| Tsunami | missing | missing | missing | new after v0.5.8 |
| The Fold | missing | missing | missing | new after v0.5.8; bends the rendered world |
| Supervolcano | missing | missing | missing | new after v0.5.8 |
| The Sky Breaks | missing | missing | missing | new after v0.5.8; falling sky panes |
| Carpet Bomb | partial (source pass and table; in-game comparison pending) | partial (source cues and impact timing) | missing | playable and selectable; terrain shaping is disabled and not ported |
| World Eater | missing | missing | missing | new after v0.5.8 |
| Convergence | missing | missing | missing | new after v0.5.8 |
| Earthquake | missing | missing | missing | new after v0.5.8 |
| Six Stars | missing | missing | missing | new after v0.5.8 |
| Colossi | missing | missing | missing | new after v0.5.8 |
| Unloading | missing | missing | missing | new in v0.5.20; stages chunks and sky, and can carry the player |

The Sound and World changes columns for the four lasers marked "partial (simplified)" come from the port's own notes.
Check each against the Horizon version before marking it done.

## Features

| Feature | Status |
|---|---|
| Designator and Remote items, `/orbital` commands | done |
| Laser wheel (R) | partial: 11 lasers with translated passes are listed; firing counts/UNFIRED marks, Rod impact-frame options, follow controls, and most of the 25-laser layout are missing; STOP now ends the caller's strikes |
| Several strikes at once, `/orbital stop` | done |
| Far targets (distant terrain) | done |
| Distance-aware sound | done |
| Shader packs (Iris) | done |
| QUALITY FAST (half-size smoke) | partial: Java reduces particle counts; shader downsampling is missing |
| `/orbital shadow on|off` | partial: controls Payload and Nuke cloud shadows on the next strike |
| Payload and Nuke alternate blast sounds | partial: both choices are in settings; the full Horizon per-laser option rows are not ported |
| `/orbital knockback on|off` | partial: default-on Nuke and Rod pushes are ported; in-game comparison pending |
| Impact frames (Kanada, Black Flash, Cinematic) | missing |
| `/orbital seed 1-997|lock|random` | partial: implemented for plan and shader randomness; not compared in game |
| Follow camera | missing |
| Fly speed row | partial: numeric editor and persistent multiplier are available; the reference's bar is not ported |
| `/orbital approach`, `arrival`, `colour` (the ship lasers) | partial: choices persist; per-laser colours are stored, but need a same-seed visual comparison |

## How to check parity

Fire the same laser, with the same seed and from the same distance, in the Horizon version and the Java one. Compare
the picture at the same moments (the Horizon version's `tools/preview.py` renders any moment offscreen) and the sound.
Note any difference here.
