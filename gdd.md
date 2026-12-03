# AXIOM — The Fractured Laws

## Game and audience

A single-player, keyboard- or gamepad-controlled physics platformer for desktop. A run alternates between reading a room, changing a physical law, making the crossing and fighting for an exit. The main campaign has eight realms of eight chambers each. The crew manifest holds seven shorter games with their own rules. The Field Operations board also offers eight guardian duels, a canopy pursuit and an isometric rescue. The local macOS export and the Godot project share the same content.

## Story and routes

In 2097 a one-second experiment at AXIOM Industries keeps running. EULER, the evacuation AI, has maintained a survivable version of the facility by letting its occupants forget previous attempts. Subject 07 wakes with an operator badge. The rooms recognize it. Their surviving records gradually explain why.

The campaign starts at the title, passes through identification and the Fracture Map, and opens one chamber at a time. Each realm has a signal, a checkpoint conversation and a guardian. The eight guardians hold parts of the evacuation together for personal reasons. The campaign ends with a decision about who controls the Compiler.

The crew investigation follows the people missing from the freight manifest. A bell leads to a guard, a guard to a battery, a battery to a voice, and the voice to a dispatch bearing the Original's signature. Two witnesses establish that people were relabelled as freight. The last crossing reunites the Revenant with their brother. Accounts are replayable in any order. Their numbered order and **Next witness** button present the chronology. Completing all seven closes the manifest independently of the campaign ending.

## Cast, playable accounts and recruitment

Start a recording through **Field Operations → Crew stories** or **Subject Vault → Crew stories**. Hear both sides of the call, then enter the witness's game. Guests can play their own account before joining the roster. A first clear grants two research points. Clear the account to select its subject for normal platforming, duels and pursuit. The courier and engineer have dedicated roles in Night Freight.

| Subject | Account | What the player actually does | Other recruitment route |
| --- | --- | --- | --- |
| 07 · Ronin | An Apple Ascending | Cross a split floor and ceiling. Invert gravity and ring three numbered bells in order. Local left and right reverse overhead. | Starting subject |
| 12 · Vanguard | Two at the Door | Command Vanguard and Ronin against Latch and Bolt in a turn-based 2v2. Both allies can attack either enemy or cover the announced target. | Clear 08 |
| 19 · Automaton | Borrowed Current | Restore five lamps. Each breaker toggles itself and its immediate neighbours. Flip 1, 3 and 5 from the initial pattern for one solution. | Clear 24 |
| 23 · Revenant | Thread of Salt | Navigate the walled archive, recover a brass key and carry it to the green door. Traversed cells retain a chalk mark. | Recover 12 chamber memories |
| 00 · Original | Last Dispatch | Make the canopy's three ordered signals and exit within 24 seconds while two droids hunt the courier of the dispatch. | Clear 64 |
| 31 · Lamplighter | A Name on the Ledger | Interview the courier and engineer, inspect a forged seal, then choose which manifest to dispatch. A wrong verdict can be retried. | This investigation |
| 44 · Ferryman | The Last Toll | Fight Null Echo with the Ferryman's campaign moveset and reclaim the crossing. | This duel |

Latch and Bolt deal three and two damage respectively in the tactics encounter. Enemies announce their shared target. Cover protects that ally for the round. An ally who is knocked out misses future turns. Destroying both enemies wins. Both allies falling ends the account.

The **courier** carried the passengers' replies and restores the freight lift. The **engineer** maintains the night grid, follows the courier's route over the bridges, and supplies a signed carbon copy during the investigation. **EULER** conducts checkpoint interviews and speaks at the final confrontation. Ordinary security droids patrol the facility, while two hunter droids pursue the canopy runner. The optional **Warden shell** is a guardian appearance for arena combat.

## Realms, guardians and difficulty

| Chambers | Realm | Guardian and motive | Combat signature |
| --- | --- | --- | --- |
| 01–08 | Containment Facility | Quarantine Warden obeys an order on the Ronin's badge. | Charge. Bait a wall impact. |
| 09–16 | Circuit Foundry | Furnace Keeper powers an occupied cell. | Charge and aimed fire. |
| 17–24 | Inverted Sector | Mirror Sentinel keeps a light on for the ceiling crew. | Leaping attack. |
| 25–32 | Hollow Depths | Seam Walker hears a missing partner in the ore. | Leap and leading shots. |
| 33–40 | Forgotten Vault | The Witness guards unedited testimony. | Periodic repositioning at range. |
| 41–48 | Machine Dominion | Factory Heart stores the missing workers' names. | Volley followed by a brief self-freeze window. |
| 49–56 | Null Dimension | Null Echo remembers the previous rescue. | Repositioning, lead shots and a delayed echo. |
| 57–64 | Singularity | The Architect offers the final write. | Charge, lead shots and a delayed echo. |

Guardians start with 8 HP and gain 2 per realm index. They shorten their windup below half health. In realms 1–3, shots aim at the player's present position. In realms 4–6 they lead a moving target. In realms 7–8 a guardian's even-numbered attack marks the player's position with a ring that contracts for 0.85 seconds. Move clear of the mark. Freeze suspends its countdown, and a successful rewind cancels it. Assist lowers the projectile tier by one and extends player hit recovery. An orange windup announces an attack; a heavy strike can interrupt it.

## Rooms, laws and combat

Room length grows with both chamber slot and realm. A seed determines the arrangement of terrain bays. The midway beacon stores that seed, the checkpoint, trial progress, defeated enemies, solved relays, elapsed time and hits. Extraction checks the room's relays, ordered trial markers and, in every eighth chamber, the guardian. Briefing objectives and encounter data for all 64 chambers are in the [campaign atlas](CAMPAIGN.md) and [runtime level data](assets/campaign.json).

| System | Rules |
| --- | --- |
| Platforming | Accelerated movement along the gravity tangent, buffered jump, coyote time, wall jump, ledge latch and a short energy-powered dash. Air jump becomes available from chamber 17. |
| Gravity | Flip becomes available through the opening lesson or from chamber 3. From 17, turn gravity left or right, use temporary zero gravity, or pull nearby enemies with a gravity well. |
| Forces and surfaces | From 09, attract or repel cargo, adjust cargo mass, transfer momentum or redirect force. From 25, change friction and elasticity. |
| Time and phase | From 41, freeze, slow or rewind local enemies and latches. From 49, phase through seals. The Compiler lists available actions and spends regenerating energy. |
| Environmental trials | Swim and flight steer vertically through three markers. Compression chambers require three crossings beneath cycling presses. Timed chambers must be cleared before the containment countdown expires. |
| Combat | Light strikes alternate through a combo. Down + Strike spends 20 energy on a five-damage blow. Dash gives brief protection. A timed parry returns damage and restores energy. Baseline health is five; armour raises it to seven. |
| Resources | First chamber clear gives three research, a new memory gives one, a first side-operation or account clear gives two. Each of the four upgrades costs three. Replays retain the best local chamber score. |
| Upgrades | Reinforced Shell adds health. Field Extension adds melee reach. Energy Recovery lowers casting costs. Temporal Lattice extends stasis. |

## Standalone assignments and endings

**Canopy Pursuit** uses four-directional movement and a dash. One hunter tracks the runner and the other leads them. Reach the three signals in order and extract with health remaining. The Original's version adds a deadline.

**Night Freight** projects a walkable grid into an isometric yard. Power the GRID breaker to extend two bridges, collect the engineer at BAY and escort them to LIFT. A truck travels the marked lane. Contacts cost suit integrity with a recovery window. The engineer follows a trail of positions so the escort can cross a bridge behind the courier.

**Guardian duels** replay all eight fights. Their dossiers include a guardian challenge and a witness's reply. Fight as the selected subject or pilot the Warden shell. Failed assignments support retry. First-win research is tracked once per assignment.

After chamber 64, **Restoration** reconnects the realms and preserves the public testimony. **Liberation** opens the cells and lets EULER power down. **Singularity** places the player at the Compiler to sustain the impossible skies. Endings, the manifest, chamber scores and recovered logs are separate progress records.

## Field notes and references — spoilers

In the bell room, approach the apple near the left ceiling and interact to read Newton's objection. A small spool in the archive's southwest dead end records Ariadne's route home. Both discoveries persist, can be reread in the crew log's Field notes and carry no unlock requirement. The rain, forged seal and passenger list recur across the freight rescue, Lamplighter interviews and Ferryman's ending.

## Presentation, sound and accessibility

The game renders at 640 × 360 with integer viewport scaling and nearest texture filtering. Backdrops use distinct far, middle and near scroll speeds. The upper air carries service drones, cave mist or orbital streaks at two additional depths. Other realm effects include vent steam, warning lamps, drips, ripples and suspended fragments. A light rim around the controllable platforming actor helps dark sprites read against bright machinery. The physical platforms, puzzle contacts and telegraphs remain in the gameplay plane. Night Freight draws characters and the truck in projected depth order.

Music switches between exploration, factory and combat. Direct action cues cover jumps, hits, heavy attacks, switches and pickups. Settings expose separate master, music and effects levels, display options, camera motion, assist and keyboard rebinding. Button-driven investigations and tactics use focus navigation. Field assignments can be left with Escape or Start. See the [control table](README.md#controls).

## Engineering, art and release

Godot Standard 4.7.1 runs the project in GL Compatibility. The entry scene is `scenes/main.tscn`. Profile and Sound are autoloads. Dialogue Manager runs checkpoint branching dialogue. CrewStory holds the accounts and CrewLog links each recording to its encounter, report and persistent unlock. Subject and Sentinel implement the shared real-time combat. GuardianDuel reuses both. CrewTable handles turn-based, circuit and investigative encounters. BellTrial reuses the campaign player controller. ArchiveMaze uses cell collision; FreightYard handles isometric projection and escort movement.

Campaign progress is stored in `user://axiom-v1.cfg` with a backup. Existing campaign unlocks remain valid. Explicitly starting a new campaign clears run progress and discoveries. Campaign smoke tests use a separate profile. GUT covers campaign structure, the freight rescue and guardian difficulty. The expanded smoke runner traverses the gravity course, checks all seven recruitment routes, and exercises campaign and side-operation transitions. The [playtest record](PLAYTEST.md) distinguishes scripted verification from human playtesting.

The Lamplighter and Ferryman adapt licensed directional art by Jana Ochse (2D!PIXX) and Clint Bellanger. Their platforming sheets use aligned side-facing frames. The yard has dedicated directional courier and engineer sprites. Project credits list the sources and modifications. The six optional local art packs and macOS export steps are documented separately. [Asset credits](assets/licenses/credits.txt) · [Source and export instructions](README.md) · [Resource index](RESOURCE-INDEX.md).
