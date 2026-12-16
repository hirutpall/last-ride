# THE LAST RIDE — Development Log

Design reference: [`THE LAST RIDE Draft 1 Game Design Document.md`](THE%20LAST%20RIDE%20Draft%201%20Game%20Design%20Document.md) (Draft 1, Dec 17 2026), kept in this folder so Git tracks it.

## Project layout

| Folder / file | What it holds |
| --- | --- |
| `data/draft1.cfg` | **Every Draft 1 number** (road, speed, rage, tokens, stops, shop, fight). Edit here, not in scripts. |
| `scripts/autoload/config.gd` | Global `Config` that loads the data file. Use `Config.value("section", "key")`. |
| `scripts/world/track.gd` | `Track.point(distance, side, height)`: turns "metres along the road" into a 3D position. |
| `scripts/world/road_builder.gd` | Builds the grey road blockout from the data file. |
| `scripts/debug/debug_fly_camera.gd` | Debug-only free camera for checking the blockout. |
| `scripts/vehicle/auto_rickshaw.gd` + `scenes/auto_rickshaw.tscn` | The placeholder auto. Moves "on rails" by `distance`; other systems call `drive_to(metres)` and listen for `arrived`. |
| `scripts/camera/chase_camera.gd` | Chase camera that follows the auto. |
| `scripts/systems/meter.gd` | `Meter`: a number with limits and a `changed` signal (reusable for any meter). |
| `scripts/autoload/meters.gd` | Global `Meters`: `Meters.rage` and `Meters.tokens`, `Meters.reset()`. |
| `scripts/ui/hud.gd` | `Hud`: rage bar with the 70 marker, token counter, STOP / FORCE STOP button, message line. Shows things only; no rules. |
| `scripts/systems/shop_sequence.gd` | `ShopSequence`: wheel choice → get out → CONFIRM at counter → walk back → GET IN; waiting creep. |
| `scripts/characters/player.gd` + `scenes/player.tscn` | `Player`: on-foot capsule (CharacterBody3D), walks relative to the camera. |
| `scripts/camera/follow_camera.gd` | `FollowCamera`: third-person orbit camera with a spring arm (on foot; reused for the fight). |
| `scripts/ui/touch_controls.gd` | `TouchControls`: left virtual stick + right-half camera drag (touch and mouse). |
| `scripts/systems/boarding.gd` | `Boarding`: puts the player in / out of the auto and swaps camera + controls (shared by shop and confrontation). |
| `scripts/systems/confrontation_sequence.gd` | `ConfrontationSequence`: auto to the next pull-off, driver out, player out, `fight_ready`. |
| `scripts/characters/driver.gd` + `scenes/driver.tscn` | `Driver`: on-foot khaki capsule; walks to a spot, faces the player (fight AI in Milestone 7). |
| `scripts/combat/fighter.gd` | `Fighter`: combat component (health, attack, block, dodge, stagger, knocked down) on both characters; reusable for future characters. |
| `scripts/systems/fight_controller.gd` | `FightController`: starts the fight, 60 s timer, the three endings, hit feel, police, end screen. |
| `scripts/vehicle/police_car.gd` | `PoliceCar`: placeholder car with flashing lights and siren that drives in. |
| `scripts/ui/touch_button.gd` | `TouchButton`: round multi-touch button (fight buttons). |
| `scripts/audio/placeholder_sounds.gd` | Sounds generated in code (hit thump, block click, siren). |
| `scripts/systems/ride_controller.gd` | `RideController`: stop zones, STOP / refusal / FORCE STOP rules, pulling in at shops, when the confrontation starts. |
| `scripts/debug/debug_meter_panel.gd` | Debug-only F1 panel to type any rage / token value. |
| `scripts/main.gd` | Main scene script: starts the ride, debug keys, debug readout. |
| `scenes/main.tscn` | The main scene (runs on F5). |

Conventions: the road runs from the world origin along -Z. "Side" is metres to the **left** of the centre line (shops and pull-offs are on the left, as Bengaluru traffic keeps left).

## 2026-12-17 — Milestone 1: project check and road blockout

**Project check.** Found a fresh, empty Godot 4.8 project (Mobile renderer, Jolt physics, 1920×1080 landscape). No scenes or scripts existed, so nothing was overwritten. Only `project.godot` was edited: it now sets the main scene and registers the `Config` autoload.

**Completed**
- Folder structure: `data/`, `scenes/`, `scripts/autoload`, `scripts/world`, `scripts/debug`.
- `data/draft1.cfg` with every Draft 1 value from the GDD (most are not used yet).
- Road blockout, all built from the data file: 750 m road with a dashed centre line, green start line, three yellow stop zones (50–120, 230–300, 410–480 m), three shops (120, 300, 480 m) each with a shoulder, white parking box, 9 m footpath, counter and building, four orange pull-off posts (540, 600, 660, 720 m), red end barrier at 750 m, distance posts every 50 m, a few trees and roadside barriers.
- Debug fly camera with jump keys 1–6.

**Known issues / notes**
- The GDD names the project folder `C:\GameDevelopment\THE_LAST_RIDE`; the real project is in `C:\game DeV\LAST RIDE\last-ride`. Work continues in the real folder.
- Git comes from GitHub Desktop (not on the PowerShell PATH). No GitHub remote yet; the history is only on this laptop.
- `data/draft1.cfg` is not a Godot resource, so before the Android export (Milestone 8) add `data/*.cfg` to **Export → Resources → Filters to export non-resource files**.
- Tested by the developer with F5 in the Godot Windows preview: road and markers OK.

## 2026-12-17 — Milestone 2: self-driving auto and chase camera

**Completed**
- Placeholder auto-rickshaw: black body, yellow canopy, three wheels (one front, two rear) that spin with speed, khaki driver capsule in front, blue player capsule seated behind (`DriverSeat` / `PassengerSeat` markers for later milestones).
- The auto drives itself in the left lane from 0 m to 746 m (stops `end_stop_margin` = 4 m before the barrier). It speeds up and brakes smoothly using `[auto] acceleration`; expected ride time is about 101 s.
- `drive_to(distance)` + `arrived` signal, ready for Milestone 4 (stopping at shops) and 6 (driving to a pull-off).
- Chase camera behind and above the auto; numbers in the new `[camera]` section of the data file.
- Debug readout (distance, speed, ride time) and debug keys: **C** switch chase / fly camera, **T** fast-forward ×4, **R** restart.
- New data values: `[auto] acceleration, lane_side, end_stop_margin`, `[camera]` section.

**Checks**
- Ran headless with the Godot 4.8 console exe (`C:\game DeV\Godot_v4.8-stable_win64.exe\`): no script errors.
- Tested by the developer with F5 in the Godot Windows preview: OK.

**Known issues / notes**
- The player cannot do anything in the auto yet (STOP comes in Milestone 4).
- Reaching the end shows only a debug line; the "reached Point B" end screen is GDD assumption 2 and is not built.

## 2026-12-17 — Milestone 3: rage and tokens, HUD

**Completed**
- `Meter` class and global `Meters` autoload (rage and tokens), reset to the data-file start values (30 / 10) whenever the ride starts or restarts.
- HUD top-left: RAGE bar 0–100 with the number, a white marker and "70" label at the refusal line; bar turns from orange to red at 70+. Token counter "TOKENS 10 / 100" below it. Bars update by themselves and the rage bar slides smoothly.
- Debug keys: **Y/H** rage ±10, **U/J** tokens ±5. **F1** opens a panel (top-right) to type any rage (0–150) or token (0–100) value, plus a reset button.
- Debug readout moved to the bottom-left so it doesn't cover the HUD.

**Design decision**
- Rage is allowed above 100 (the bar just stays full and the number shows e.g. "120 / 100"), because the GDD worked examples reach 110–120 on the third STOP. Rage never goes below 0. Tokens are kept within 0–100.

**Checks**
- Headless run: no script errors.
- Scripted headless test: start 30/10; rage +90 → 120 (not clamped); tokens −15 → 0 (clamped); rage −5 → 0; HUD labels updated ("70 / 100", "TOKENS 0 / 100"); after a scene restart meters return to 30/10 and keep working.

## 2026-12-17 — Milestone 4: stop zones, STOP, refusal, FORCE STOP

**Completed**
- `RideController` runs the ride. Entering a stop zone shows "SHOP N AHEAD" and the big round red **STOP** button (right side, thumb reach). Outside zones, or in a zone already stopped in, there is no button.
- STOP checks rage before the penalty: at 70+ the driver refuses and a purple **FORCE STOP** button replaces it. Penalties +20 / +30 / +40 by stop number; FORCE STOP adds +5. Stops are counted over the whole ride; skipped zones don't count (assumption 1).
- Accepted stop: the auto drifts onto the shop's shoulder over the last 15 m and stops on the white parking box (brakes harder if STOP is pressed late in the zone).
- Confrontation trigger: the 3rd STOP, or rage reaching 100 from any source (including debug keys). For now it only shows a message and the auto drives on; Milestone 6 builds the real confrontation.
- Keyboard: **Space** = STOP / FORCE STOP. Debug: **N** leaves the shop and continues (stand-in until the Milestone 5 shop sequence).
- `drive_to`, `pull_over(distance, side)` and `pull_out()` on the auto. New data values: `[auto] pull_over_length`, `[ui] message_duration`. New input action `stop` (Space) in Project Settings → Input Map.

**Design decision (confirmed by the designer, 2026-12-17)**
- On the 3rd STOP there is no refusal check and no FORCE +5: the driver "refuses" by heading straight for the fight. This is the only way the GDD worked examples come out exactly (Offer both: 70 → 110; Offer at shop 1 only: 75 → 115). The refusal line only matters for stops 1 and 2.

**Checks**
- Scripted headless test (real scene, fast-forwarded): STOP ignored before zone 1; STOP 1 → rage 50, auto parks at 120 m on the shoulder; with rage 70 STOP 2 is refused (rage unchanged), FORCE STOP → 70+30+5 = 105 → confrontation; "Never offer" path 30 → 50 → 80 → 120 with STOP (not FORCE) offered at rage 80 in zone 3; skipping zones 1–2 then a late STOP at 470 m → counted as stop 1 (+20) and parks at shop 3 (480 m).

## 2026-12-17 — Milestone 5: the shop sequence

**Completed**
- After an accepted stop a two-option wheel appears: yellow "Buy Cigarettes FOR YOU" [1] and green "Buy Cigarettes for You and Auto Driver (-5 tokens)" [2]. Below 5 tokens the green option is grey and says LOCKED. No countdown (assumptions 5).
- After choosing, the player steps out on the shop side, the camera switches to a third-person follow camera, and the player walks the footpath to the counter.
- Near the counter (2 m) a blue **CONFIRM** button appears (E on keyboard). Only CONFIRM changes the meters: FOR YOU +0; FOR YOU while locked +30; with driver −5 rage, −5 tokens.
- After CONFIRM the player walks back; near the auto (2.5 m) **GET IN** appears. Getting in switches back to the chase camera and the auto pulls out and drives on.
- Waiting creep: from the moment the auto stops until CONFIRM, rage +1 every 15 s (assumption 6). If that pushes rage to 100 the shop task is cancelled and the confrontation trigger fires (the confrontation itself is Milestone 6).
- On-foot controls: left virtual stick (bottom-left) and drag on the right half of the screen to turn the camera; both also work with the mouse (left button). Keyboard: W A S D. Fake mouse events from touches are ignored so a finger is never counted twice.
- The auto now has a collision box, so the player can't walk through it. The temporary N key is gone.
- New data values: `[shop] confirm_range, board_range`, `[on_foot]` and `[follow_camera]` sections. New input actions: move_forward/back/left/right (W S A D), interact (E).

**Checks**
- Scripted headless test through the real scene: **all four GDD worked examples match exactly** (Offer both 110, Offer at shop 1 only 115, Offer at shop 2 only 115, Never offer 120), with meters unchanged after choosing and after a CONFIRM attempt from too far away.
- Locked option can't be picked at 0 tokens; 31 s of waiting → +2 rage; locked FOR YOU confirm → +30; real walking with W moves the player on the floor; GET IN puts the player back and the ride continues.

**Known issues / notes**
- Touch controls are only tested with the mouse so far; real multi-touch gets checked in Milestone 8 (Android Emulator).
- The interact range is measured to the counter's front edge; tune `confirm_range` if it feels too strict.

## 2026-12-17 — Tuning: auto speed ×1.5

- At the designer's request `[auto] speed` went from 7.5 to **11.25 m/s** (about 40 km/h). The GDD's speed and timing (road section, stop zones, milestone 2 test) have been updated to match. The full ride now takes about **68 s** instead of about 101 s, and each 70 m stop zone lasts about **6 s** instead of 9–10 s.
- Acceleration is unchanged (3 m/s²), so speeding up from a stop takes about 3.75 s and braking for a shop starts about 21 m before it.

## 2026-12-17 — Design change: "FOR YOU" now raises rage (+5)

At the designer's request, "Buy Cigarettes FOR YOU" now raises the driver's rage: `[shop] for_you_rage_change` = **+5** (was 0). The locked FOR YOU (+30) is unchanged.

**How +5 was chosen.** If FOR YOU adds x, the worst intended path ("Never offer") goes 30 → 50 → 50+x → 80+x → 80+2x → 120+2x. The rules that must still hold:
- Rage before the 2nd STOP must stay under the refusal line 70, so 50 + x < 70, which means x < 20.
- Rage must stay under 100 until the 3rd STOP, so the fight always starts on STOP 3: 80 + 2x < 100, which means **x < 10**.
- Every unit below 10 is room for the waiting creep (+1 per 15 s at a shop). At x = 5 the worst path ends shop 2 at 90, so the player can wait about 150 s in total before rage reaches 100 early.
- "Offer both times" never uses FOR YOU, so it doesn't change. The locked FOR YOU (+30) stays much worse than the normal one (+5).

**New worked examples** (rage / tokens). The GDD has been updated to match: the rage table, the shop table, the colour note, the worked examples, and the list of values that will change.

| Path | Start | STOP 1 | Shop 1 | STOP 2 | Shop 2 | STOP 3 |
| --- | --- | --- | --- | --- | --- | --- |
| Offer both times | 30 / 10 | 50 / 10 | 45 / 5 | 75 / 5 | 70 / 0 | 110, fight |
| Offer at shop 1 only | 30 / 10 | 50 / 10 | 45 / 5 | 75 / 5 | 80 / 5 | 120, fight |
| Offer at shop 2 only | 30 / 10 | 50 / 10 | 55 / 10 | 85 / 10 | 80 / 5 | 120, fight |
| Never offer | 30 / 10 | 50 / 10 | 55 / 10 | 85 / 10 | 90 / 10 | 130, fight |

Checked with the scripted test through the real scene: all four paths match.

Note: the wheel's yellow colour was meant as "neutral" (GDD assumption). FOR YOU is now slightly bad, but the colour is unchanged.

## 2026-12-17 — Milestone 6: the confrontation trigger

**Completed**
- When the confrontation starts and the auto is moving, it drives on to the first pull-off point it can brake for comfortably (540 / 600 / 660 / 720 m) and parks on that shoulder. After a 3rd STOP in zone 3 that is always 540 m.
- If the auto is already standing (rage hit 100 while waiting at a shop), the fight happens right there (assumption 3). If no pull-off is left ahead (only possible with debug keys after about 700 m), the auto stops at the end of the road.
- Then the driver gets out (0.8 s after stopping), walks 4 m onto open ground and turns to face the player; 1.2 s later the player gets out facing him, with the third-person camera and on-foot controls. A player already on foot (e.g. walking to the counter) stays where they are. Any unfinished shop task is cancelled.
- `fight_ready` signal and a "FIGHT!" message; the fight itself, timer and police are Milestone 7.
- Refactor: getting in and out of the auto now lives in one `Boarding` helper used by both the shop visit and the confrontation (no behaviour change for the shop).
- New data values: `[driver]` and `[confrontation]` sections.

**Checks**
- Scripted headless test through the real scene, 6 cases: the 4 worked paths (rage 110 / 120 / 120 / 130) all stop at **540 m** on the shoulder; rage reaching 100 by waiting creep at shop 1 → fight at **120 m**; FORCE STOP at shop 2 (rage 105) → **540 m**. In every case the driver is out and about 4 m from the player, the player is out with the follow camera, and the shop task is cancelled.
- Milestone 5 worked-example test still passes after the refactor.

## 2026-12-17 — Milestone 7: the fight, timer, police and end screen

**Completed**
- The fight starts when both characters are out. The HUD shows a **60-second countdown** top centre (it turns red in the last 10 s; it only starts now), **YOU** and **DRIVER** health bars (100 each, assumption 4), and the fight buttons bottom-right: big **ATTACK**, **BLOCK** (hold) and **DODGE**. The token counter hides during the fight; the rage bar stays.
- Keyboard: **F** attack, **Q** (hold) block, **Space** dodge, **W A S D** move. The player always faces the driver in the fight (lock-on, easier on a phone).
- `Fighter` component on both characters. A punch is wind-up → hit → recovery. A clean hit does damage, staggers (can't act for 0.35 s) and knocks back. Blocking from the front takes 20% damage and only slides you back a little. A dodge is a quick dash during which you can't be hit. After a stagger you can't be staggered again for 0.8 s, so neither side can stun-lock the other.
- Hit feel with placeholders: a brief hit pause (the game nearly freezes for 0.07 s), camera shake (stronger when you get hit), and a generated thump sound (a lighter click for a blocked hit). Placeholder visuals: a fist box punches forward, a guard box shows while blocking, the body leans back when staggered and lies flat when knocked out.
- Driver AI: closes in, punches every 1.4–2.2 s with a slow, readable wind-up (0.4 s against the player's 0.15 s), blocks 35% of the time when you start a punch, backs off when crowded, and sidesteps when something blocks his path.
- Endings: driver health 0, player health 0, or timer 0:00 with both standing. The fight stops, "POLICE!" appears, and a placeholder police car (white, flashing red/blue, siren) drives in from 70 m behind and stops beside the fight. 1.5 s later the **same end screen** appears for all three: "THE POLICE ARRIVED", one line saying how it ended, and **PLAY AGAIN**.
- Debug keys in the fight: **K** driver −25 health, **L** player −25 health, **O** timer −10 s. Tip: press F1 and set rage to 100 to jump to the fight.
- Fix: the orange pull-off posts no longer have collision (the driver got stuck behind the 540 m post).
- New data values: `[fight]` hit pause, shake, police timing, end-screen delay; new `[fight_player]` and `[fight_driver]` sections with every combat and AI number. `player_health` / `driver_health` moved to `max_health` in those sections. New input actions: attack (F), block (Q), dodge (Space).

**Interpretation**
- GDD step 3 says "the police never appear before it". I read this as "never before the fight starts". So a knockout ends the fight straight away and the police arrive then, as the endings table says ("Driver's health reaches 0 → Police arrive"). If the police should always wait for 0:00, that's a small change.

**Checks**
- Scripted headless test of all three endings through the real scene (rage 100 → 540 m → fight). Player spamming attack: driver knocked out after about 32 s. Player standing still: player knocked out after about 23 s. Player holding block: **timer ends at 60 s** with both standing (player at 48 hp). In every case the timer started at 60 when the fight began, fighters stopped, the police drove in and stopped beside the fight, the same end screen appeared, and the game speed was restored after hit pauses.
- Milestone 5 (worked examples) and Milestone 6 (confrontation) tests still pass.

**Known issues / notes**
- Fight buttons and the stick use multi-touch code that is only tested with the mouse so far; check in the Android Emulator (Milestone 8).
- The police car has no collision and can overlap a fighter who has drifted into the lane.
- Reaching the end of the road with no fight still shows only the debug "ARRIVED" line. The "reached Point B" end screen is GDD assumption 2, not yet confirmed.
- Fight balance is a first guess; all numbers are in `[fight_player]` / `[fight_driver]`.

**Next steps**
- Milestone 8: one run in the Android Emulator (export setup, `data/*.cfg` export filter, touch check, performance notes).
