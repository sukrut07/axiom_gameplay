# AXIOM — The Fractured Laws

A 2D action-puzzle platformer built in **Godot Standard 4.7.1** (`GL Compatibility`). In 2097, the Reality Compiler fractures AXIOM Industries into eight realms governed by altered physical laws. Follow EULER and Subject 07 across 64 chambers, rewrite local physics, recover lost testimonies, and set the final law.

The [game design document](gdd.md) covers the cast, rules, recruitment routes, enemy tiers, Easter eggs and endings.

## Features

- **Eight-Realm Campaign (64 Chambers)**: Progress through *Containment Facility*, *Circuit Foundry*, *Inverted Sector*, *Hollow Depths*, *Forgotten Vault*, *Machine Dominion*, *Null Dimension*, and *Singularity* across `standard`, `press`, `swim`, `flight`, and `timer` trials. Every eighth chamber culminates in a realm guardian encounter. See the [Campaign Atlas](CAMPAIGN.md) for the full chamber list.
- **Reality Compiler**: Unlock and cast local physics manipulations — including `Gravity flip`, directional gravity, `Zero gravity`, `Gravity well`, `Attract`, `Repel`, cargo mass shifts, friction/elasticity tweaks, `Freeze`, `Rewind`, `Slow field`, and `Phase shift` — via the Compiler overlay (`Tab`) or direct hotkeys.
- **Subject Vault & Research Upgrades**: Recruit seven playable subjects through their crew accounts, including the Lamplighter and Ferryman, and invest research points into six upgrades, including early triple jump and a third orbital shard.
- **Checkpoint Intercom & Three Endings**: Midway checkpoints persist room seed, position, and relay state, and host branching transmissions powered by **Godot Dialogue Manager 4.2.0** (`story/intercom.dialogue`). Completing Chamber 64 unlocks three endings: *Restoration*, *Liberation*, and *Singularity*.
- **Crew stories**: Open the log from Field Operations or the Subject Vault. Seven linked accounts span a gravity-reversal platformer, single-player 2v2 tactics, a circuit puzzle, a keyed maze, a timed pursuit, a witness investigation and a guardian challenge. A first clear makes the guest selectable and awards two research. The Ronin starts unlocked.
- **Guardian difficulty**: Later realms add leading fire and telegraphed echo blasts. Assist reduces the attack tier.
- **Field Operations**: Launch standalone operations from the title screen:
  - **Night Freight** is an isometric rescue mission accessible from the Fracture Map or Field Operations. Restore the grid to extend two bridges, collect the engineer at the bay, and escort them across the freight lane to the lift. Move with your directional bindings and interact at each stop. The first extraction earns two research points.
  - **Canopy Pursuit**: Four-directional movement and dash while activating three numbered signals in order and evading two hunter droids (the second leads ahead of your motion).
  - **Guardian Dossiers**: Eight replayable arena duels. Fight as your selected subject or pilot the **Warden shell**, using timed parries and `Down` + Strike heavy blows (20 energy, 5 damage) to interrupt guardian windups.

### Field experiments

Dash twice to redirect in midair, or cancel a strike with a dash. Hold toward a wall and press Up to run up it briefly. Keep steering in the direction of travel to carry speed from a slide jump, dash, or portal crossing.

On a raised ledge, open the Compiler near a glowing plate and select **Physics Theft**. The plate goes dark. Cast again to transfer the property to your orbiting metal, or hold Down to apply it to your suit. Elastic shards ricochet twice. Inverted shards curve upward. The first infused projectile hit per realm earns a research point.

Hold Magnet to recall spent metal within range. Parrying a bolt catches it when an orbit slot is free. Charged cells explode when struck and can ignite neighboring cells. Vary successful attacks within four seconds to climb the style ranks and recover energy.

Casting and throwing lower **Reality Stability**. Stability recovers between experiments, or the Compiler can restore 35 points for 25 energy before capacitor discounts. A field warning marks the affected area three seconds in advance. Hold Jump inside a gravity collapse to ride it, lead a shot through a magnetic surge, or fight slowed sentries inside a temporal storm.

Extraction reports show the room seed and your highest style rank. Enter a friend's seed in the same chamber briefing, or select **Replay seed** on the report.

### Night Freight artwork

The checkout includes the courier and engineer sprite sheets and a playable yard. To reproduce the local build’s textured quays, mountain horizon, station skyline, animated monitor and dump truck, place the following six supplied archives in one directory and run the importer before opening Godot. It reads selected PNGs. Python 3 and a RAR-capable `bsdtar` are required for this step.

```sh
python3 tools/import_yard.py "$HOME/Downloads"
godot --headless --editor --import
```

| Archive | In-game use |
| --- | --- |
| `[FREE] Industrial Tileset.zip` | East quay steel decking |
| `[FREE] Mine Tileset.zip` | West quay surface |
| `1-Bit-Sci-Fi(Omniclause).zip` | Animated breaker terminal |
| `Platformer.zip` | Distant mountains |
| `Power-Station-Free-Tileset-Pixel-Art.zip` | Night skyline layers and terminal cabinet |
| `truck asset.rar` | Moving dump truck in the marked freight lane |

The importer stores publisher artwork in the Git-ignored `assets/yard_local/` directory. Godot includes installed artwork when exporting the game. Check the original publishers’ terms before distributing a build with these optional files. The supplied `Mythic.zip` contains a macOS application and is outside the art import workflow.

## Controls

Keyboard bindings can be customized in **Settings → Controls**. Prompts adapt automatically when a gamepad is used.

| Action | Keyboard (Default) | Gamepad (Default) |
| --- | --- | --- |
| Move / steer in water or flight | `A` / `D`, `W` / `S` | Left Stick / D-Pad |
| Jump / jump again in mid-air | `Space` | `A` |
| Directional dash (hold Down on the ground to slide) | `Shift` | `RB` |
| Strike / heavy blow (`Down` + Strike) | `J` (`S` + `J`) | `X` (`Down` + `X`) |
| Double throw (walk near loose metal to capture two shards) | `U` | `L3` |
| Grapple an amber hook (hold and release) | `H` | `RT` |
| Airborne ground slam | `S` + `J` | Down + `X` |
| Parry / time the beam clash | `L` | `R3` |
| Cast special (hold and release to charge Hyper Beam) | `Q` | `LT` |
| Cycle special / cycle ultimate | `V` / Down + `V` | `LT` + `RB` / Down + `LT` + `RB` |
| Call assist / tag / unleash Overdrive | `C` / Up + `C` / Down + `C` | `LT` + `X` with neutral / Up / Down |
| Activate relay, portal, link, or intercom | `E` | `Y` |
| Invert gravity | `G` | `LB` |
| Attract / repel (`Down` + Magnet) | `K` (`S` + `K`) | `B` (`Down` + `B`) |
| Freeze / rewind / phase | `T`, `R`, `F` | Cast via Compiler |
| Inspect and cast unlocked laws | `Tab` | `View` / `Back` |
| Pause and settings | `Escape` | `Start` |

## Getting Started

### Prerequisites

- **Godot Engine Standard 4.7.1** (`4.7.1.stable`)
- Matching Godot 4.7.1 export templates (only required if exporting standalone builds)

### Run from Source

1. Clone the repository:

   ```sh
   git clone https://github.com/sukrut07/axiom_gameplay.git
   cd axiom_gameplay
   ```

2. Open `project.godot` in **Godot Standard 4.7.1** and press **F5** (or **F6** on `scenes/main.tscn`).
3. If running headless CLI commands on a fresh clone (before opening in the editor), import project resources once so `.godot/` is populated:

   ```sh
   godot --headless --editor --import --quit
   ```

   > **Note (macOS):** If `godot` is not on your `PATH`, invoke `/Applications/Godot.app/Contents/MacOS/Godot`.

Campaign progress, settings, and keybindings save locally to `user://axiom-v1.cfg` (with a `.bak` backup). Passing `-- --test-profile` isolates saves to `user://axiom-test.cfg`.

## Verification & Export

Run the automated checks from the project root after importing resources:

```sh
# 1. Import resources (required on fresh clones before headless runs)
godot --headless --editor --import --quit

# 2. Run GUT tests (campaign structure, trial coverage and freight rescue)
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit

# 3. Run the 64-chamber & Field Operations smoke test (isolated test save)
godot --headless --fixed-fps 60 tests/campaign_smoke.tscn -- --test-profile

# 4. Optional stability soak (30 chamber loads / 108,000 physics ticks)
godot --headless --fixed-fps 60 tests/campaign_smoke.tscn -- --test-profile --soak

# 5. Export standalone macOS build (written to gitignored build/)
godot --headless --export-release macOS build/AXIOM.zip
```

Generated exports (`build/AXIOM.zip` and `build/AXIOM — The Fractured Laws.app`) and the `.godot/` cache are excluded via `.gitignore`.

## Project Structure

```text
.
├── project.godot            # Godot 4.7.1 project config, autoloads, display & renderer settings
├── export_presets.cfg       # macOS release export preset
├── scenes/
│   └── main.tscn            # Entry scene
├── scripts/                 # GDScript gameplay, UI, audio, save profile, and Field Operations
├── shaders/                 # Custom CanvasItem shaders (portal vortex & gravity ripple)
├── story/                   # Dialogue Manager checkpoint intercom script
├── assets/                  # Campaign JSON, sprites, tilesets, backgrounds, fonts, audio, licenses
├── addons/                  # Godot Dialogue Manager 4.2.0 & GUT 9.7.1
├── tests/                   # GUT unit tests and headless 64-chamber smoke/soak runner
├── CAMPAIGN.md              # Full 64-chamber atlas across all eight realms
├── PLAYTEST.md              # Automated and manual verification record
├── AXIOM-RESOURCE-GUIDE.md  # Earlier 40-level production brief and asset notes
└── RESOURCE-INDEX.md        # Reference index of asset packs, docs, and tools
```

## Credits & Addons

- **Godot Dialogue Manager 4.2.0** (`addons/dialogue_manager/`) — checkpoint intercom dialogue
- **GUT 9.7.1** (`addons/gut/`) — headless and editor unit test framework
- **Art, Audio, and Typography** — third-party sources and licenses are documented in [credits](assets/licenses/credits.txt) and `assets/licenses/`
- **HUD, gameplay code, campaign writing, room assembly, and custom shaders** — original to AXIOM
