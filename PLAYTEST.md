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
