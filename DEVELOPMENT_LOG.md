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
- ~~Milestone 8: one run in the Android Emulator~~ **Postponed until after Draft 2** (designer's decision, 2026-12-17). When it happens, it still needs: Android Studio + emulator, Godot Android export templates, adding `data/*.cfg` to the export filter, a real multi-touch check (stick + fight buttons at once), and performance notes.

## Draft 1 status (2026-12-17)

Milestones 1–7 are done and tested in the Windows preview and with scripted headless tests. Milestone 8 (Android Emulator) is postponed until after Draft 2. Open items to decide or confirm:
- GDD assumption 2: a "reached Point B" end screen when the ride ends without a fight (not built).
- Whether the police should arrive at once after a knockout (as built) or always wait for 0:00.
- Fight balance and the rage / token balance (all values in `data/draft1.cfg`).

---

# DRAFT 2

Design reference: [`THE LAST RIDE Draft 2 Game Design Document.md`](THE%20LAST%20RIDE%20Draft%202%20Game%20Design%20Document.md) (Dec 17 2026), kept in this folder. Draft 1 is saved in Git as the tag **`draft-1`**.

**Designer decisions before starting (2026-12-17)**
- The snap's fast burst lasts **2 seconds** (the GDD says 4 s). With the placeholder speed-up and braking rates the auto then stops roughly 60 m after the snap starts instead of 75 m; tuned in Milestone 7.
- Audio: use stock/built-in sound where possible. Note: Godot ships no sound files, so "built-in" here means sounds generated by code (as Draft 1 did), saved into the `audio` folder under the GDD's file names, so real recordings can replace them later. Built in Milestone 7.
- Auto speed: back to the GDD's **7.5 m/s** (Draft 1 used 11.25).
- The Android Emulator run (Milestone 9) waits until after Draft 2.

**Rule notes from reading the GDD (to confirm if wrong)**
- The refusal check now applies to **every** STOP, including the 5th (worked example 2 needs it: STOP 5 at 75 → refused, forced → 105). Draft 1 skipped it on the final stop.
- "Shop 1 finished" = back in the auto after shop 1.
- Rage reaching 100 by waiting at a shop is treated like the shop case (driver out in about 2 s).
- All four worked examples check out by hand: 115, 105, 111, 112.

## 2026-12-17 — Draft 2 Milestone 1: road blockout

**Completed**
- New numbers file `data/draft2.cfg` (renamed from `draft1.cfg` in Git, so its history is kept; the Draft 1 values stay in the `draft-1` tag). `Config` now loads it.
- Road is **1,750 m** with **five shops** at 250, 550, 850, 1150, 1450 m. Each stop zone is 70 m and ends at its shop (180-250, 480-550, 780-850, 1080-1150, 1380-1450). Walk from parked auto to counter: 9 m.
- **Conversation markers** (purple stripe + "TALK" label): 100 m, then about 370, 670, 970, 1270 m (120 m after each of shops 1-4). New `[conversations]` section. Markers only; the conversation system is Milestone 6.
- **No pull-offs.** A paved shoulder now runs along the whole left side, and a **20 m clear strip** (Assumption 3) beside the road on both sides has no trees, barriers or posts, so a fight can happen anywhere. Trees and concrete barriers stand beyond it. The 50 m distance posts are now markers with no collision.
- New `[snap]` section with the 2.5x speed, 2 s burst and placeholder speed-up/brake rates (used from Milestone 7).
- Auto speed set to 7.5 m/s.
- Debug fly camera: keys **1-7** jump to start, shops 1-5, end of road; **8** jumps to conversation 1.

**Checks**
- Headless test: all five zones are 70 m and end at their shops; shops, talk markers and end barrier at the right distances; walk 9 m; nothing solid within 24 m of the centre line except the shops; shoulder covers the whole road; the auto drives the full road in **234.9 s** (GDD: about 233 s; the extra is speeding up and braking).

**Known issues / temporary state**
- The rest of the game still follows the Draft 1 rules (3 STOPs, old penalties, fight on the 3rd STOP) until Milestones 3-5 update them. With no pull-offs, a fight for now drives to the end of the road; the snap replaces this in Milestone 7.

**Next steps**
- Milestone 2: the auto with the chase camera on the longer road.

## 2026-12-17 — Speed change (designer)

- Cruise speed doubled: **15 m/s** (about 54 km/h; GDD: 7.5). Stop zones now last about 4.7 s of driving, and the road about 117 s.
- Snap burst: **4x cruise = 60 m/s** for **2 s** (GDD: 2.5x for 4 s). Placeholder rates in `[snap]`: speed up at 30 m/s², brake at 20 m/s², so the auto stops roughly **175 m** after the snap starts (GDD: about 75 m). The latest snap (about 1450 m) still stops well before the 1750 m barrier. Tuned when the snap is built (Milestone 7).
- The Draft 2 GDD was updated to match (designer's request): 15 m/s, about 117 s of driving and about 5 min per run, 4.7 s per zone, snap 4x for 2 s stopping about 175 m ahead (overview, road, snap sequence, audio table, values-that-will-change, milestones 2 and 7, test checklist).
- Timing check: a 5 s conversation now covers 75 m. Talk 1 (100 m) ends about 175 m, just before zone 1 at 180 m; talks 2-5 (120 m after leaving a shop) end about 35 m before the next zone.

## 2026-12-17 — Draft 2 Milestone 2: self-driving auto and chase camera

**Completed**
- No code changes needed: the Draft 1 auto and chase camera read everything from the data file, so they already follow the new road and speed.

**Checks**
- Headless drive of the whole road: top speed exactly 15 m/s, stays in the left lane (2 m) the whole way, stops at 1746 m (4 m before the barrier), **121 s** in total (117 s at full speed plus about 2.5 s each to speed up and brake). The chase camera stays 7.3-9.1 m behind the auto (it trails a bit further at the higher speed).

**Known issues / notes**
- At 15 m/s the auto needs about 37.5 m to brake gently (`acceleration` 3). A STOP pressed late in a 70 m zone still parks at the shop because the auto brakes harder when needed; checked properly in Milestone 4.

**Next steps**
- Milestone 3: Draft 2 rage and token values, the "capped at 99 until shop 1 is finished" rule, the HUD bars and debug keys.

## 2026-12-17 — Draft 2 Milestone 3: rage, tokens and the shop-1 cap

**Completed**
- Rage and token values are the same as Draft 1 (rage starts 30, refusal line 70, fight at 100; tokens start 10, 0-100). Rage still may go above 100 (worked example 1 reaches 115); it never goes below 0.
- **New rule: rage is capped at 99 until shop 1 is finished**, so no fight can start in the first stretch. New value `cap_before_first_shop = 99` in `[rage]`. `Meter` got a `ceiling`; `Meters.finish_first_shop()` lifts it, and a ride restart puts it back.
- "Shop 1 finished" = the player gets back in the auto after their **first** shop visit. If zone 1 was skipped (Draft 2 says skipping has no effect), the first shop visited counts, so the cap can't get stuck on forever. (To confirm.)
- HUD unchanged: rage bar with number and 70 marker, `TOKENS n / 100`.
- Debug: **Y/H** (rage ±10) and **U/J** (tokens ±5) follow the game rules, so Y stops at 99 before shop 1. The **F1** panel sets exactly what you type, even above the cap (so you can still jump straight to a fight), and has a new **"Shop 1 done (rage cap off)"** tick box. The debug text shows whether the cap is on.

**Checks**
- Headless test: start 30/10 and HUD text; 80 + 40 → 99 before shop 1 with no confrontation; rage floor 0; tokens clamp 0-100; Y key stops at 99; F1 panel can set 120 and that starts the confrontation; reset brings the cap back; after shop 1 the cap is off and 90 + 25 = 115; the tick box switches the cap.

**Next steps**
- Milestone 4: stop zones with the five Draft 2 penalties (+5/+10/+15/+20/+25), refusal on every STOP including the 5th, FORCE STOP +5, and the 5th STOP starting the fight.

## 2026-12-17 — Draft 2 Milestone 4: five STOPs, refusal and FORCE STOP

**Completed**
- `[stops]`: penalties **+5 / +10 / +15 / +20 / +25**, FORCE STOP +5, `fight_on_stop_number = 5`.
- `RideController`: the refusal check (rage 70 or more → driver refuses, FORCE STOP replaces STOP) now runs on **every** STOP, the 5th included. Draft 1's "no refusal on the final stop" exception is removed.
- The 5th STOP always starts the confrontation after its penalty; rage reaching 100 still does too (after shop 1). For now the confrontation is the Draft 1 one (drive to the end of the road, get out, fight); the snap replaces it in Milestone 7.
- Unchanged and still working: STOP only inside a zone the auto hasn't stopped in, "SHOP n AHEAD" when a zone starts, stops counted over the whole ride.

**Checks** (headless, through the real ride; shop visits faked with the GDD's shop rage until Milestone 5)
- **Worked example 1** (conversations off, never offer): 30 → STOP1 35 → shop 45 → STOP2 55 → shop 65 → STOP3 80 → shop 90 → STOP4 refused → forced **115** → fight at stop 4. Exact match.
- 5th STOP at rage 75: refused, forced → **105** → fight (worked example 2's last step).
- 5th STOP at rage 40: accepted → 65 → still the fight.
- Rage 95 before shop 1: STOP 1 refused, forced → capped at **99**, auto parks at shop 1, no fight.
- The auto parks at every shop (250/550/850/1150 m, side 6). STOP is never offered outside a zone.
- At 15 m/s, STOP pressed at 200, 240 and 247 m all park exactly at shop 1 (250 m).

**Known issues / notes**
- A STOP pressed in the last few metres of a zone stops the auto very abruptly (from 15 m/s in about 3 m). It works, but looks like an emergency stop.
- Shop rage changes are still the Draft 1 values until Milestone 5 (FOR YOU +5, locked +30).

**Next steps**
- Milestone 5: shop values (FOR YOU and locked option +10, offer -5 rage / -5 tokens), applied only on CONFIRM; the shop case when rage reaches 100 is Milestone 7.

## 2026-12-17 — Draft 2 Milestone 5: shop sequence

**Completed**
- `[shop]`: **FOR YOU +10**, **FOR YOU while the driver option is locked +10** (Draft 1: +5 / +30). Offer to the driver unchanged: rage -5, tokens -5, greyed out below 5 tokens. Waiting creep unchanged: +1 every 15 s until CONFIRM (Assumption 4).
- The shop flow itself (wheel → get out → walk 9 m → CONFIRM → walk back → GET IN) needed no code change. Getting back in after the first shop lifts the rage cap (Milestone 3).

**Checks** (headless, full rides with real shop visits, conversations off)
- **Never offer** = worked example 1: 30/10 → S1 35 → shop 45 → S2 55 → shop 65 → S3 80 → shop 90 → S4 refused → forced **115** → fight at stop 4.
- **Offer at shops 1 and 2** (then locked): 30/10 → S1 35 → shop 30/5 → S2 40 → shop 35/0 → S3 50 → shop 60 (locked) → S4 80 → shop 90 (locked) → S5 refused → forced **120** → fight at stop 5. Matches the GDD's rules (worked example 2 is the same path with conversations, tested in Milestone 6).
- Rage and tokens don't change when choosing, nor when CONFIRM is pressed away from the counter; only CONFIRM at the counter applies them.
- Locked driver option can't be chosen at 0 tokens; waiting 31 s adds +2; locked FOR YOU adds +10; the player really walks; getting back in continues the ride.

## 2026-12-17 — Waiting creep faster (designer)

- Standing at a shop without pressing CONFIRM now adds **+1 rage every 3 s** (was every 15 s, GDD Assumption 4), i.e. +20 a minute. `wait_creep_interval = 3.0` in `[shop]`. The debug text now reads the rate from the data file.
- Effect on real play: choosing an option plus the 9 m walk to the counter takes a few seconds, so a normal shop visit now usually adds about +1 or +2 rage before CONFIRM. The GDD's worked examples assume no waiting, so in real play the numbers can come out 1-2 higher per shop (and a slow player can reach the refusal line or the fight sooner). The headless tests confirm instantly, so the worked examples still match there.
- Checked: waiting 31 s now adds +10; both full-ride paths still match.
- The Draft 2 GDD was updated to match (rage table and Assumption 4).

## 2026-12-17 — Draft 2 Milestone 6: conversations

**Completed**
- New `ConversationSystem` node (`scripts/systems/conversation_system.gd`), its own module like the shop and the fight.
  - Trigger points: talk 1 at 100 m; talks 2-5 120 m after the player gets back in at shops 1-4.
  - A talk only starts if the player and driver are both in the auto, the auto is moving, it isn't in a stop zone, and no fight is coming. Otherwise that talk is **skipped** (not delayed).
  - Replies: "Okay Okay" rage **-3**, "Thu" rage **+15**. Their left/right order is shuffled at random every time.
  - 5 s to choose. When it runs out, one reply is picked 50/50 and applied the same way, and the bubble says it was a random pick.
  - When the fight starts, an open bubble closes and the remaining talks are dropped.
  - Signals `started`, `ticked` (last 2 seconds) and `replied` are ready for the audio cues in Milestone 7.
- HUD: a white speech bubble in the upper middle ("AUTO DRIVER (talk n)", the driver's line, a green and a red reply button, a countdown ring that turns red in the last 2 s), then the picked reply with its rage change. A big **+15 / -3** flashes next to the rage bar. New `CountdownRing` control. The camera doesn't change and the auto keeps driving.
- Keys: **1 / 2** pick the left / right reply during a talk (they still pick shop options at a shop). Debug: **N** starts the next talk at once (only while both are in the auto and no fight is coming). The debug text shows the talk on screen, the talks due and where, and which were done or skipped.
- New values in `[conversations]`: count, driver line, reply texts, -3 / +15, choice time 5 s, ticks in the last 2 s, result shown for 1.5 s.

**Checks** (headless, real conversations and real shop visits, CONFIRM pressed at once)
- **Worked example 2** (all calm, offers at 1 and 2): 30 → t1 27 → S1 32 → shop 27/5 → t2 24 → S2 34 → shop 29/0 → t3 26 → S3 41 → shop 51 → t4 48 → S4 68 → shop 78 → t5 75 → S5 refused → forced **105** → fight at stop 5. All 5 talks happened.
- **Worked example 3** (snappy at 4 and 5): … shop 51 → t4 66 → S4 86 → shop 96 → t5 **111** → fight from talk 5.
- **Worked example 4** (never offer, snappy at 2 and 3): 30 → t1 27 → S1 32 → shop 42 → t2 57 → S2 67 → shop 77 → t3 92 → S3 refused → forced **112** → fight at stop 3.
- With worked example 1 (Milestone 5), **all four worked examples match exactly**.
- Rules: replies appeared on both sides across talks; a talk due inside a stop zone is skipped; on timeout a random reply is applied with 2 ticks first; N starts the next talk; a snappy reply at 95 before shop 1 stops at 99 with no fight, and talk 1 isn't repeated; the fight closes an open bubble and no talk can start after.

**Known issues / notes**
- "Shuffled" is random each time, so the same order can come up twice in a row. The GDD checklist says the replies "swap sides between conversations"; if it should strictly alternate, that's a one-line change.
- No sounds yet (Milestone 7).

**Next steps**
- Milestone 7: the snap (4x speed for 2 s, stop on the roadside, driver then player get out, fight), the shop case, the scream and all audio cues.

## 2026-12-17 — Conversations happen even without stopping (designer)

**Change**
- Talks 2-5 are now fixed at **370, 670, 970 and 1270 m** (120 m past shops 1-4) and happen whether or not the player stopped at that shop. Before, they were only scheduled when the player got back in at a shop, so skipping a zone also skipped the next talk.
- The rage cap ("99 until shop 1 is finished") now also ends when the auto **drives past shop 1** without stopping. Otherwise a player who skips shop 1 would be stuck at 99 forever and conversations could never start the fight.
- The talk markers on the road no longer say "about".

**Why the earlier rules still hold (the maths)**
- After a stop the auto always pulls out from the shop's own spot (250, 550, 850, 1150 m), so "120 m after getting back in" was already exactly 370, 670, 970, 1270 m. For players who stop, nothing changes: **all four worked examples give the same numbers** (rechecked: 105, 111, 112; example 1 has conversations off).
- Timing: at 15 m/s a 5 s talk covers 75 m, so talks 2-5 end about 35 m before the next stop zone (445 vs 480 m, etc.) and talk 1 ends at 175 m, before zone 1 (180 m). A talk never runs into a zone, so the "not in a stop zone" rule never skips a scheduled talk in normal play.
- "No fight before shop 1" still holds: the cap stays on until 250 m, and talk 1 (100 m) is the only talk before that.
- The 5th-STOP rule and "stops are counted by presses" are unchanged.

**What skipping players now get** (checked headless)
- Never stop, all snappy: 30 → 45 → 60 → 75 → 90 → **105**, fight from talk 5 (about 1270 m).
- Never stop, all calm: 30 → 27 → 24 → 21 → 18 → 15, no fight, reaches the end of the road.
- Never stop, rage 90, snappy at talk 1: capped at 99; cap lifts at 251 m; calm 96; snappy **111** → fight from talk 3.
- Stop only at shop 2 (offer), all calm: 27, 24, S1 29, shop 24, 21, 18, 15, end of road. Talks started at 100/370/670/970/1270 m in every run.

**Open point** (solved below)
- A player who skips zones and stays calm could reach the end of the road with no fight.

## 2026-12-17 — Skipping a stop zone adds rage; fight guaranteed by zone 5 (designer)

**Rules**
- Driving out of a stop zone without stopping (or after a refusal without FORCE STOP) adds a **skip penalty**: zone 1-5 = **+15 / +20 / +25 / +30 / +35**. A message says "NO STOP AT SHOP n: driver annoyed (rage +x)". New `skip_penalties` in `[stops]`.
- **Zone 5 always ends in the fight**: a STOP there starts it (like the 5th STOP, after its penalty and refusal check), and so does driving out of it without stopping. New `last_zone_always_fights = true`.
- The rage cap now lifts at 250 m exactly (passing shop 1), before the zone-1 skip penalty is added.

**Why these numbers (the maths)**
- Each skip penalty = that zone's STOP penalty if it were that stop number (5 × zone) **+ the FOR YOU +10**. Skipping therefore costs the same as stopping and buying only for yourself, and more than stopping and offering. Because skipped zones don't raise the stop count, later stops get cheaper penalties, but never enough to make skipping the cheap route.
- Conversations keep their weight: one talk per stretch either way, ±(−3 / +15), and the skip penalties are on the same scale as stop + shop, so the "Why five" balance in the GDD still applies.
- A simulation of all 1,024 combinations (stop or skip at each of 5 zones × calm or snappy at each of 5 talks, offers whenever affordable, refusals forced) with skip penalties alone left **11 rides with no fight** (all calm, early skips, offers used later; they ended at 80-95). Penalties big enough to close that by rage alone (+25 to +45) would start most fights at zone 2-3 and drown out the conversations. The zone-5 rule closes the gap instead.
- Result with both rules, all 1,024 rides: **every ride reaches the fight by zone 5**. Where it starts: between zones 2-3 (talk) 32, zone 3: 256, between 3-4 (talk) 120, zone 4: 380, between 4-5 (talk) 82, zone 5: 154.
- Players who stop at every zone are unaffected: **worked examples 2-4 rechecked, same numbers** (105, 111, 112); worked example 1 has no conversations and no skips.

**Checks** (headless, real game)
- Never stop, all snappy: 45, skip 60, 75, skip 95, talk 3 → **110**, fight.
- Never stop, all calm: 27, 42, 39, 59, 56, 81, 78, skip 4 → **108**, fight at zone 4.
- Rage 90, snappy at talk 1: capped 99, skip 1 at 250 m → **114**, fight (just past shop 1).
- Stop only at shop 2 (offer), all calm: … skip 4 88, talk 5 85, skip 5 → **120**, fight at zone 5.
- Stops at zones 2-5 with offers, all calm (one of the 11 that used to escape): … talk 5 60, STOP at zone 5 → 80 → **fight at zone 5**.

**Notes**
- Shop 5 can now never be visited (a STOP there always starts the fight), as the GDD intended ("normally never visited").
- The "reached Point B" screen (Assumption 6) is no longer reachable, since every ride ends in a fight.
- The Draft 2 GDD was updated to match: overview table, road table (talk positions, shop 5), rage table (skip rows), STOP step 3, new "Skipped stop zones" and "Zone 5" paragraphs, conversation positions, snap triggers, the shop-1 cap wording, out-of-scope list, Assumption 6 and the test checklist.

## Draft 2 · Milestone 7: the snap and audio cues

**What was built**
- **The snap** (`confrontation_sequence.gd`, rewritten; Draft 1 pull-offs removed). When rage reaches 100, the fifth STOP happens or zone 5 is reached:
  - STOP and conversations switch off.
  - The subtitle `DRIVER: "Enough!"` shows for 3 s and the scream plays.
  - The auto bursts towards 60 m/s for 2 s, then brakes at 20 m/s² and drifts onto the roadside. The run is about 175 m.
  - The driver gets out (door slam), then the player, and the fight starts.
  - A snap near the end always stops at the barrier, never past it.
- **Shop case.** If the player is on foot at a shop when rage hits 100, there is no run: the driver gets out after 2 s and the fight is at the shop.
  - If the purchase is done, GET IN still works for those 2 s. Getting back in in time gives the normal snap.
  - If the player is still seated at the shop wheel, it is a normal snap at once (the GDD's "back in the auto" rule).
- **Auto** (`auto_rickshaw.gd`): `snap_run()` with BURST / BRAKE phases, and a `snap_braking` signal for the screech.
- **Audio** (`scripts/audio/audio_cues.gd`, new autoload `AudioCues`):
  - Plays the GDD's 10 cues by file name from `audio/` (.wav or .ogg) on a new **SFX** bus (`default_bus_layout.tres`).
  - A missing file prints a warning once and that cue is silent; the game keeps running.
  - The engine rev loops, and its pitch rises with speed during the burst.
- **Placeholder sounds.** Godot has no built-in sound library, so `scripts/tools/make_placeholder_sounds.gd` builds the 10 `audio/*.wav` files from simple waveforms (chimes, mumble, scream, screech and so on).
  - It never overwrites an existing file, so real recordings can be dropped in under the same names.
- **Hooks** (`main.gd`):
  - Conversation start: chime, then mumble.
  - Last 2 s: ticks.
  - Calm or snappy reply sound; on a timeout, a buzzer and then the picked reply.
  - Snap: scream, rev, screech, door slam.
  - All conversation sounds are cut when the snap starts. R (restart) stops all sounds.
- **Data** (`[snap]`): `line = "Enough!"`, `subtitle_time = 3.0`, `shop_case_delay = 2.0`. The unused `pulloff_points` was removed.
- **Debug:** **X** = snap now. The debug text shows the snap step, where it started and how long the run was.

**Tested (headless, `test_d2_m7.gd`): all checks OK**
- All 10 files load on the SFX bus.
- Rage 90, snappy at talk 1 gives 99 (cap); skipping zone 1 gives 114 and the snap at 250 m.
  - Subtitle and scream appear, the burst reaches about 56-60 m/s, and the engine rev plays.
  - Run of 177 m, screech, roadside stop (side 6), door slam, driver and player out, fight running.
  - No conversations after that.
- Late snap at 1,640 m stops at exactly 1,746 m (the end stop) and the fight still starts.
- Shop case: the player at the counter; driver out after 1.9 s; the auto doesn't move; fight at 250 m.
- Shop case with the player back in within 2 s: normal snap from the shop (151 m run).
- Seated at the shop wheel: normal snap at once.
- Timeout: ticks and buzzer are heard.
- Reruns: Milestone 6 (worked examples 2-4 and rules) and the skip tests are all still OK.
  - The old Milestone 5 trace test no longer matches. It was written before conversations existed, and the random replies now change its numbers. This is not a bug.

**Next steps**
- Milestone 8: fight, police and end screen check against the Draft 2 GDD.
- Later: swap placeholder sounds for real free-licence recordings (same file names).

## Draft 2 · Milestone 8: fight, timer, police and end screen

The Draft 2 GDD says the fight is "unchanged from Draft 1, except that it happens wherever the auto stops after the snap". So this milestone was mostly a check that the Draft 1 fight works anywhere on the road and at a shop.

**Changes**
- The fight's hit and block thumps and the police siren now play on the **SFX** bus, so one slider controls every sound effect.
- Comments: `fight_controller.gd` points to the Draft 2 GDD. The health comments in `draft2.cfg` point to Draft 2 Assumption 5 (Assumption 4 in Draft 1).

**Tested (headless, `test_d2_m8.gd` + `test_d2_m8_restart.gd`): all checks OK**
- Every ending was tested at every place: driver knocked out, player knocked out, and time up, each on the open road (577 m), at a shop (shop case, 250 m) and at the end of the road (1,746 m).
- In every case:
  - Before the fight: no timer and no fight HUD.
  - The fight starts with 60 s, both on 100 hp, and the timer, bars, buttons and rage bar visible.
  - Both fighters stand on the clear strip left of the road (player about 7 m, driver about 11 m from the centre line).
  - When the fight ends, the police drive in. The end screen appears only after the police stop 6 m behind the fight.
  - Same screen ("THE POLICE ARRIVED") with the right line for each ending.
- The end screen's restart button gives a clean ride: rage 30, tokens 10, cap back on, driving, normal speed, sounds stopped.

**Draft 2 status:** Milestones 1-8 are done. Milestone 9 (Android emulator) is postponed by the designer until after Draft 2.
