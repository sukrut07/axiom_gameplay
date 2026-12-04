# AXIOM playtest record

Build 1.0.0, Godot Standard 4.7.1, Apple M4, 3 December 2026.

| Area from the polish checklist | Evidence | Status |
| --- | --- | --- |
| Campaign and game loop | 64 chamber setups, extraction gates, all eight guardian gates, results, final choice and unlocks exercised in one run. Most checks position the player directly at puzzle objects. The opening chamber also clears using movement, jumps and attacks. | Automated pass |
| Field operations | Canopy Pursuit steering, hunter droid movement, three-signal sequence and extraction, plus all eight Guardian Dossier arenas (including heavy strike and victory transitions) exercised in `tests/campaign_smoke.gd`. | Automated pass |
| Night Freight | Directional movement crosses both powered bridges with the engineer. Tests cover premature interaction, truck damage recovery, defeat, extraction and one-time research awards. Clean-checkout campaign smoke passed with the optional art absent. | Automated pass |
| Crew stories | All seven accounts open through the crew log. Scripted checks cover normal movement and gravity inputs through the bell course, 2v2 victory, circuit solution, maze traversal, timed failure, interviews, guest duel and first-clear rewards. Pursuit and duel checks accelerate combat or position the runner at objectives. | Automated pass |
| Physics trials | Swim and flight respond to vertical input. Compression markers gate extraction. Countdown expiry kills the subject and restores play. | Automated pass |
| Save and retry | Checkpoint test restores the seed, position and solved gate state. Rewards and endings persist through the profile system. | Automated pass for covered cases |
| Data consistency | Six GUT tests with 219 assertions covering campaign data, freight gameplay and enemy difficulty. | Pass |
| Rendering | Title, map and gameplay rendered with the OpenGL Compatibility renderer on Apple M4. Camera motion defaults off. | Spot checked |
| Stability | 108,000 headless physics ticks across 30 chamber loads. Rendered campaign test exited without reported engine errors. | Simulated soak passed |
| Audio | Music is mixed below direct action sounds. Separate music, SFX and master volume controls are available. | Human listening and loop review pending |
| Packaging | Standalone macOS ZIP exported, local code signature verified, bundled executable launched. | Local pass, clean-machine launch pending |
| Onboarding, difficulty and accessibility | First chamber has contextual controls, interactable relay and checkpoint. | Three blind playtests, all-level human traversal, controller and multi-resolution readability review pending |
| Target performance | Headless simulation does not measure display latency or frame pacing. | Lowest-spec hardware, 30-minute real-time play and memory profiling pending |

Reproduce the longer automated run by appending `--soak` after `--test-profile` in the campaign smoke command in README.md.

## Combat and presentation check, 5 December 2026

Use **Map → Combat lab → Start simulation** to try the full move list. **Duo sparring** pairs the player with an assist fighter against two guardians. Tagging swaps the active fighter and partner and shares the current health and energy. Training grants no campaign rewards.

| Feature and implementation | Verification | Result and limits |
| --- | --- | --- |
| 16 specials and six ultimates in `scenes/combat/moves.tres` and `scripts/combat/stage.gd` | GUT casts each move, advances its payload and checks damage. Specials also check energy, cooldown and cleanup. A physics wall blocks both Hyper Beam and Dimensional Slash. | Passed against an instrumented target. |
| Six same-target finishers in `scripts/combat/stage.gd`, with melee dispatched by `scripts/player.gd`, `scripts/duel.gd` and `scripts/chamber.gd` | Exercise each sequence inside and outside its four-second window. Swing with each playable character’s frames. Guardian duels exercise heavy slashes. | Passed. Recipe tests inject hit events. |
| Beam clash and K.O. in `scenes/combat/combat_stage.tscn` and `scripts/combat/stage.gd` | Charge, release into the guardian’s telegraph, pause, resume and parry on the marker. Check health, victory and double-K.O. reward count. Capture the clash meter and finishing frame. | Passed. |
| Duo sparring, optional replay and arena ring-outs in `scripts/main.gd` and `scripts/duel.gd` | Use tag controls, let the assist attack, defeat the two guardians in sequence and verify the result and points. The profiling scenario moves a guardian across the boundary and checks replay completion. | Passed. Single-player assist combat. |
| Trails, lightning, weapon arcs, auras, cut-ins, ground cracks, sparks and dissolves in `scripts/action_effect.gd`, `scripts/guardian.gd`, `scripts/combat/stage.gd` and `shaders/` | Rendered guardian captures and repeated ultimates. Death test clears the active grade, shield, projectile and beam. | Rendered on Apple M4 using Godot 4.7.1 Compatibility. Full combat effects and camera motion have separate controls. |
| Defaults and combat audio in `scripts/profile.gd`, `scripts/sound.gd` and `assets/audio/` | Import and play the game with master, music, SFX and announcer buses. | Defaults are 40%, 50%, 65% and 45% respectively. Saved volume settings take priority. Listening tests on external speakers and physical-controller play remain open. |
| Frame pacing in `tests/campaign_smoke.gd` | Time 300 rendered frame intervals while repeatedly firing ultimates, with camera motion and replay enabled. | Median 10.03 ms, 95th percentile 13.68 ms, maximum 49.00 ms. The slowest frame exceeded the 16.67 ms budget. |
| Campaign regression in `tests/` | Run GUT, full campaign smoke and simulated soak. | 21 tests with 416 assertions. The campaign runner covers 64 chamber setups and eight guardian duels. The soak simulates 108,000 ticks across 30 room loads. |

### Combo reference

Land both hits on the same enemy within four seconds. Crosscut adds lift, Meteor Driver drives the target along gravity, and Arc Relay returns eight energy.

| Finisher | First hit | Follow-up |
| --- | --- | --- |
| Crosscut | Grounded strike | Heavy slash |
| Meteor Driver | Air slash | Ground slam |
| Arc Relay | Dimensional Slash | Chain Lightning |
| Rift Cutter | Grounded strike or air slash | Dimensional Slash |
| Relay Hammer | Assist launcher | Heavy slash |
| Time Fracture | Temporal Bomb detonation | Hyper Beam |

The existing combat-stage scene is used by chambers and arenas. The three new Kenney cues and their CC0 licence are recorded in `assets/licenses/credits.txt` and `assets/licenses/kenney-sci-fi.txt`. The Overdrive bass drop was synthesized for AXIOM.

Run the short clash demonstration and frame-time sample with the project open locally. The profiling command requires a rendered window.

```sh
godot --fixed-fps 60 tests/campaign_smoke.tscn -- --test-profile --combat-demo
godot tests/campaign_smoke.tscn -- --test-profile --combat-profile
```
