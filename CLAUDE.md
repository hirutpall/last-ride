# THE LAST RIDE

A mobile action game for Android, landscape and touch; the keyboard works for testing on the PC.
Player 1 rides an auto in Bengaluru, the driver snaps, and the fight grows into a story: rooftops, a palace, an escape, an island and the city of Gauhati.
Godot 4.8, GDScript only (no C#, no add-ons), Mobile renderer. Main scene: `scenes/main.tscn`.

## Talking to the designer
- A complete beginner: simple words, no jargon, exact keys and buttons.
- End each job with: what was done, what was not checked, how to try it.
- Never say a test passed unless it was run. The designer judges look, sound and feel.

## Safety
- Commit and push only when the designer asks; typing `/finish-draft` counts as asking for both. The exception: a restore-point commit before a big change.
- Never delete or rename old sounds, models or systems. New versions go behind a switch (`enabled` in their config section), so there is a way back.
- `project.godot`: keep `[layer_names]` and `reflection_count`. Leave the `[editor] movie_writer` lines out of commits.
- Leave the designer's open Godot editor alone. Do not edit project files while a test runs.
- Saves and settings are in `%APPDATA%\Godot\app_userdata\Last Ride`. Tests must never write there (see Tests).
- Change or restart a scene only with `D22Swap.to()` / `D22Swap.again()`, never `reload_current_scene()`.
- Never search one `AStarGrid2D` from two threads; use `D22Routes.twin()`.
- `Config.override()` is for tests and old test scenes, not for new game code.

## Numbers and texts
- Every number and text goes in `data/draft4.cfg`, not in scripts. Read it with `Config.value("section", "key")`.
- Before adding a `[section]`, search the file for that name. Two sections with one name are silently merged.
- A `Color(...)` in the file needs four numbers. Keep the file UTF-8.
- Do not change existing values unless asked.
- New key? Check that it is free in the game and is not a Godot shortcut (F5 to F8, F10, F11).

## Phone limits
- At most 1,200,000 triangles on HIGH and 350,000 on LOW.
- Heavy effects only on HIGH, each with a switch. `D19Detail.low()` tells which level is on.
- Measure the frame time before and after a heavy change. The PC says little about a phone: say so.

## Content rules
- No real brand, shop, hotel or maker names or logos, and no copied characters. The designer has approved some names; they are in the legal list.
- Temples, mosques, churches and courts stay shut, cannot be climbed, and have no fights near them. No fighting on school or college grounds.
- Gore stays locked off for under 18 (`D18Age.minor()`, `scripts/draft15/gore_settings.gd`).
- Every new legal question goes into `LEGAL_CHECKS_BEFORE_RELEASE.md` in the same job.
- Pop-ups and dialogue: spoken Kannada in English letters. Friends and Player 1 speak English. Gauhati: Assamese-English. Button hints: English.
- No signs or arrows for enemies outside the picture: the designer had them removed.

## Tests
- Run only the must-run tests for what changed. The designer plays the rest.
- `/quick-test` runs ten short checks (about 4 minutes); `/quick-test gauhati` runs one. They are in `tests/checks/`.
- Tests of earlier drafts are in `tests/old/` (see its `README.md`). New tests go into `tests/`, never into `scripts/`.
- At the end of a turn `.claude/hooks/check_game.ps1` checks by itself that the game compiles (not the shaders).
- `/finish-draft 36 "short title"`: test, log, commit, push, phone app. Only the designer starts it.
- `/phone-test`: the newest APK on the designer's phone, with numbers and errors. Only the designer starts it.
- Always start tests with `tests/run.sh`: it gives them a save folder of their own.

## Where things are
The folders in `scripts/` are named after the draft that brought them. Class names start with the draft number (`D24Island`).

| Area | Place |
|---|---|
| Start, menus, order of the story | `main.gd`, `draft16/`, `draft18/d18_story.gd` |
| Ride, stops, driver's rage | `systems/`, `vehicle/`, `autoload/meters.gd`, `draft18/d18_stops.gd` |
| Street of the ride | `world/`, `draft26/`, `draft27/` |
| Yard fight | `draft4/` (base), `draft5/`, `draft7/`, `draft15/`, `draft17/` |
| Tutorial | `tutorial/` |
| Parkour, chase | `draft19/` |
| Rooftop fight, stick, machete, friends | `draft20/` |
| Hangar | `draft21/` |
| Palace, walking, stealth, guns | `draft22/` (`d22_walk.gd` moves Player 1 in all open areas) |
| Jailer, Great Escape | `draft23/` |
| Island, cars, jetpack, store | `draft24/` |
| Player 1's body | `draft25/`, `draft28/` |
| Bodies, collisions, katana, checkpoints | `draft28/` |
| Gauhati: city, people, metors, rides | `draft29/` (city plan in `data/gauhati/`) |
| School, rain in fights | `draft33/` |
| Sound | `audio/audio_cues.gd` (all cues), `draft34/` (steps, groans, credits) |
| SUPER SPRINT, SUPER CAR, PEDAL | `draft35/` |
| Finale: the port | `draft36/` (places in `d36_plan.gd`, order of the story in `d36_mission.gd`) |
| Rebels over the roofs of the island | `draft36/d36_runner.gd` |
| Finale: wire, yard, gate (M4) | `draft36/d36_sneak.gd`, guards on the ground `d36_watch.gd` |
| Finale: Jailer's film, 100 guards (M5) | `draft36/d36_hundred.gd` |
| Look of the port: ground, light, fronts of houses | `draft36/d36_look.gd`, `draft36/d36_walls.gd`, `shaders/d36_town.gdshader` |
| Houses with the kit of pieces (buildings upgrade) | `draft37/d37_kit.gd`, `shaders/d37_house.gdshader`, `[d37_kit]` |
| Island with the kit: pieces round the camera, plain meshes farther off | `draft37/d37_near.gd` |
| Port with the kit; over the walls of roofs and down the front | `draft37/d37_port.gd`; `draft37/d37_rim.gd` |
| Houses of Gauhati: tin roofs, verandahs, towers (buildings upgrade) | `draft38/d38_houses.gd`, `[d38_houses]` |
| Palace in carved stone: arches, ledges, domes (buildings upgrade) | `draft39/d39_palace.gd`, `[d39_palace]` |
| Soft lamps: palace (`d22_palace.gd`, `[d37_light] palace*`), parkour roofs; floors that shine | `draft39/d39_lamps.gd`, `[d39_parkour]`; `draft39/d39_shine.gd`, `[d39_shine]` |
| Houses and far towers of the street of the ride (buildings upgrade) | `draft40/d40_street.gd`, `[d40_street]` |
| Fight yard: its shops, houses round it (buildings upgrade) | `draft40/d40_yard.gd`, `[d40_yard]` |
| Colour grading of every area | `draft39/d39_grade.gd`, `[d39_grade]` |
| Friends in stealth, Arjun decides, their steps | `draft36/d36_stealth.gd`, `draft36/d36_steps.gd` |
| Port, wishes of 2026-12-30: marks for the next aim; roof guards that move; silent rebels; alarm at a body; TAKE HIM button; 100 men spread; friends spread in a fight; body and camera turn to the target; leaps to another roof | `draft41/` (`d41_guide`, `d41_stir`, `d41_silent`, `d41_alarm`, `d41_order`, `d41_spread`, `d41_fight`, `d41_face`, `d41_gap`), one section each |
| Billboards and posters of Gauhati with links (new poster = one line in `[d41_ads] list`) | `draft41/d41_ads.gd`, pictures in `assets/ads/` |
| Wishes of 2026-12-30: houses round the parkour roofs, dry rooms, voices, scopes, accidents, solid things, pairs in grabs, no lag at finishers, combo meter, sky and garden of Gauhati | `draft42/` (`d42_roofs`, `d42_dry`, `d42_voice`, `d42_scope`, `d42_crash`, `d42_solid`, `d42_pair`, `d42_smooth`, `d42_combo`, `d42_words` (QUICK, FAST … on walls), `d42_sign` (hollow counter signs), `d42_glass` (glass buttons, `[d42_buttons]`; `d42_tube` (health, rage), `d42_hint` (boxes of hints)), `d42_sunset`, `d42_park`), one section each |
| Saving | `draft24/d24_save.gd`, `draft29/d29_save.gd`, `draft28/d28_checkpoint.gd`, `draft22/d22_tokens.gd` |
| Graphics settings | `draft18/d18_street_lights.gd` (level), `draft19/d19_detail.gd`, `draft27/d27_graphics.gd` |
| Test arenas | `test/`, scenes in `scenes/test/` |
| Tools that build meshes and pictures | `tools/` |

## Commands
Folder names contain spaces: quote every path. These are for Git Bash, from the project folder.

```bash
G="/c/game DeV/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
# after a new class_name, shader or asset
"$G" --headless --path . --import </dev/null
# all quick checks; only some; an old test (-w: in a window, with pictures)
bash tests/run.sh
bash tests/run.sh compile settings
bash tests/run.sh old h_fight roof_arena
```

Phone app, only when asked. It takes minutes, so run it in the background. The script raises the number, builds beside the last good APK, checks the new one and only then changes places (preset "Android Road Phone"):

```bash
bash .claude/skills/finish-draft/finish.sh build "Draft 36"
```

## The log
`DEVELOPMENT_LOG.md` is very long. Never read it whole: search it, or read the last entries.
New entries go at the end in the present style: files, functions and `[section] key`s; what was checked and what was not; "if something looks wrong"; phone knobs.
