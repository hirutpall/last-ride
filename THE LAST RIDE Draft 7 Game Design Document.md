# THE LAST RIDE: Draft 7 Game Design Document

Dec 19, 2026 · @Hiru

## Overview

Draft 7 makes the fight from Drafts 4 to 6 feel better and more fluid, replaces the taunt with a 3 s cigarette animation, and fixes the personality meter. No new mechanics are added to the combat itself. Everything in Draft 6 stays as written unless this document changes it.

Scope is Mission 1 and its first playable test only. Every number is a placeholder, kept in the one combat data file, and tuned after the combat tests. The 180 s countdown is still a placeholder.

| Area | Draft 6 | Draft 7 |
| --- | --- | --- |
| Enemy spacing | Not specified | Evenly spread on two rings with at least 2 m between enemies |
| Enemy being hit | Attackers act on their own timers | The enemy Player 1 is hitting cannot start a new attack until Player 1 pauses for 1.6 s |
| Taunt recharge | Fixed 20 s, minus 8 s per execution | A combo meter speeds it up: +5% per hit, up to 2×. Executions still take 8 s off. |
| Counter on a new target | Normal speed | The dash plays at ×0.4 until the hit lands |
| Hit impact | Strong but cheap effects | Hit freeze, camera shake, bodies snapping back, a stagger every third hit |
| Counter feedback | None | A spark on the striking fist, alternating left and right |
| Taunt | Mixamo clip, 2 s stun, 5 s reckless period | A 3 s cigarette animation, attackers in slow motion, counters registered by button press, countdown paused |
| Healing | Finisher +15 | Also +10 per taunt activation and +25 per successful execution |
| Personality meter | Bad Civilian starts at 20 points | Bad Civilian starts at 10 points, and a rage of 70 also raises the meter to at least 10 |

Draft 6 stays frozen. The Draft 7 changes are listed section by section below, with the build milestones and the test checklist at the end.

## Technical rules for Godot 4.8 and Claude Code

The project is built in Godot 4.8 with GDScript only and the Mobile renderer, and it is tested in the Windows preview (F5 runs the project, F6 runs a scene) with early checks in the Android Emulator. The person using this document is a complete beginner, so Claude Code does the whole build inside Godot, including the animation, and reports in plain language.

- **Check the installed version.** This document was written without access to the Godot 4.8 documentation. Before using a node, class or editor feature, Claude Code checks that it exists in the installed version and records any difference in `DEVELOPMENT_LOG.md`.
- **One data file.** Every Draft 7 number (distances, windows, speeds, percentages, heal amounts, meter points) lives in the one combat data file, never inside a script.
- **Separate pieces.** Each system is its own scene or script that reads the data file: spacing and hit lock, combo meter, counter slow-mo, hit reactions, fist sparks, the taunt, healing, and the personality meter. Any of them can be switched off for a test without touching the rest.
- **Three kinds of slow motion.** They must not be mixed up.
  1. The counter slow-mo slows everything to ×0.4 until the hit lands, using the engine time scale. The countdown runs on game time, so it slows too.
  2. The taunt slow-mo slows only the attackers (their animation speed and their movement) to ×0.4, for the whole taunt animation. Player 1 plays at normal speed.
  3. The finisher slow-mo from Draft 4 is unchanged, and the countdown is paused during it.
- **One countdown with a pause switch.** The countdown can be paused by the finisher and by the taunt animation, and it otherwise follows game time.
- **Test scenes.** Each milestone has a small test scene that runs with F6. The taunt animation has its own preview scene (see the build sheet).
- **Audio.** Audio files go in the `audio` folder. A missing file stays silent and never crashes the game.
- **Performance.** Only the 1 or 2 enemies being hit get the full body reaction. Sparks, smoke and blood use small CPU particle effects. The worst case on screen is still 17 characters plus 5 autos, as in Draft 5, and the Android Emulator is checked after the hit reactions are in.
- **Development log.** Every change is added to `DEVELOPMENT_LOG.md`.

## Enemy spacing and the hit lock

Enemies stay evenly spread around Player 1, and an enemy who is being hit cannot start a new attack until Player 1 pauses. Together these make a chain of hits feel continuous.

### Spacing

- **Inner ring.** Up to 3 attackers stand on a ring about 3.5 m from Player 1, evenly spaced (120 degrees apart for 3).
- **Outer ring.** Every other driver and active NPC stands on a ring about 6 m out, evenly spaced between the inner-ring attackers.
- **Minimum gap.** At least 2 m between any two enemies. If two get closer, the one farther from Player 1 moves away.
- **Re-spacing.** The spacing is recalculated at the start of every wave and whenever an enemy is knocked down or dragged away. Enemies move smoothly to their new spot and never snap.
- **Waiting characters.** Bystanders and idle NPCs stay at the roadside, as in Draft 6. They are not part of these rings.

### The hit lock

- **What it does.** While Player 1 is successfully hitting an enemy, that enemy cannot start a new attack. He may attack only if Player 1 pauses.
- **The pause.** The lock lifts when Player 1 has not landed a successful hit on him for 1.6 s.
- **Only the enemy being hit.** Other attackers are never locked. An attack by another attacker can interrupt Player 1’s chain, except during the taunt ability (see the taunt section).
- **An attack already warned.** An attack whose warning is already showing is not cancelled. The lock only stops a new attack from starting.
- **Who it applies to.** Drivers and hostile NPCs, and light and heavy attacks, including the shoulder charge and the grab.
- **What counts as a hit.** A strike, a counter, and a chained counter-strike on that enemy. A blocked strike does not count.

| Value | Placeholder |
| --- | --- |
| Inner ring radius | 3.5 m |
| Outer ring radius | 6 m |
| Minimum gap between enemies | 2 m |
| Hit lock lifts after | 1.6 s without a successful hit |

## Combo meter and taunt recharge

The combo meter counts Player 1’s successful hits in a row and drops to 0 only when Player 1 takes a hit. The higher it is, the faster the taunt recharges.

- **Counting.** Each successful strike, counter and chained counter-strike adds 1. A blocked strike adds nothing. Executions and the taunt itself do not add.
- **Resetting.** The meter drops to 0 whenever Player 1 takes damage from anyone. It does not fade with time. Healing does not change it.
- **Taunt recharge speed.** The taunt’s cooldown ring fills at 1 + 0.05 × the combo count times its normal speed, capped at 2× (reached at 20 hits). At 12 hits, for example, the speed is 1.6× and the 20 s cooldown takes about 12.5 s.
- **Executions.** Each successful execution still takes 8 s off the cooldown, on top of the faster fill.
- **Display.** The combo count shows as a number beside the taunt button, and the taunt ring visibly fills faster as it grows. This is an assumption to confirm.
- **Hit lock.** The same hits that raise the meter keep the hit lock on the enemy being hit.

| Value | Placeholder |
| --- | --- |
| Recharge speed per hit | +5% |
| Maximum recharge speed | 2× (at 20 hits) |
| Taunt cooldown | 20 s |
| Execution refund | 8 s |

In the simulation the meter averaged only 2 to 4 hits, because the simulated Player 1 hits slowly and gets hit often. A real player with a long chain will reach much higher values, so the real boost will be larger. The cap and the per-hit value are the first things to tune after the combat tests.

## Counter slow-mo, hit weight, body reactions and fist sparks

These four changes make hits feel heavier and counters feel sharper. None of them changes damage or health.

### Counter slow-mo

- **Trigger.** Player 1 has landed a successful hit on an enemy within the last 1.6 s, and then presses the counter button successfully against a different enemy.
- **Effect.** The dash or burst to the new target plays in slow motion, 60% slower (speed ×0.4), with everything slowed. Everything returns to normal speed the moment the counter-strike lands.
- **Countdown.** The countdown follows game time, so it slows with everything else and the slow-mo costs no countdown time.
- **Not used.** There is no slow-mo when the counter is on the same enemy Player 1 is hitting, or when Player 1 was not hitting anyone.
- **Cost in real time.** If the dash lasts 0.25 s, the slow-mo adds about 0.375 s each time. That happens 8 to 17 times per fight, so about 3 to 6 s of real time per fight.

### Hit weight

- **Hit freeze.** A short freeze of the hit animation on every strike: 2 to 4 frames (about 0.03 to 0.06 s), and about 0.1 s on the strike that knocks a driver down. The finisher keeps its own slow-mo.
- **Camera shake.** A small shake that scales with the hit, larger on knockdown strikes.
- **Player 1.** He is pushed slightly forward on contact, so the lunge reads as a heavy punch.
- **Sound.** The impact sound is layered with a short cloth rustle.

### Body reactions

- **Springy offsets.** When an enemy is hit, his head, spine and arms are pushed in the direction of the hit by an extra bone offset on top of the normal reaction animation. The offset springs back in about 0.25 s.
- **Stagger.** Every third hit in a row on the same enemy makes him take a stagger step.
- **Knockdown strikes.** The 6th, 5th, 4th and 3rd strikes that knock a driver down get the biggest reaction and knockback.
- **Who gets it.** Only the 1 or 2 enemies being hit get the full effect. Characters are not ragdolls, to stay light on a phone.

### Fist sparks

- **When.** On every counter-strike, a small burst of sparks appears at the fist that strikes.
- **Which fist.** The fists alternate left, right, left. One chain starts with the left fist and the next chain starts with the right fist, and so on.
- **What a chain is.** A run of counters that restarts after 1.2 s without a counter or when Player 1 takes a hit.
- **How.** A small CPU particle burst attached to each hand bone, with no light.

| Value | Placeholder |
| --- | --- |
| Counter slow-mo speed | ×0.4 |
| Slow-mo window after a hit | 1.6 s |
| Hit freeze | 0.03 to 0.06 s, 0.1 s on knockdown strikes |
| Spring-back time | 0.25 s |
| Stagger | Every 3rd hit in a row |
| Spark chain restart | 1.2 s |

## The cigarette taunt

The taunt is a 3 s animation in which Player 1 lights a cigarette, takes one drag, blows the smoke up, then drops and stomps it out. The attackers are slowed so that no attack reaches Player 1 before the animation ends, Player 1 registers his counters by pressing the counter button, and the chain starts as soon as the animation ends. The taunt works as in Draft 5 (Player 1 only, button with a cooldown ring), except for what is written here.

### Timeline

All times are real seconds from the moment the taunt is activated.

| Time | What happens |
| --- | --- |
| 0.0 s | The animation starts and Player 1 cannot act. The countdown pauses. All enemies are stunned and slowed to ×0.4, and each takes a step back of about 1 m. Player 1 heals 10 health. |
| 1.1 s | The cigarette is lit. The stun ends and the attackers of the current wave (up to 3) begin their attacks in slow motion (×0.4). A counter icon shows above each of them, and the counter window opens. |
| 3.0 s | The animation ends. The slow-mo stops, the countdown resumes, and Player 1’s registered counters play as a chain. |
| 3.14 to 4.04 s | The attacks arrive: light attacks at 3.14, 3.49 and 3.84 s, heavy attacks at 3.34, 3.69 and 4.04 s (first, second and third attacker). |
| About 4.2 s | The chain ends. Each counter takes about 0.4 s. |
| 6.1 s | The taunt ability ends. |

### Rules

- **Slow-mo and the step back.** The attackers are slowed to ×0.4 from activation until 3.0 s. After the stun ends they have only 0.76 s of attacker time before the animation ends. A light attack needs 0.6 s to land, so without the step back it would land at 2.6 s, too early. The step back of about 1 m adds about 0.3 s, so the first light attack lands at 3.14 s.
- **Counters by button press.** Each press of the counter button registers one counter, for the first attacker who does not have one yet, in the order the attackers arrive. A press before 1.1 s is ignored. Presses made during the animation are queued and play as the chain from 3.0 s. A press after 3.0 s still counts until that attacker arrives.
- **The window.** Each attacker’s counter window runs from 1.1 s until he arrives, about 2.0 to 2.9 s long, which is 3 to 5 times the normal 0.6 s.
- **No registered counter.** An attacker who arrives with no registered counter hits Player 1 normally.
- **Reckless attackers.** Until 6.1 s, any attack can be countered and chained, including the shoulder charge and the grab.
- **No interruption.** From activation until 6.1 s, attackers’ hits cannot interrupt Player 1’s chain or any of his actions. He still takes the damage, and the combo meter still drops to 0 when he is hit.
- **Countdown.** The countdown is paused from 0.0 to 3.0 s.
- **Cooldown.** The cooldown is 20 s from activation, shortened by the combo meter and by executions.
- **Power-up taunt.** If the taunt was charged by an execution, the leg strike lands on the enemy with the red glow at 3.0 s, when the slow-mo stops. This is an assumption to confirm.
- **Counter slow-mo.** The counter slow-mo is not used inside the taunt chain, so the two do not stack. This is an assumption to confirm.

| Value | Placeholder |
| --- | --- |
| Animation length | 3.0 s |
| Stun | 0.0 to 1.1 s |
| Attacker speed during the taunt | ×0.4 |
| Step back | About 1 m |
| Time per counter in the chain | About 0.4 s |
| Taunt ability length | 6.1 s |

## Taunt animation build sheet for Claude Code

Claude Code builds the whole taunt animation inside Godot 4.8 on Player 1’s Y Bot model, with no outside animator. The person using this document will only look at the result and ask for changes. Player 1 is right-handed: the cigarette is in his right hand, the lighter in his left, and he stomps with his right foot.

### The animation resource

- **Name and length.** An animation called `taunt_cigarette`, 3.0 s long at 30 frames per second, not looping, stored in the animation library of Player 1’s AnimationPlayer.
- **Blending.** It starts and ends in the combat stance, with a blend of about 0.15 s in and out.
- **No root motion.** The character stays in place. The only position change allowed is a small drop of the hips during the stomp.
- **Bone tracks.** Rotation tracks only, on the bones listed below. Claude Code must read the real bone names from the imported Y Bot skeleton (they are likely the Mixamo names, such as `mixamorig:RightArm`) and must not assume them.
- **Bones used.** Head, neck, the three spine bones, both shoulders, upper arms, forearms and hands, both upper legs and lower legs, and the right foot. Finger bones stay loose in the first version.
- **Poses are offsets.** Each pose is a set of rotations relative to the combat stance, kept in the data file as the pose sheet, so the animation can be regenerated when a number changes.
- **Movement.** Smooth ease-in and ease-out between poses. The stomp (2.65 to 2.8 s) snaps in fast so it lands with weight.

### Pose sheet (angles are guides, to be adjusted by eye)

| Time | Pose | Head | Torso | Right arm and hand | Left arm and hand | Legs |
| --- | --- | --- | --- | --- | --- | --- |
| 0.0 s | Combat stance | Level | As the idle stance | Guard up | Guard up | Combat stance |
| 0.5 s | Cigarette in mouth | Tilts down about 10° | Leans back about 5° | Hand at the lips, upper arm forward-up about 70°, elbow bent about 120°, fingers pinched | Drops to the side | Weight shifts slightly |
| 1.1 s | Lit (stun ends) | Forward and down about 15° | Hunches forward about 5° | Stays at the lips | Raised in front of the face, elbow bent about 100°, flame about 20 cm from the lips | Still |
| 1.8 s | Drag | Turns toward the camera as far as the neck allows (about 60°), chin level | Chest out, spine bends back about 8°, upper body helps the head turn by about 15° | Hand at the lips | Drops to the side | Feet a little wider |
| 2.5 s | Smoke up | Still toward the camera, tilts back about 30°, chin up | Arches back about 10° | Lowers away from the face. The cigarette is released here. | Hand on the hip | Relaxed |
| 2.65 s | Foot lift | Looks down | Leans forward about 5° | Out slightly for balance | Out slightly for balance | Right knee lifts about 45°, left foot stays planted |
| 2.8 s | Stomp | Looks down at the foot | Leans forward about 8° | As above | As above | Right foot plants and twists about 20° |
| 3.0 s | Settle | Level | Back to the stance | Guard up | Guard up | Combat stance |

The head turns toward the camera, which sits behind Player 1, so this reads as a smug glance back over his shoulder. Which shoulder (right, on the cigarette side) and whether the camera nudges around to show his face are assumptions to confirm during the preview.

### Props, effects and markers

- **Cigarette.** A small white cylinder with an orange tip, about 8 cm long, attached to the right hand bone through a bone attachment. At 2.5 s it detaches, falls to the floor, and is replaced by a small ember after the stomp at 2.8 s. The ember fades in about 2 s.
- **Lighter.** A small box attached to the left hand bone, with a flame puff from 0.9 s to 1.3 s.
- **Smoke.** A small CPU particle puff from a socket at the mouth between 1.8 s and 2.5 s.
- **Markers.** Method call tracks in the animation call named functions on the player at 1.1 s (stun ends), 2.5 s (cigarette drops) and 2.8 s (stomp lands).
- **Sounds (placeholders, silent if missing).** A lighter click at 0.9 s, an inhale at 1.2 s, an exhale at 1.8 s, the `taunt_laugh` cue at 2.5 s, and a stomp at 2.8 s.

### Preview scene

Claude Code also makes a scene called `taunt_preview` that runs with F6. It shows the Y Bot on a plain floor with a camera behind him, and it plays the animation with these keys: Space plays and pauses, the left and right arrows step one frame, R restarts, and Tab switches between a behind camera and a side camera. The current time and the marker names are shown on screen. The person using this document checks the poses there and gives feedback in plain words (for example, “the arm is too high at the lighter”), and Claude Code changes the numbers in the pose sheet.

### Fallback

If a part still looks stiff after a couple of passes, Claude Code replaces that part with a Mixamo clip and keeps the rest.

## Healing after taunts and executions

Player 1 recovers 10 health each time he activates the taunt and 25 each time an execution succeeds, in addition to the 15 from each finisher. Health never goes above 800.

- **Taunt.** 10 health at the moment of activation, even if the taunt does nothing else.
- **Execution.** 25 health when the execution succeeds. A missed window gives nothing.
- **Finisher.** Unchanged at 15.
- **How.** The heal is instant, with a small flash on the health bar. The combo meter is not affected.

The executions get a bigger heal because they are harder: the window is only 3 to 4 s and the button has to be pressed in time. In the simulation the heal replaces about a fifth to a quarter of the damage Player 1 takes (140 to 180 health per fight against 520 to 950 damage taken).

| Heal per taunt / per execution | Health healed per fight | 30% counter success | 40% | 50% | 60% |
| --- | --- | --- | --- | --- | --- |
| None | 0 | 23 / 29 | 45 / 56 | 71 / 81 | 89 / 97 |
| 5 / 15 | 70 to 100 | 29 / 40 | 52 / 65 | 76 / 89 | 89 / 97 |
| **10 / 25 (chosen)** | **140 to 180** | **32 / 49** | **59 / 73** | **75 / 93** | **88 / 98** |
| 15 / 30 | 200 to 250 | 37 / 58 | 65 / 86 | 77 / 97 | 90 / 100 |
| 25 / 50 | 375 to 410 | 44 / 73 | 65 / 91 | 83 / 99 | 86 / 99 |
| 40 / 80 | 450 to 620 | 51 / 84 | 65 / 97 | 77 / 99 | 88 / 100 |

Each cell is the share of fights Player 1 wins within the 180 s countdown, then with unlimited time. The simulated player taunts every time the taunt is ready (about 10 times per fight) and executes 70% of finishers. Real players will taunt less, so the real healing will be lower. Anything above 15 / 30 makes low-skill play too safe.

## Personality meter fix

In the Draft 6 test, the meter went straight from Civilian to Cracked at the snap and never showed Bad Civilian. The cause was the numbers: Bad Civilian started at 20 points, and a normal player collects only about 12 points before the snap. Draft 7 lowers that threshold and links the meter to the driver’s rage, so every ride passes through Bad Civilian. All other meter rules from Draft 6 stay as written.

| Level | Meter range | How Player 1 gets there |
| --- | --- | --- |
| Civilian | 0 to 9 | Start of the game |
| Bad Civilian | 10 to 39 | 10 points from rude choices, or the driver’s rage reaching 70 |
| Cracked Civilian | 40 to 59 | The driver snaps and the fight starts |
| Dangerous | 60 to 79 | The first execution |
| Criminal | 80 to 100 | The finisher on the last driver, or the countdown reaching 0 |

- **Points before the snap.** Unchanged: calm reply −1, snappy reply +4, offering cigarettes to the driver −1, “FOR YOU” only +2, forced stop +3. The meter never goes below 0 and is capped at 39 until the snap.
- **The rage link.** The first time the driver’s rage reaches or passes 70, the meter is raised to at least 10 if it is lower. The driver always passes through 70 before he reaches 100, so the meter always gets to Bad Civilian before the snap, unless the fifth stop forces the snap while rage is still below 70.
- **The banner.** The level-change banner shows when Bad Civilian is reached, whichever way it happens.
- **At the snap.** The meter becomes 40 plus half of the points collected before the snap, rounded down. Because the rage link counts as 10 points, the lowest starting value for the fight is now 45 instead of 40.
- **After the snap.** Unchanged: each execution adds 4 (the first one jumps to at least 60, and executions cap at 79), the last finisher sets 100, the countdown reaching 0 sets Criminal for now, and a defeat leaves the meter as it is and ends the game.

### How many rides reach Bad Civilian

This is the share of simulated rides (20,000 per player type) that reach Bad Civilian by points alone, before the rage link.

| Player type | Average points before the snap | At 20 points (Draft 6) | At 10 points (Draft 7) |
| --- | --- | --- | --- |
| Calm (10% rude choices) | 1 | 0% | 0% |
| Mixed (50% rude choices) | 12 | 13% | 66% |
| Rude (90% rude choices) | 28 | 97% | 100% |

With the rage link, a calm player also reaches Bad Civilian when the driver gets angry enough.

### Worked examples

| Player type | Before the snap | At the snap | After executions 1 to 5 | Last finisher |
| --- | --- | --- | --- | --- |
| Always calm | 0, raised to 10 at rage 70 (Bad Civilian) | 45 | 60, 64, 68, 72, 76 | 100 |
| Typical mix | 14 (Bad Civilian) | 47 | 60, 64, 68, 72, 76 | 100 |
| Always rude | 36 (Bad Civilian) | 58 | 63, 67, 71, 75, 79 | 100 |

### Test to run

On a test ride, choose the snappy reply three times. That is 12 points, so the meter must show Bad Civilian. Then on a second ride, choose only calm replies and let the driver’s rage reach 70. The meter must also show Bad Civilian. If either test fails, it is a bug.

## Balance numbers

With all the Draft 7 changes, a Player 1 who counters correctly half the time wins 93% of fights with unlimited time (79% in Draft 6), and 75% within the 180 s countdown. Fights end with a median of about 150 to 160 s. Every number is a placeholder, and the simulation is only a guide until the combat tests.

Each cell is the share of simulated fights Player 1 wins, within the 180 s countdown, then with unlimited time. Each setting is 300 simulated fights, so the margin is about 3 points. “Counter success” is how often Player 1 counters or blocks correctly.

### Draft 7 changes, added one at a time

| Setting | 30% counter success | 40% | 50% | 60% |
| --- | --- | --- | --- | --- |
| Draft 6 as written | 12 / 13 | 34 / 45 | 64 / 79 | 81 / 95 |
| Plus the shorter taunt (1.1 s stun) | 9 / 9 | 35 / 41 | 64 / 77 | 86 / 93 |
| Plus the hit lock | 12 / 23 | 28 / 51 | 49 / 83 | 69 / 95 |
| Plus the combo meter (+5% per hit, up to 2×) | 11 / 23 | 31 / 59 | 49 / 85 | 70 / 97 |
| Plus the 3 s animation, counters by button press (90% registered), countdown paused, executions with their refund | 23 / 29 | 45 / 56 | 71 / 81 | 89 / 97 |
| **Plus healing (10 per taunt, 25 per execution)** | **32 / 49** | **59 / 73** | **75 / 93** | **88 / 98** |

Player 1 is defeated in 51%, 27%, 7% and 2% of fights at 30%, 40%, 50% and 60% counter success.

### Taunt variants tested (before executions were added to the simulation)

| Variant | 30% counter success | 40% | 50% | 60% |
| --- | --- | --- | --- | --- |
| Countdown paused, 90% of taunt counters registered | 21 / 27 | 45 / 57 | 73 / 87 | 91 / 96 |
| Countdown paused, 70% registered | 17 / 22 | 40 / 49 | 64 / 79 | 84 / 95 |
| Countdown slowed to ×0.4, 90% registered | 18 / 27 | 36 / 57 | 62 / 87 | 81 / 96 |

The countdown is paused during the taunt animation because it is clearly better for Player 1 than slowing it: a 3 s taunt would otherwise cost about 3 s of countdown each time, about 27 s over a fight with 9 taunts.

### What the simulation does not include

- The hit freeze, camera shake, body reactions, fist sparks and enemy spacing, which affect feel and not balance.
- A Player 1 chain being broken by another attacker’s hit, which would make fights harder. The taunt’s no-interruption rule, which makes them easier, is also not simulated.
- The counter slow-mo, which adds 3 to 6 s of real time per fight but costs no countdown time.
- The real length of the combo meter. The simulated Player 1 hits slower than a real one, so the real taunt recharge boost will be larger.
- Assumptions made in the simulation: a dash against the shoulder charge or the grab succeeds as often as a counter, 70% of finishers are executed, and the simulated player taunts whenever the taunt is ready.

## Endings, out of scope and assumptions to confirm

The fight endings are unchanged from Draft 6: the finisher on the last driver ends the fight and sets the meter to Criminal, the countdown reaching 00:00 ends the fight and also sets Criminal for now (to be settled in a later draft), and a defeat of Player 1 ends the game with the meter left as it is. What follows a won fight (a victory moment, the countdown stopping, the police) is still not decided.

### Out of scope for Draft 7

- The lock-on system, which the red glow prepares for.
- Environment and pick-up objects in the fight.
- More driver attack variety, including an attack for the Normal build.
- Everything after the fight: a new auto, the victim card, arrest and escape, “cops are looking for you”.
- Proper audio, and more bystander kinds.
- Gameplay effects of the personality meter.
- Tuning the 180 s countdown. It stays a placeholder until the combat tests.
- Rebalancing rage and tokens, and the real task list.
- Missions 2 to 5 and the other characters.

### Assumptions to confirm

These are my assumptions, not decisions.

1. The head turns toward the camera over Player 1’s right shoulder, up to about 60°. The camera may nudge around slightly to show his face. Both are checked in the preview scene.
2. The taunt’s 20 s cooldown starts at activation.
3. If the taunt was charged by an execution, the leg strike lands on the red-glow enemy at 3.0 s.
4. The counter slow-mo is not used inside the taunt chain.
5. The combo meter counts strikes, counters and chained counter-strikes only, and shows as a number beside the taunt button.
6. The taunt ability lasts until 6.1 s. Hits during that time do not interrupt Player 1 but still deal damage and still reset the combo meter.
7. During the taunt, all enemies are stunned and slowed, but only the current wave’s attackers (up to 3) attack at 1.1 s.
8. The rage link means the lowest value at the snap is 45.
9. The spacing distances, the hit freeze times and the size of the camera shake are placeholders.
10. The hit lock also applies to hostile NPCs and heavy attacks, and an attack whose warning is already showing continues.
11. The taunt’s 10 health is given at activation, and the execution’s 25 health on success.
12. The `taunt_laugh` cue plays at 2.5 s.
13. Godot 4.8 features and node names are checked in the installed editor, because this document was written without its documentation.

## Build milestones, worked examples and test checklist

Claude Code builds Draft 7 in this order. After each step it runs the matching test scene (F6) and tells the person in plain language what to look at, so the tests can be run one by one.

1. **Taunt animation.** The `taunt_cigarette` animation, its props and markers, and the `taunt_preview` scene. The person checks the poses before anything else is built on top.
2. **Taunt in the fight.** The attackers’ slow-mo and step back, the counters registered by button press with the wide window, the countdown pause, the no-interruption rule, the 10 health, and the power-up leg strike timing.
3. **Spacing and hit lock.** The two rings, the minimum gap, and the lock on the enemy being hit.
4. **Combo meter and healing.** The combo meter, the taunt recharge speed, and the 25 health from an execution.
5. **Counter slow-mo and fist sparks.**
6. **Hit weight and body reactions.** Hit freeze, camera shake, springy bones and the stagger.
7. **Personality meter fix.** The new levels and the rage link.
8. **Mobile check.** The Android Emulator with the full cast on screen.

### Worked examples

| Situation | What happens |
| --- | --- |
| A taunt, all counters pressed | Player 1 activates the taunt: +10 health, the countdown pauses. The cigarette is lit at 1.1 s. Player 1 presses the counter button at 1.5 s, 2.2 s and 2.8 s, which registers three counters. The animation ends at 3.0 s and the chain starts. The counter-strikes land at 3.14, 3.49 and 3.84 s (light attackers), and the chain is over by about 4.2 s. |
| A taunt, one press missed | The same taunt, but the third press never comes. The third attacker arrives at 3.84 s with no registered counter and hits Player 1 for his normal damage. Player 1’s chain is not interrupted, but the combo meter drops to 0. |
| The hit lock | Player 1 hits driver B at 10.0, 10.8 and 11.6 s. B cannot start an attack. At 13.2 s, 1.6 s after the last hit, B may attack again. Driver C’s attack can interrupt Player 1’s chain at any time. |
| The combo meter | Player 1 chains 12 hits. The taunt recharges at 1.6×, so the 20 s cooldown takes about 12.5 s. Then Player 1 takes a hit and the meter drops to 0. |
| The counter slow-mo | Player 1 is hitting driver B and presses the counter button when driver C attacks. The dash to C takes 0.625 s instead of 0.25 s, and everything slows. When the hit lands, speed returns to normal. |
| Healing | Player 1 has 600 health and uses the taunt: 610. A later execution succeeds: 635. |
| The personality meter | A calm player’s rage reaches 70, so the meter rises to 10 and the Bad Civilian banner shows. At the snap it becomes 45 (Cracked). |

### Test checklist

- [ ] The `taunt_preview` scene plays the 3.0 s animation, and Space, the arrow keys, R and Tab work.
- [ ] Each pose matches the pose sheet at 0.5, 1.1, 1.8, 2.5, 2.65, 2.8 and 3.0 s, and the head turns toward the camera.
- [ ] The markers fire at 1.1 s, 2.5 s and 2.8 s. The cigarette detaches at 2.5 s, and the ember shows after the stomp.
- [ ] In the fight, the attackers are stunned and slowed, and each steps back about 1 m.
- [ ] No attack reaches Player 1 before 3.0 s. The first light attack lands at about 3.14 s.
- [ ] A counter press before 1.1 s is ignored. Presses between 1.1 s and 3.0 s are queued and play as the chain.
- [ ] An attacker with no registered counter hits Player 1, and Player 1’s chain is not interrupted until 6.1 s.
- [ ] The countdown is paused from 0.0 to 3.0 s.
- [ ] The taunt gives 10 health, and an execution gives 25. Health never goes above 800.
- [ ] Enemies keep at least 2 m apart, with up to 3 attackers on the inner ring.
- [ ] The enemy being hit does not start a new attack, and the lock lifts after 1.6 s without a hit.
- [ ] The combo meter rises with hits, drops to 0 when Player 1 is hit, and speeds up the taunt cooldown.
- [ ] The counter slow-mo runs at ×0.4 only when switching target, and ends when the hit lands.
- [ ] A spark appears at the striking fist on every counter, alternating left and right, and one chain starts left and the next starts right.
- [ ] Hits have a short freeze and a camera shake, bodies snap and spring back, and every third hit staggers.
- [ ] The personality meter shows Bad Civilian after three snappy replies, and also when the driver’s rage reaches 70.
- [ ] The game stays smooth in the Android Emulator with all characters on screen.
