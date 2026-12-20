# Draft 14 (combined): U0, inspection and proposal

Brief: `CLAUDE_CODE_Draft14_Combined.md` (chosen by the designer over `..._HUD_Traffic_Arrivals.md`).
The designer asked to go on to each next step without waiting, so this proposal is followed as written unless they object.

## Part A: what exists now and what changes

| Item | Where it is made now | Plan |
|---|---|---|
| Personality text | `scripts/autoload/personality.gd`: `_move_to` → `_show_banner` (level name banner, `level_sting`); `_pause_level` label in the pause menu; `LevelIcon` (inner class) beside the pause button, reacting only to level changes | Banner and pause-menu level text hidden. `LevelIcon` draws one of 5 level icons and pops (1.0 → 1.4 → 1.0, 0.4 s) on **every** point change, tinted green (down) or red (up). New `[d14_hud]` switch; off = the old banner and text. |
| Rage-change texts | `ride_controller.gd` `_skip_zone` "(rage +N)" and the stop message "(rage +N)"; `hud.gd` `show_conversation_result` "(rage ±N)" and `flash_rage_change` (big ±N beside the bar) | The "(rage …)" parts and the ±N label are left out; `hud.gd` flashes a glow on the rage bar and its frame instead (green for a drop, red for a rise, 0.5 s, stronger for bigger changes), driven by `Meters.rage.changed`. Other messages unchanged. |
| Execute button | `scripts/draft5/d6_execute_button.gd` (a `TouchButton`, shown while `D5Execution.can_execute`) | Same node, size and place; draws a red vector icon (a skull-and-fist shape in Godot shapes) with a pulsing glow while available and a flash on press. |
| Health bar | `scripts/draft4/d4_hud.gd` `_make_health_bar` / `set_health` (already keeps `_last_health`) | One tween on the existing bar: red glow and a small shake on damage, green glow on heal, scaled by the amount. Health values untouched. |
| Floor markers | `road_builder.gd` `_build_start` (StartLine), `_build_stop_zones` (StopZone1–5, yellow), `_build_conversation_points` (Talk stripes), `_build_distance_posts` (Post…). All without collision. | Built as now, then hidden with `[env_road] hide_markers = true`. Nothing in gameplay reads them. |
| STOP button | `hud.gd` `_build_stop_button` (StopButton); rules in `ride_controller.gd` (`current_zone`, `_zone_ends`, `press_stop`, `_skip_zone`) | While STOP or FORCE STOP shows: a radial ring and the seconds left = (zone end − auto distance) ÷ auto speed, read only. Cues `stop_tick` (each second), `stop_tick_fast` (last 3 s), `stop_expire` (zone left unused). Placeholder .wav files from `scripts/tools/make_placeholder_sounds.gd` (it never overwrites). |
| Joystick | `touch_controls.gd`: base alpha 0.15, knob 0.45; the full-rect fix stays | Both multiplied by `[ui] joystick_alpha` (0.35 of fully opaque look). |

**Traffic jam (U3).** Now: `background_traffic.gd` moves 24 single vehicles on the far carriageway on the CPU every frame. Cheapest jam: one `MultiMeshInstance3D` per vehicle type (car, auto, scooter, bus, lorry: 5 draw calls) with a small shader that moves every vehicle itself (stop-and-go crawl 0.5–2 m/s as a traffic wave), so the CPU moves nothing. Vehicle colours baked into the mesh so each type is one draw call. Hidden in the yard (it belongs to the main road). `[jam] enabled = false` gives back the old moving traffic. Honks: 4 `AudioStreamPlayer3D` placed along the jam near the camera, a random `honk_car` / `honk_bus` / `honk_auto` every 0.6–2.5 s, only while the main road is visible.

**Yard arrivals (U2).** Now: `d4_reinforcements.gd` `_send_autos` brings 5 autos (Drivers B–F) to `parking_spots()`; `d5_crowd.gd` `arrive_from_autos` takes one NPC out of each auto. Plan (yard only, `[arrivals] enabled`): drivers B–F still come in 5 autos; 3 autos park and drop an NPC as now; 2 autos (drivers only) park across the middle of the yard road 20–30 m from the fight; 2 cars (`VehicleShapes.car`, same simple colliders as the autos) drive in about 3–4 s later, stop 6–8 m behind them, honk 2–3 times, then their NPCs walk to the bystander spots through the same crowd code. On the main road (yard off) the arrival stays as it is.

**The police conflict.** The police drive in from the yard's FAR end and stop 12 m past the fight. **Fix:** the blocking autos and the queued cars go on the ENTRANCE side of the fight (where the player's auto came in from), so the police route stays clear. Police timing unchanged.

## Part B: the tutorial

- **Fight start and end:** `main.gd` `_start_draft4_fight` makes a `D5Session` and calls `start(player_at, driver_at, road_point, road_direction)`; the end is `D4Ending` (`time_left`, `counting`, police, `ended`).
- **Yard shown and hidden:** `LaneRun` swaps `Road.visible` / `FightYard.visible` at the dip.
- **Practice drivers on cue:** `D4Brain.enabled` turns the AI's attack choice off; a tutorial director then calls the driver's existing attack entry points (`D4Driver.take_slot(true)` / `attack_heavy_now()`, `D6Attacks.start_from()` for charges and grabs) when a lesson asks. The real AI files are not edited.
- **Controls:** the input map has `attack`, `block` (counter), `dodge` (dash), `interact`, `stop` and the moves. TAUNT (E) and EXECUTE (G) are hard-coded keys in `d5_session.gd`. Proposal: add `taunt` and `execute` actions to the input map on the same keys, so the tutorial reads every label from the input map; `d5_session.gd` keeps its keys, so play is unchanged.
- **Pause menu:** `personality.gd` builds it (`toggle_pause`); the Combat Guide button and the replay button go there.
- **First-run flag:** a `ConfigFile` at `user://tutorial.cfg`, the same way `personality.gd` saves.
- **Start after the tutorial:** the tutorial runs as its own mode in `main.tscn` before `ride.start_ride()`, and ends by reloading the scene (exactly like a restart) with the flag set, so the ride starts as now.
- **Runtime overrides the tutorial will need** (only in tutorial mode, reported again in U4): countdown off (`D4Ending.counting`), police off, Player 1 can't die (health refill), reinforcements off until lesson 11, knockdown counts shorter (lesson 8), rain off.
- **Store rating:** the execution lesson shows the existing gore. Flagged for the gore settings draft.

## Files and order
U1 HUD (`personality.gd`, `hud.gd`, `ride_controller.gd` text only, `d4_hud.gd`, `d6_execute_button.gd`, `road_builder.gd`, `touch_controls.gd`, `audio_cues.gd`, `make_placeholder_sounds.gd`) → U2 arrivals (`d4_reinforcements.gd`, `d5_crowd.gd`, new `scripts/world/arrival_cars.gd`) → U3 jam (new `scripts/world/traffic_jam.gd` + shader, honks) → U4–U7 tutorial (new `scripts/tutorial/`) → U8 APK.
