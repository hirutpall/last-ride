# THE LAST RIDE — Draft 9 report (for Claude)

**What this is:** a hand-over report of Draft 9 (the environment pass), written so another Claude can pick up the work without re-reading the code. Everything described here is committed.

- **Project:** Godot 4.8, GDScript only, Mobile renderer, touch-first with keyboard equivalents.
- **Repository:** `hirutpall/last-ride` (private), folder `C:\game DeV\LAST RIDE\last-ride`.
- **Commit:** `7a4260d` "DRAFT 9: Bengaluru street environment (M0-M5), new auto, phone build", on `main`. Previous commit: `577f7bf` (DRAFT 7 v2).
- **Designer:** a complete beginner. Explain simply and give exact test steps (which scene, which keys).
- **Date:** 2026-12-20.

---

## 1. Rules that held for all of Draft 9 (keep following them)

1. **Gameplay untouched.** Don't touch combat, health, countdown, rage, dialogue, shop, auto or task logic, the camera or the controls.
2. **Route untouched.** Don't change the 1,750 m length, the shop positions 250/550/850/1150/1450 m, the stop zones, the conversation points or the auto speed.
3. **Config:**
   - Don't change any `[d4_*]`, `[d5_*]`, `[d6_*]` or `[d7_*]` value.
   - Every new number goes in an `[env_*]` section of `data/draft4.cfg`.
4. **Decoration:**
   - No new collision on decoration.
   - Materials are shared, cached per colour.
   - Textures and downloaded assets are allowed only if the designer supplies them. For Draft 9 the designer asked for everything to be **modelled from shapes**, matched to their reference photos. Their texture pack (`C:\game DeV\Downtown City MegaKit[Standard]`) was **not** used.
5. **Files and git:**
   - Don't delete or rename working files.
   - Don't touch `backups/`.
   - Commit or push only when the designer asks. Pushing from Claude fails; the designer pushes with GitHub Desktop "Push origin".
6. **Log:** after each approved milestone, add a `DEVELOPMENT_LOG.md` entry naming files, functions and `[section] key`s, plus an "if X looks wrong, check Y" line.
7. **Tests:**
   - Never report a test as passed unless it was run; say "not run" otherwise.
   - Run only the must-run tests.
   - Don't edit project files while a Godot test is running.
8. **Switches:** every Draft 9 part has an `enabled` switch. `false` restores the previous look exactly.

## 2. Reference material

- **Reference pack:** `C:\game DeV\THE_LAST_RIDE_Old_Madras_Road_Reference_Pack.docx`. It contains links only. The designer screenshotted the photos into `C:\Users\Hirutpal\Pictures\Screenshots` (2026-12-19, 23:16–23:20).
- **The photos:**
  - shops street with an auto and parked scooters;
  - muddy shoulder with a puddle by an electronics store;
  - car showroom with an auto;
  - mall crossing with pedestrians;
  - divided highway with a grass median;
  - flyover with a 40 km/h sign.
- **Per-photo notes:** `docs/draft9_reference_notes.md` maps each photo to a milestone.

## 3. Layout facts (needed to place anything)

- **Coordinates:** `Track.point(distance, side, height) = Vector3(-side, height, -distance)`.
  - The road runs along −Z.
  - `side` is positive to the **left** (Bengaluru keeps left).
- **Road and shoulder:**
  - Road: 8 m wide, sides −4..4, top at y = 0.
  - Shoulder: left side, sides 4..8, top at y = 0.01. `parking_side()` = 6 (the auto parks there).
- **Shops** (all on the left):
  - Counter front edge at side 15. The walk from the auto is 9 m, a solid footpath box at sides 7..15.
  - Counter at sides 15..16; building collision box at sides 16..22, 8 m long.
- **Clear strip:** 20 m beyond each road edge (sides 4..24 and −4..−24) is kept open, because fights can happen anywhere the snap stops the auto.
- **Ride end:** it always ends in the forced snap when the last stop (shop 5, 1,450 m) is skipped, around 1,451–1,465 m. That's existing game logic (`ride_controller.gd` `_skip_zone`/`_is_last_zone`), not a bug.

## 4. What Draft 9 built, milestone by milestone

All environment code is in `scripts/world/road_builder.gd`, except where another file is named. Decoration is merged into one mesh per colour per 350 m stretch (`chunk_length`), so far stretches are culled. The helpers are `_rs_box`, `_rs_rect`, `_rs_quad`, `_rs_mesh`, `_rs_parts` and `_flush_roadside(holder_name)`; colours come from `_rs_color(key)`.

### M0 — inspect and baseline (no edits)
- Baseline: 60 fps (vsync cap) everywhere; the road had 561 nodes.
- Solid pieces (collision layer 1): Ground, Road, Shoulder, shop footpaths, counters, buildings, EndBarrier, RoadsideBarriers.
- Two systems care about collision:
  - the leg-strike sweep (`d6_leg_strike.gd`, mask 1);
  - the fight camera ray (all layers).
- That's why decoration must never have collision.
- Screenshots: `docs/draft9_m0/`.

### M1 — road surface (`[env_road]`, `_build_env_road()`)
- **Asphalt:** weathered mid-grey, lifted from the brief's #4A4B4D to match the photos (the originals are kept in a cfg comment). Long strips of two close tones and 34 repair patches.
- **Markings and wear:**
  - tyre-worn streaks along each lane's wheel paths;
  - faded paint: broken centre dashes and edge lines with small gaps.
- **Shoulder:** dusty (#8F7F6A), with a drain strip on its outer edge, edge dust, a grass fringe, and muddy puddles on the shoulder by shops 1 and 3.
- **Debug text:** `hide_debug = true` hides START, STOP ZONE, TALK and the 50 m post labels; the code is kept.
- **Footing:** everything is flat with no collision, and the Road and Shoulder collision boxes are unchanged.
- Screenshots: `docs/draft9_m1/`.

### New auto look (`[env_auto]`, `scripts/vehicle/auto_look.gd`)
- **Look:** a Bengaluru auto: green body, yellow stepped canopy, black trim, headlight, indicators, tail lights, plate, bumper, mirrors, seats, hubcaps.
- **How it's attached:** a child node `Look` in `scenes/auto_rickshaw.tscn`. A child node keeps working for the parked backup autos, whose own script is removed (`d4_reinforcements.gd` `_make_auto`).
- **How it's built:** it hides the old meshes (`OLD_PARTS`) and adds one merged mesh, shared by every auto. `prop_mesh()` returns that mesh for prop and traffic autos.
- **Unchanged:** collision, seats, wheels, driving.
- Screenshots: `docs/draft9_auto/`.

### M2 — roadside structure (`[env_roadside]`, `_build_env_roadside()`)
- **Kerbs:** black-and-white painted stones (1 m blocks, 0.12 m high) on both road edges.
  - No kerb within `shop_gap` 2.5 m of a shop, so the walk to the counter crosses none.
  - The kerbs have no collision, so people's feet pass through them briefly.
- **Footpaths:** flat grey pavers, 2.5 m wide, with joint lines, then a grass edge.
- **Compound walls:** with pillars and gate gaps, just beyond the clear strip.
  - Left wall: 1.3 m high.
  - Right wall: 0.7 m (`right_wall_height`, lowered in M4 so the traffic shows over it).
- Screenshots: `docs/draft9_m2/`.

### M3 — five shop fronts (`[env_shops]`, `_build_shop_front()`)
- **Each shop:** a pastel building of 2–3 storeys with:
  - a dark shop opening with packet shelves, a rolled-up shutter and a striped sloping awning (`_awning_strip`);
  - a signboard, Kannada on top and English below (`_sign_label`, a Label3D with SystemFont "Noto Sans Kannada" / "Nirmala UI" / "Tunga");
  - a balcony with railing, windows with chajjas (`_shop_window`), an AC unit on shops 1 and 4, a roof parapet and a black water tank;
  - a petty-shop counter with a glass showcase, jars, hanging snack strips and bananas.
- **Names** (made up):
  1. Sri Lakshmi Stores
  2. Ganesh Bakery
  3. Raju Tea Stall
  4. Mahalakshmi Stores
  5. Annapoorna Pan Shop
- **Collision unchanged:** the old Counter and Building collision boxes stay; only their meshes are hidden. `shop_sequence.gd` `_counter_point()` is unchanged.
- **Labels:** with `hide_debug`, the floating "SHOP n" labels are skipped.
- **Kannada:** shaping was checked enlarged on Windows; it's correct.
- Screenshots: `docs/draft9_m3/`.

### M4 — props and traffic (`[env_props]`, `[env_traffic]`)
- **Props** (`_build_env_props()`, no collision):
  - **Parked bikes** (`_parked_bike`): 6 scooters and motorbikes per shop, outside the walk, plus groups on the right footpath.
  - **Auto stand:** 3 parked autos at 860 m.
  - **Poles and lamps:**
    - concrete electricity poles every 40 m on the left (skipped within 5 m of shops), with crossarms, wires and a transformer on every 5th;
    - street lamps every 35 m on the right.
  - **Trees** (`_big_tree`): big shade trees behind both walls and one beside each shop.
  - **Signs:** a blue road-name sign at 30 m ("ಹಳೆ ಮದ್ರಾಸ್ ರಸ್ತೆ / Old Madras Road"); 40 km/h signs at 400 m and 1,000 m.
  - **Background:** two phone towers, and a stack of pavers at 640 m.
- **Vehicle models:** `scripts/world/vehicle_shapes.gd` (class `VehicleShapes`): scooter, motorbike, car, city bus (red and cream), painted lorry, auto wheels.
- **Traffic** never uses the fight road:
  - It has its own carriageway behind the right wall (sides −34..−41.5) with a painted median kerb (`_build_env_traffic()`).
  - `scripts/world/background_traffic.gd` moves 24 vehicles (12 per lane, both ways) and wraps them round at the ends.
- **Config helper:** `scripts/autoload/config.gd` got `has_value(section, key)` (it only reads).
- Screenshots: `docs/draft9_m4/`.

### M5 — atmosphere (`[env_atmosphere]`, `scripts/world/env_atmosphere.gd`)
- **What it touches:** it only changes the main scene's existing `WorldEnvironment` and `Sun`, found by name next to `Road`.
- **Changes:**
  - Sky: blue overhead, pale haze at the horizon.
  - Sun: warm, 42° up (was 50°, white). Shadows unchanged.
  - Ambient light: from the sky, warmed.
  - Distance haze: fog density 0.0022.
  - Colour: saturation 1.1, contrast 1.1.
  - Six black kites circling over the shops.
- **Phone cost:** no glow or screen effects.
- Screenshots: `docs/draft9_m5/`.

### Also in this commit (from before Draft 9)
- **Android export:** presets in `export_presets.cfg`, "Android Arena" and "Android Arena Phone" (arm64, `build/last_ride_arena_phone.apk`). The arena main scene is `scenes/test/d5_fight_start.tscn` (feature tag `arena`). ETC2/ASTC import is on.
- **Health display:** shown out of 100 (`[d7_hud] health_shown_max`); the real value is unchanged.
- **Phone debug text:** hidden on phones (`[d7_hud] hide_debug_on_phone`).
- **Joystick fix:** `scripts/ui/touch_controls.gd` line 30, `set_anchors_and_offsets_preset(PRESET_FULL_RECT)`. The layer was 0×0, so the left stick sat off-screen. **The fix is not yet tested on a phone, and the APK hasn't been rebuilt since.**

## 5. Test results (all run on the Windows laptop, 1280×720)

Every milestone ran the same five checks:
1. No startup errors.
2. A ride with a shop-1 visit.
3. Fights near 300 m and 900 m with the switch on and off.
4. Switch off restores the old look.
5. Frame rate.

- **Errors:** none. The only warnings are the known `taunt_cigarette ... D7Taunt` AnimationMixer warnings from Draft 7.
- **Shop:** the shop flow went counter → choice → return → back in, every time.
- **Footing:** Player 1 stood at exactly 0.000 m height in every fight sample, with the decoration on and off. Spacing to the drivers matched within a few cm.
- **Frame rate:** 60 fps (the vsync cap) at start, mid-road and in fights. One-off readings of 51 fps (M4) and 56.5 fps (M2) didn't repeat on rerun.
- **Node counts:** the road node was 561 before Draft 9 and is 621 now, with all parts on. Merging per colour keeps it low.
- **Arena** (`d5_fight_start.tscn`): all 5 autos show the new look. The fps dip when the backup arrives is the same with the old auto.

**Not run / not verified:**
- Nothing has been tested on a real phone: the Draft 9 look, Kannada fonts on Android (they need Noto Sans Kannada), phone fps, and the joystick fix.
- The emulator runs at about 6 fps, so its frame rate tells nothing about a real phone.

## 6. Known limits and choices made

- **No collision on decoration**, so fighters can pass through kerbs, bikes, poles and lamp posts. Kerbs are 0.12 m high, so feet clip them briefly. This was an accepted trade-off, made to keep combat and the camera untouched.
- **Traffic stays off the fight road** on purpose; on the fight road it would drive through fights.
- **Walls:** they stand about 26 m from the centre line, because the fight strip must stay clear. In the photos they're closer.
- **Shops:** they stand alone, about 300 m apart. There are no filler buildings between them; filling the street would be a new milestone.

## 7. Phone-load settings (turn down first, top of the list first)

Each `[env_*]` section has `enabled`; `false` is the cheapest.
1. `[env_traffic] per_lane` = 12, so 24 moving vehicles. Lower it to 4–6.
2. `[env_props]` (trees have the most triangles):
   - trees: `tree_gap_min` / `tree_gap_max` (25 / 60 m);
   - `lamp_every` 35;
   - `pole_every` 40;
   - bike groups: `bike_group_min` / `bike_group_max`.
3. `[env_shops]`: about 20 merged meshes per shop. Fewer packet colours (`pk_0`–`pk_3`) means fewer meshes.
4. `[env_roadside]`: `joint_every` 0.6 (footpath joint lines), `pillar_every` 3.0.
5. `[env_atmosphere]`: already cheap. `saturation` / `contrast` at 1.0 and `kites` at 0 lower it further.
6. `[env_road]`: cheap (7 merged meshes).

## 8. Open items for the next step (each needs the designer's approval)

- **Phone test:** rebuild the phone APK (preset "Android Arena Phone"). It's needed to test the joystick fix, the Kannada signs and the frame rate on a real device.
- **"Fight yard with side lanes":** named in the Draft 9 brief as a later milestone; not started.
- **Possible extra milestone:** filler buildings between the shops.
- **Texture pack:** the designer's pack (Downtown City MegaKit) is available if they later want textures instead of modelled colours.

## 9. Where to look

| Thing | File / place |
|---|---|
| All numbers | `data/draft4.cfg`, sections `[env_road]`, `[env_auto]`, `[env_roadside]`, `[env_shops]`, `[env_props]`, `[env_traffic]`, `[env_atmosphere]` |
| Road, roadside, shops, props, traffic road | `scripts/world/road_builder.gd` |
| Auto look | `scripts/vehicle/auto_look.gd` (node `Look` in `scenes/auto_rickshaw.tscn`) |
| Vehicle models | `scripts/world/vehicle_shapes.gd` |
| Moving traffic | `scripts/world/background_traffic.gd` |
| Sky, sun, haze, kites | `scripts/world/env_atmosphere.gd` |
| History, per change | `DEVELOPMENT_LOG.md` (Draft 9 entries at the end) |
| Screenshots | `docs/draft9_m0` … `docs/draft9_m5`, `docs/draft9_auto` |
| Photo notes | `docs/draft9_reference_notes.md` |
| Original brief | `C:\game DeV\LAST RIDE\CLAUDE_CODE_Draft9_Milestone0_and_1.md` |

**How the designer tests the main game:** open `scenes/main.tscn` and press F5. Keys:
- **Space:** STOP at a shop zone.
- **1 / 2:** shop choice.
- **WASD:** walk.
- **E:** confirm / get in.
- **X:** snap now (starts a fight).
- **T:** fast ×4.
- **R:** restart.

---

## 10. Draft 10 Y1 — side lanes and fight yard (built, waiting for approval)

Draft 9 now counts as the first part of Draft 10 (brief: `CLAUDE_CODE_Draft10_Fight_Yard_and_Snap.md`). Y1 is look only. Full details are in the `DEVELOPMENT_LOG.md` entry of 2026-12-20.

- **Lanes:** six walled lanes on the main road's left at 320, 620, 920, 1220, 1520 and 1650 m (`[env_yard] lane_at`). Each runs across the clear strip, through the compound wall, then makes a 90° bend and dead-ends. No collision.
- **Fight yard:** node `FightYard`, a road-builder copy in `yard_mode`, hidden, at world side 250, turned 180°.
  - Its shops face the main road (the lane side). In front of them is a 20 m clear fight strip; behind them is the compound wall.
  - The entrance lane comes in from the shop side, between two shops, onto the strip.
  - The far end has a 10 m gap across the road for the police.
  - Solid ground, road and shoulder.
- **Mapping for Y3/Y4:**
  - yard distance d is at world distance `far_wall_at - d` (172 - d);
  - yard side s is at world side `250 - s`;
  - the auto keeps driving along world −Z there, as on the main road;
  - the yard's shoulder and shops are on the auto's **right** while it drives;
  - the entrance mouth is at world (−250, 0, −104.5).
- **Review:** F3 (desktop debug builds only; not F8, which stops the game in the editor) swaps between the main road and the yard, switching to the fly camera in the yard entrance and back to the previous camera.
- **Measured:**
  - road 670 nodes with the yard on, 629 with it off (the same as 7a4260d counted the same way);
  - yard 89 nodes;
  - 60 fps.
  - The earlier "621" was counted a different way.

## 11. Draft 10 Y2 — pending snap (built, waiting for approval) + conversation text

- **New `[yard]` section** (logic): `enabled`, `pending_time` 30, `guide_stop_range`, `guide_timeout`, `pending_line` "Banni! Get in!", `guide_line` "Banni saar, BEGA!", `line_time`.
- **On foot at the snap:** the snap becomes pending (`ConfrontationSequence.Step.SNAP_PENDING`).
  - Rage is set to 100 and locked (`Meter.locked`).
  - Shop buying is cancelled; GET IN works near the auto.
  - At 30 s comes `GUIDE_BACK`: controls off, and the player walks back by themselves (`Player.guide_direction`).
- **Once seated:** the scream and "Enough!", then `_begin_snap_run()`. Y3 replaces that call with the lane burst.
- **Player already seated:** the snap runs at once.
- **Hooks:**
  - `confrontation_sequence.gd`: `start`, `_process`, `try_get_in`, `player_near_auto`, `_board`, `_seated`; signals `snap_pending`, `guide_back_started`, `pending_seated`.
  - `main.gd`: `_ready`, `_process`, `_unhandled_input` (interact), `_on_confrontation_triggered`, `_on_snap_pending`, `_on_guide_back`, `_on_pending_seated`.
  - `meter.gd`: `locked`. `player.gd`: `guide_direction`.
- **Conversation** (designer change): popup lines in spoken Kannada, English letters.
  - "Neevu illiyavara?"; green "Haudu", red "YES".
  - The driver answers "Oh olledu olledu, naanu kooda!" (green) or "Sullugaara!" (red). Set by `[conversations] calm_answer` / `snappy_answer`.
- **Designer rule:** dialogue and popup text use spoken Kannada written in English letters (e.g. "Sari" for okay, "Ille" for no), never Kannada script. Shop signs keep their Kannada script.

## 12. Draft 10 Y3 — lane burst and swap (built, waiting for approval)

- **`scripts/systems/lane_run.gd` (`LaneRun`):** picks the nearest lane at least `[yard] min_run` m ahead, then: burst (old `[snap]` numbers) → brake to `turn_speed` → left quarter turn into the lane → screen dip at `dip_at_side` → swap (Road hidden and its processing off, FightYard shown) → the auto comes out of the yard's entrance lane → left turn onto the yard's shoulder → brake → `arrived(yard_distance)`.
- **Moving the auto:** done off its rails with `AutoRickshaw.place_free()` / `spin_wheels()`, `driving = false`. After arrival, `auto.distance` / `side` hold yard values; nothing calls `_place()` again during the fight.
- **Confrontation:** `in_yard`, `fight_point()`, `fight_forward()`, `lane_target()`, signal `lane_swapped`. `main.gd` passes `fight_point()` / `fight_forward()` to `d4.start` / `freeflow.start`.
- **Where yard fights happen:** always at yard distance about 75.5, side 6 (one shared yard).
- **Falls back to the old roadside snap:** no lane ahead (after about 1,630 m), `[env_yard]` off, or `[yard]` off.
- **Not done yet (Y4):** reinforcement autos, NPCs, the police, and the drag, body and bystander rings in the yard. `d4_reinforcements.gd` already places things from the `road_point` / `road_direction` it's given; Y4 must verify that.

## 13. Draft 10 Y4 — arrivals and police in the yard (built, waiting for approval)

- **Arrivals:** the reinforcement autos, Drivers B–F, crowd NPCs, the bystander ring and the drag/body line all place themselves from the `road_point` / `road_direction` the fight is started with. Since Y3 those are the yard's (`fight_point()` / `fight_forward()`), so they needed no change. Measured: everything stays inside the yard, d 29–118 and sides −5…24.
- **Police:** `D4Ending.police_route` [from, to] and `police_route_time`, set by `main.gd` after a lane run. They go from `[yard] police_start_past_wall` beyond the far-end wall gap, along yard side `police_side`, to `police_stop_ahead` past the fight. Trigger rules are unchanged. The main road keeps the old across-the-view arrival.
- **Next:** Y5, the phone build and measurements.

## 14. Second conversation change + Draft 10 Y5 (phone builds; measurements not run)

- **Conversation now** (`[conversations]`):
  - driver: "Location thumba doora, naan barolla. Illa andre extra duddu kodi!";
  - green: "Sari guru, neevu helidhange"; red: "No, the fare is already fixed";
  - driver's answers: "Olledu olledu, neevu smart manushya!" (green) / "Naan helidde fare. Naanu local!" (red).
  - `hud.gd` `_fit_text` wraps long popup text in a smaller font.
- **Builds:**
  - new export preset "Android Road Phone" (full game, arm64 + x86_64, `com.lastride.road`, `build/last_ride_road_phone.apk`, 103 MB);
  - "Android Arena Phone" rebuilt (`build/last_ride_arena_phone.apk`, 76 MB).
- **Not run:** the phone measurements (fps, load time, memory). No phone was connected; the designer put the emulator checks off for later. When a phone is available:
  1. install `build/last_ride_road_phone.apk`;
  2. measure in the yard fight;
  3. use the phone-load settings in section 7 if needed (`[env_traffic] per_lane` first).
- **Draft 10 status:** Y1–Y4 built and approved. Y5's builds are done; its measurements are open. Nothing from Draft 10 is committed yet.

## 15. Draft 11 F1: street frontage, weather, yard backs, road loop (waiting for approval)
- **Frontage:** left side, facade at side 13, about 170 merged buildings in 11 runs, one collision body per run. Clear at shops ±6 m, lanes ±4 m and after 1,630 m. Muted colours (designer). `[env_frontage]`, `road_builder.gd` `_build_env_frontage`.
- **Weather:** overcast pre-rain look, `[env_atmosphere]` (sunny values kept in comments) plus a cloud layer (`env_atmosphere.gd` `_make_clouds`).
- **Yard backs:** the backs of the street buildings behind the yard shops. `[env_frontage_yard]`, `_build_yard_backs`.
- **Road loop:** at 1,750 m the road bends left, crosses and bends left into the yard road. The yard is moved to meet it, and the end barrier is removed. A snap past the last usable lane drives the loop into the yard (`lane_run.gd` `CROSS` / `BEND2` / `LOOP_YARD`). `[env_end_turn]`.
- **Numbers:** 1,002 road nodes (670 with the new switches off), about 934 draw calls against 657, 60 fps. Phone not run.

## 16. Draft 11 F2: showrooms, mall, apartment skyline (waiting for approval)
- **Big buildings:** two glass-front showrooms (400 m with cars, 990 m with bikes) and a mall (1,320 m), each behind its own paved forecourt and cut out of the F1 runs. `[env_frontage_big]`, `road_builder.gd` `_build_big_sites`.
- **Skyline:** pale 6–10 storey apartment blocks 60–150 m out on both sides (left stops at 1,500 m), with ground strips under them. `[env_skyline]`, `_build_skyline`.
- **Numbers:** 1,117 road nodes (1,002 with F2 off), about 1,024 draw calls, 60 fps. Phone not run.

## 17. Main-road traffic + Draft 11 F3 tone match (waiting for approval)
- **Traffic:** oncoming only, in the right lane, round the loop from the yard side. Hidden during a main-road fight. `[env_main_traffic]`, `background_traffic.gd` main_road mode.
- **F3:** warmer light, paler horizon, more colour (saturation 1.15), exposure 0.84 to keep the pre-rain look; all in `[env_atmosphere]`. Comparison pictures in `docs/draft11_f3/`.

## 18. Draft 11 F4: final checks (Draft 11 complete, waiting for approval)
- No new errors through a whole ride and a fight.
- All 6 lane snaps, the loop snap and the late roadside snap reach their fights.
- With all Draft 11 switches off: road 670 and yard 89 nodes, the same as Draft 10.
- With them on: road 1,128 and yard 118 nodes, about 1,030 draw calls against 657, 60 fps on desktop, load about 10.6 s against 7.3 s.
- Phone APK `build/last_ride_road_phone.apk` rebuilt as "Draft 11". Not run on a phone.
- Nothing from Draft 11 is committed yet.

## 19. Draft 12 R1: rain (approved; Draft 12 done)
- **What it does:** rain starts at the snap scream and ramps up over 4 s: streaks on the active camera, wet road materials, 6 yard puddles, a darker sky and the `rain_loop` sound. A restart makes everything dry.
- **Where:**
  - `scripts/world/env_rain.gd` (new);
  - `env_atmosphere.gd` `set_rain`;
  - `audio_cues.gd` `set_volume_db` and the `rain_loop` cue;
  - `[env_rain]` in `data/draft4.cfg`.
- **Checks:** lane, loop and road fights; Player 1 at 0.000 m; police at 00:00 in the rain; 60 fps.
- **Not run:** a pending snap, F5 by hand, the phone.
