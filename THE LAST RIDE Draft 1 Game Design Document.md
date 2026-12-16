# THE LAST RIDE: Draft 1 Game Design Document

Dec 17, 2026 · @Hiru

## Overview and Draft 1 goal

Draft 1 is a test build of Mission 1 that proves the core loop: a self-driving auto stops for up to three cigarette runs, the driver’s rage climbs with every stop, and the third stop forces a fight that ends when the police arrive.

**The game.** THE LAST RIDE is a third-person 3D action/adventure for Android and iOS, built in Godot 4. The player is a passenger in a Bengaluru black-and-yellow auto-rickshaw with a grumpy, increasingly irritable driver. The journey is the setup; the confrontation is the payoff. The tone is parody and comedy, but the fight should feel serious and weighty.

**Draft 1 scope.**

- The player starts already seated in the auto. The on-foot start outside the house is left for Draft 2.
- One road of about 750 m with three cigarette shops, evenly spaced.
- Three identical “buy cigarettes” tasks, one per shop.
- A rage meter and a token counter drive everything.
- The third STOP always triggers the confrontation.
- A basic fight, then the police arrive and the mission ends.

**How to read this document.** Every number is a Draft 1 test value and will change in later drafts. Anything marked “Assumption” is proposed but not yet confirmed by the designer. All art is grey placeholder shapes.

## Rules for Claude Code and technical setup

**Tools.** Godot 4 Standard, GDScript only (no C#), Mobile renderer. Windows laptop with 16 GB RAM. Project folder: `C:\GameDevelopment\THE_LAST_RIDE`. Daily testing happens in the Godot Windows preview (F5 runs the project, F6 runs the current scene). The Android Emulator is for occasional checks only, because it is heavy on 16 GB. There is no physical Android phone. iOS testing needs a Mac with Xcode and comes later.

**The developer is a complete beginner.** Explain every step in simple language and give exact steps to test each milestone.

**Working rules.**

1. Inspect the existing Godot project before changing anything.
2. Build in small, testable steps, in the milestone order at the end of this document. Do not build the whole game at once.
3. Do not overwrite or delete working files without explaining why.
4. Keep every Draft 1 number (rage, tokens, distances, speeds, timers) in one data file, not buried in scripts, so later drafts can change them easily.
5. Keep systems modular (rage, tokens, stop zones, dialogue, shop, fight, police) so other characters, missions and abilities can be added later.
6. Use placeholder art only. No car assets: the vehicle is a three-wheel auto-rickshaw.
7. Design for touch controls and mobile performance from the start, with keyboard equivalents for testing on Windows.
8. Keep a `DEVELOPMENT_LOG.md` with changes, completed features, known issues and next steps.
9. Stay inside Draft 1 scope. If something is missing, ask; do not invent features.

## The road

The road is one straight stretch of about 750 m, with a wide shoulder at each shop and a barrier at the far end. The auto drives itself at a steady speed of about 11.25 m/s (roughly 40 km/h), so the whole road is about 68 s of pure driving. (This was raised 1.5x from the first value of 7.5 m/s, which took about 100 s.) The short road keeps the first test quick, with the rest of the time spent on the stop sequences and the fight.

| Feature | Position (m from start) | Notes |
| --- | --- | --- |
| Start | 0 | Player is already seated in the auto |
| Stop zone 1 | 50-120 | STOP button active; auto stops at the shop 1 pull-off |
| Shop 1 | 120 | Fixed short walk of 8-10 m from the auto to the counter |
| Stop zone 2 | 230-300 | STOP button active; auto stops at the shop 2 pull-off |
| Shop 2 | 300 | Same fixed walk |
| Stop zone 3 | 410-480 | A third STOP here triggers the fight, so shop 3 is never reached in the intended path |
| Shop 3 | 480 | Built and visible, used only if the player skips earlier zones |
| Confrontation pull-off points | 540, 600, 660, 720 | Generic shoulder spots with no shop; the fight happens at one of these |
| End of road | 750 | Barrier |

**Stop zones.** Each zone is about 70 m, roughly 6 s of driving. A “shop ahead” hint appears when the auto enters a zone. Tune the length in testing.

**Pull-off rule.** When the fight triggers, the auto drives on to the first pull-off point ahead of it and stops there. A third STOP pressed in zone 3 (410-480 m) therefore ends at the 540 m pull-off. In Draft 1 the pull-off points exist only after shop 3.

**Environment.** Grey road and shoulders, one simple building block with a counter for each shop, and a few barriers and trees. Nothing else is interactive.

## Rage, tokens and STOP

Two meters drive Draft 1. Rage decides when the fight starts; tokens are a shared pool spent on goodwill gestures and, in later drafts, on the victim card with the police.

| Meter | Start | Range | Notes |
| --- | --- | --- | --- |
| Driver rage | 30 | 0-100 | The confrontation starts when rage reaches 100 or more |
| Player tokens | 10 | 0-100 | Buying cigarettes for the driver costs 5 |

**How STOP works.** The STOP button is active only inside a stop zone. When the player presses it:

1. The game checks rage before adding any penalty. At 70 or more the driver refuses, and the player can press FORCE STOP. Below 70 he agrees.
2. The penalty for that stop number is added (table below). A forced stop adds a further +5.
3. If this is the third stop, or rage is now 100 or more, the confrontation starts (see Confrontation and combat). Otherwise the auto pulls into the shop’s pull-off and stops.

Stops are counted by accepted or forced STOP presses over the whole ride, not by which shop the player is at.

| Event | Rage change | Token change |
| --- | --- | --- |
| 1st STOP | +20 | 0 |
| 2nd STOP | +30 | 0 |
| 3rd STOP | +40, then the fight starts | 0 |
| FORCE STOP after a refusal | +5 on top of that stop’s penalty | 0 |
| Confirm “Buy Cigarettes FOR YOU” | +5 | 0 |
| Confirm “Buy Cigarettes for You and Auto Driver” | -5 | -5 |
| Choose “FOR YOU” while tokens are under 5 (driver option locked) | +30 | 0 |
| Waiting at a shop without pressing CONFIRM | Creeps up over time (placeholder: +1 every 15 s) | 0 |

The locked-option penalty must be built, but the intended Draft 1 path never reaches it, because the player has 5 or more tokens at shops 1 and 2. No other rage creep exists in Draft 1.

If rage reaches 100 from any source (for example waiting at a shop), the confrontation starts. See assumption 3 under Out of scope and assumptions to confirm for where it happens.

## The shop sequence

Each accepted stop runs the same cigarette task. The player chooses between two options, walks a short fixed distance, and presses a button at the shop to complete the choice. Rage and tokens change only when that button is pressed.

1. The auto stops at the shop’s pull-off point.
2. A two-option dialogue wheel appears.
3. The player picks an option.
4. The player exits the auto and walks the fixed 8-10 m to the shop counter. The same distance is used at every shop.
5. At the counter a CONFIRM button appears. Pressing it completes the purchase and applies the effects below.
6. The player walks back, gets into the auto, and the ride resumes.

| Option | Available | Effect on CONFIRM |
| --- | --- | --- |
| Buy Cigarettes FOR YOU | Always | Rage +5 (the driver is annoyed you bought none for him); no change to tokens |
| Buy Cigarettes for You and Auto Driver | Only with 5 or more tokens, otherwise greyed out | Rage -5, tokens -5 |

**If the player never presses CONFIRM.** The driver waits, rage creeps up with time, and the task stays unfinished until the player confirms.

**Assumption: no countdown.** The Draft 1 wheel has no timer, because the auto is stopped. The colour-coded wheel with a countdown comes in a later draft.

**Assumption: colours.** If colours are shown, “for You and Auto Driver” is green (expected to lower rage) and “FOR YOU” is yellow (raises rage slightly).

## Confrontation and combat

The confrontation starts when rage reaches 100 or more. In the intended Draft 1 path this always happens on the third STOP: the driver refuses to stop, drives on to the next pull-off point ahead, and the fight begins there.

1. The auto stops at the pull-off point. The driver exits, then the player exits.
2. The camera changes to a free third-person action camera and the player gets control.
3. The fight begins at this moment. A visible 60-second countdown starts, and the police never appear before it.
4. The driver chases and attacks the player. The player moves freely in the open area around the pull-off.
5. The fight ends one of three ways (table below).
6. Police arrive, stop the fight, and the mission ends with a simple end screen.

**Combat controls (Draft 1 minimum).** Move, Attack, Block (hold) and Dodge. Picking up objects, grab and throw are left for later drafts.

**Health.** Assumption: both fighters start at 100, shown as visible health bars.

**Feel.** Hits should read as heavy even with placeholder art: a short stagger, push-back, a brief hit pause, and simple sound and screen-shake placeholders. The driver AI walks up, attacks at intervals and sometimes blocks. Tune it so a fight can last the full 60 seconds.

| How the fight ends | What happens in Draft 1 |
| --- | --- |
| Driver’s health reaches 0 | Police arrive, mission ends |
| Player’s health reaches 0 | Police arrive, mission ends |
| Timer reaches 00:00 with both standing | Police arrive, mission ends |

All three endings lead to the same end screen. Later drafts split them into a new auto, the victim card, arrest and escape, or a retry.

## HUD and controls

The screen is designed for a phone held sideways, with a keyboard and mouse equivalent for testing in the Windows preview.

| Element | Shown when | Notes |
| --- | --- | --- |
| Rage bar | Whole ride and fight | 0-100 with the number, and a marker at 70 showing the refusal line |
| Token counter | Whole ride | Shown as tokens out of 100, starting at 10 |
| STOP button | Only inside a stop zone | Large, on the right; a “shop ahead” hint appears when the zone starts |
| FORCE STOP button | After the driver refuses | Replaces STOP |
| Two-option dialogue wheel | After each accepted stop | See The shop sequence |
| CONFIRM button | Next to the shop counter | Completes the purchase |
| Health bars | During the fight | One for the player, one for the driver |
| 60-second timer | During the fight | Top centre, always visible |
| End screen | After the police arrive | Simple text and a restart button |

**Controls.** On foot and in the fight, a left virtual stick moves the character and dragging on the right side turns the camera. Three buttons on the right (Attack, Block, Dodge) are used in the fight. In the auto the player does not steer or accelerate; the only inputs are STOP, FORCE STOP and the dialogue wheel.

## Out of scope and assumptions to confirm

**Not in Draft 1.**

- The on-foot start outside the house, and the walk to the auto.
- The colour-coded dialogue wheel for stop requests, wheel timers, and the wider dialogue system.
- Picking up objects, grab and throw, destructibles, and environmental fight moves.
- The victim card, the new auto, the “cops are looking for you” state, random police at stops, arrest and escape.
- Mission retry after the player is knocked out.
- Driver personality lines, Kannada signage, traffic, other tasks, and a destination or reason for the trip.
- Missions 2-5 and the other playable characters.

**Draft 1 values that will change.** The road layout and distances, all rage and token numbers, the refusal line of 70, the force-stop penalty, the stop penalties of +20/+30/+40, the FOR YOU penalty of +5, and the 60-second timer are test values. A better balance between rage and tokens is still to be designed.

**Assumptions to confirm.**

| # | Assumption | Why it matters |
| --- | --- | --- |
| 1 | If the player does not press STOP in a zone, that shop is skipped with no rage change and the stop count does not increase | Defines a skipped task |
| 2 | Reaching the end of the road (750 m) without a fight shows a simple “reached Point B” end screen | Defines a calm arrival |
| 3 | If rage reaches 100 while waiting at a shop, the fight starts at that shop’s pull-off | Pull-off points otherwise exist only after shop 3 |
| 4 | Both fighters start with 100 health | Health was not specified |
| 5 | The Draft 1 shop wheel has no timer and uses the colours above | Wheel details were not specified |
| 6 | The waiting creep is +1 rage every 15 s | The rate was not specified |

## Build milestones, worked examples and test checklist

Build in this order and test each milestone in the Godot Windows preview (F5) before starting the next. Add debug keys that set rage and tokens to any value, so each rule can be tested without replaying the whole ride.

| # | Build | How to test |
| --- | --- | --- |
| 1 | Project check, folders, and the road blockout with shop markers, stop zones and pull-off points | Run F5 and see a grey road of about 750 m with all markers in the right places |
| 2 | The auto driving itself with the chase camera | The auto drives start to end at a steady speed in about 68 s |
| 3 | Rage and token data, plus the HUD bars | Bars show 30 and 10; debug keys change them |
| 4 | Stop zones, STOP, penalties, refusal and FORCE STOP | STOP appears only in zones; set rage to 70 to test refusal and the +5 force penalty |
| 5 | The shop sequence: wheel, walk, CONFIRM, return | Each option applies its effect only on CONFIRM; waiting raises rage |
| 6 | The third STOP triggers the confrontation | The auto drives to the 540 m pull-off and both characters get out |
| 7 | The fight, 60-second timer, police and end screen | All three endings reach the same end screen |
| 8 | One run in the Android Emulator | The full loop plays; note any slowdown |

**Worked examples.** These four paths must come out exactly as shown. Each cell is rage / tokens after the step.

| Path | Start | STOP 1 | Shop 1 | STOP 2 | Shop 2 | STOP 3 |
| --- | --- | --- | --- | --- | --- | --- |
| Offer both times | 30 / 10 | 50 / 10 | 45 / 5 | 75 / 5 | 70 / 0 | 110, fight |
| Offer at shop 1 only | 30 / 10 | 50 / 10 | 45 / 5 | 75 / 5 | 80 / 5 | 120, fight |
| Offer at shop 2 only | 30 / 10 | 50 / 10 | 55 / 10 | 85 / 10 | 80 / 5 | 120, fight |
| Never offer | 30 / 10 | 50 / 10 | 55 / 10 | 85 / 10 | 90 / 10 | 130, fight |

**Why FOR YOU is +5.** If FOR YOU adds x rage, the “Never offer” path reaches 50 + x before the 2nd STOP and 80 + 2x after shop 2. Rage must stay under 70 at the 2nd STOP (x < 20) and under 100 until the 3rd STOP (x < 10), so any value from 1 to 9 works. +5 mirrors the −5 for buying for the driver and leaves room for the waiting creep.

**Test checklist.**

- [ ] The road matches the layout table and the auto drives it start to end.
- [ ] STOP is inactive outside the three stop zones.
- [ ] The driver refuses at 70 rage or more, and FORCE STOP adds +5 on top of the stop penalty.
- [ ] The driver option is greyed out below 5 tokens.
- [ ] Rage and tokens change only when CONFIRM is pressed.
- [ ] All four worked examples match.
- [ ] The third STOP always starts the fight at the 540 m pull-off.
- [ ] The 60-second timer starts only when the fight begins.
- [ ] Driver down, player down and timer end all show the police end screen.
