# THE LAST RIDE: Draft 3 Game Design Document

Dec 17, 2026 · @Hiru

## Overview and what Draft 3 changes

Draft 3 rebuilds the fight. Player 1 now fights in the freeflow style, and one angry driver becomes six: after Player 1’s first landed strike the driver phones for help and five more auto drivers join. Everything before the fight is unchanged from Draft 2.

**The game.** THE LAST RIDE is a third-person 3D action/adventure for Android and iOS, built in Godot 4. The player is a passenger in a Bengaluru black-and-yellow auto-rickshaw with a grumpy, increasingly irritable driver. The journey is the setup; the confrontation is the payoff. The tone is parody and comedy, but combat should feel serious and weighty.

**Terminology.** The playable character used so far is called **Player 1**. The six drivers are called **Driver A** to **Driver F**. Driver A is the original driver; B to F arrive in five more autos.

**What stays from Draft 2.** The road, the five shops, rage and tokens, STOP, the five conversations, the snap, and all Draft 2 audio. The snap still ends with the auto stopping and the fight starting. The Draft 2 restore point still describes the build before this draft.

| Area | Draft 2 | Draft 3 |
| --- | --- | --- |
| Fight style | Attack, Block, Dodge, one on one | Freeflow combat, Player 1 against six drivers |
| Defence | Block (hold) | Counter replaces Block |
| Police countdown | 60 seconds | 180 seconds, starting when the fight begins |
| Opponents | The driver | Drivers A to F, two attacking at a time |
| Health display | Bars for both fighters | One bar for Player 1; no bars for the drivers |
| Camera | Free third-person action camera | Automatic Arkham-style camera, with optional manual turning |
| Characters | Not specified | Jointed humanoids with hands and legs |
| Audio | Conversation cues, comic scream | Plus fight cues, the phone call and the arriving autos |
| Fight endings | All three lead to police | Player 1 defeated or time up leads to police; all six down is decided later |

Every number is a Draft 3 test value and will change in later drafts.

## Rules for Claude Code and technical setup

**Tools.** Godot 4 Standard, GDScript only (no C#), Mobile renderer. Windows laptop with 16 GB RAM and a GTX 1650. Project folder: `C:\GameDevelopment\THE_LAST_RIDE`. Daily testing happens in the Godot Windows preview (F5 runs the project, F6 runs the current scene). The Android Emulator is for occasional checks only, because it is heavy on 16 GB. There is no physical Android phone. iOS testing needs a Mac with Xcode and comes later.

**The developer is a complete beginner.** Explain every step in simple language and give exact steps to test each milestone.

**Working rules.**

1. Inspect the existing Godot project, including the Draft 2 build, before changing anything. Draft 2 is the restore point, so do not break it: build the new fight in separate scenes and scripts.
2. Build in small, testable steps, in the milestone order at the end of this document. Do not build the whole fight at once.
3. Do not overwrite or delete working files without explaining why.
4. Keep every Draft 3 combat number in one data file, not buried in scripts: Player 1 health, strike and counter damage, enemy damage and attack rhythm, the counter window, the knockdown strike counts, down and get-up times, the replacement delay, the heal per knockout, the finisher length and the countdown. The values are listed in Health, damage and the balance numbers.
5. Keep systems modular (drivers, strike counts, knockdowns, finisher, camera, audio) so later characters and abilities can be added.
6. Use placeholder art, but every character must be a jointed humanoid with hands and legs (see Characters and models).
7. Design for touch controls and mobile performance, with keyboard equivalents for testing on Windows.
8. Add debug keys that: spawn the five extra drivers at once, set Player 1’s health, set a chosen driver to one strike from a knockdown, skip to a driver’s finisher stage, and slow the game down.
9. Audio files live in the `audio` folder under the file names in the audio table. If a file is missing, the game must still run silently and print a warning.
10. Keep a `DEVELOPMENT_LOG.md` with changes, completed features, known issues and next steps.
11. Stay inside Draft 3 scope. If something is missing, ask; do not invent features.

## Characters and models

Every fighter is a jointed humanoid with visible hands and legs, so punches, kicks, rolls, knockdowns and the finisher read as real body movement. Placeholder models may be blocky, but the limbs must be separate, have joints, and animate.

**Player 1.** The playable character, fighting in the freeflow style. Placeholder everyday outfit; the final look is not decided.

**Drivers A to F.** Bengaluru auto drivers in shirt, trousers and sandals, with an optional towel. All six share one model, one skeleton and one animation set. All six wear a **khaki shirt** and are told apart by **trouser colour** (designer change, Milestone 7). Driver A is the original driver. Drivers B to F arrive in five more autos.

| Body part | Requirement | Why it matters |
| --- | --- | --- |
| Head and neck | Turns toward the target | Shows who a driver is about to attack |
| Torso and hips | Spine twist | Gives punches and kicks their weight |
| Arms | Upper arm, forearm and elbow | Swings and blocks read clearly |
| Hands | Visible, with a closed-fist shape; the call animation needs a hand that holds a phone | Punches and the phone call |
| Legs | Thigh, shin and knee | Kicks, the lunge, the roll and the knockdown fall |
| Feet | Visible; drivers wear sandals | Planting, kicking and getting up |

**Animations needed.**

| Animation | Who | Used for |
| --- | --- | --- |
| Idle and circling walk | Drivers | Waiting for a free attack slot |
| Run and lunge | Player 1 | Closing the distance to a target |
| Punch and kick strikes, several variations | Player 1 | The strike chain |
| Counter: block and retaliate | Player 1 | A successful counter |
| Dodge roll | Player 1 | The Dodge button |
| Light and heavy hit reactions | All | Taking a strike or a landed attack |
| Attack wind-up, then strike | Drivers | The warning that shows a counter icon |
| Lunge back | Driver A | His reply to Player 1’s first strike |
| Phone call | Driver A | The call that brings the other drivers |
| Wobble | Drivers | One strike from a knockdown |
| Knockdown fall, lying, getting up | Drivers | Each knockdown |
| Finisher, and the matching reaction | Player 1, drivers | The finisher move |
| Stunned | Drivers | While a finisher plays |
| Defeated | Player 1 | Health reaches zero |

**Performance.** One shared driver model and one animation set for all six drivers. The five extra autos are static props once they stop. Keep every character light, and check the frame rate with all six drivers on screen in the Android Emulator.

## The fight sequence

The fight begins where the snap ends and grows from one driver to six as soon as Player 1 lands his first strike.

1. The auto stops, both characters exit, and the automatic fight camera takes over. The visible **180-second countdown** starts at this moment, never earlier. Only Driver A is present.
2. Player 1 lands his first strike, including a counter. It counts as the first strike on Driver A.
3. Driver A lunges back at Player 1. This is a normal attack with a counter warning icon.
4. Driver A takes out a phone and makes a call, about 2 seconds long. He cannot be hurt while calling, the call always completes, and the `phone_call` sound plays.
5. The five extra autos screech in from both directions over about 1 second, with the `autos_arrive` sound. Each stops about 15 to 20 m from the fight and becomes a static prop.
6. Drivers B to F get out and run into the fight. About 3 seconds after the call starts, all six are in play.
7. From then on, two drivers attack at a time and the rest circle (see Knockdowns, strike counts and the finisher).

| Situation | What happens |
| --- | --- |
| Player 1 never attacks | After about 3 seconds without a strike, Driver A attacks Player 1. No call and no reinforcements. Counters are possible. Player 1 is defeated in about 100 s with no counters, the police arrive, and the game ends for now. |
| Player 1 attacks, then stops | The call and the reinforcements happen once and stay. |
| Player 1 is defeated | The police arrive and the game ends for now. |
| The 180 s countdown ends | The police arrive and the mission ends. |
| All six drivers are permanently down (“Drivers left: 0”) | The countdown stops, and after a short pause the police arrive and the mission ends. (Designer decision, Milestone 7.) |

Apart from Player 1 being defeated or “Drivers left” reaching 0, the police never appear before the countdown reaches 00:00, and there is no random or early arrival.

## Freeflow controls and the camera

Player 1 fights in the freeflow style: one attack button plus the stick, automatic targeting, and timed counters. The screen is designed for a phone held sideways, with keyboard equivalents for testing on Windows.

| Control | What it does |
| --- | --- |
| Left stick | Moves Player 1, and chooses the target by direction |
| Attack (tap) | While pushing the stick toward a driver, Player 1 lunges to him from a distance (placeholder range about 5 m) and strikes. Tapping again chains the strikes. |
| Counter | Replaces Block. When a driver is about to strike, a warning icon flashes above his head for **0.6 seconds**. Pressing Counter in that window blocks the hit and retaliates. Pressing it with no icon showing does nothing. |
| Dodge | A quick roll away from the nearest driver |
| Finisher | No separate button: tapping Attack toward a finisher-ready driver plays the finisher |

**Counters count as strikes** on the attacker, in the same way as a normal strike.

**No combo counter.** There is no on-screen combo number. Knockdowns use each driver’s own strike count.

**Camera.** An automatic third-person camera in the style of the Batman Arkham fights.

| Behaviour | Value |
| --- | --- |
| Position | Close behind Player 1, slightly above and to one side |
| Framing | Keeps Player 1 and the nearby drivers in view; the focus point sits between Player 1 and the current target |
| Crowds | Pulls back smoothly as more drivers surround Player 1 |
| Moves | Swings smoothly as Player 1 moves; pushes in briefly on counters and takedowns |
| Off-screen attackers | A warning icon appears at the screen edge so a hit from behind never surprises the player |
| Manual turn | Dragging the right side of the screen turns the camera; it re-centres about 2 seconds after the touch ends |

The camera distances and speeds are placeholders for the data file.

## Knockdowns, strike counts and the finisher

Each driver needs five knockdowns before he is out for good, and each knockdown needs fewer strikes than the last.

| Knockdown | Strikes needed | Total strikes so far | Driver’s health left |
| --- | --- | --- | --- |
| 1st | 6 | 6 | about 68% |
| 2nd | 5 | 11 | about 42% |
| 3rd | 4 | 15 | about 21% |
| 4th | 3 | 18 | about 5% |
| 5th (the finisher) | 1 finisher move | 19 | 0%, out for good |

This applies to all six drivers: 19 strikes per driver and 114 to clear all six.

**Strike counts belong to each driver and never reset.** Each driver has his own count toward his next knockdown. It is kept when another driver interrupts Player 1, when Player 1 is hit, and over time. When a driver is knocked down, his count starts again at zero for the next, shorter requirement.

**Example.** Player 1 strikes Driver A five times (5 of 6). Driver B attacks and Player 1 counters him (B is at 1 of 6). Player 1 returns to Driver A and lands one more strike: A is knocked down (his 1st). A’s next count needs 5, and B’s 1 of 6 is still kept.

**Two attackers at a time.** Two standing drivers attack and the rest circle Player 1. When an attacker is knocked down or put out, a circling driver takes his place about 1 second later, so two are attacking again, as long as enough drivers are standing.

**Knocked down.**

- A knocked-down driver lies on the ground for **4 seconds**, then takes **1 second** to get up. He cannot attack or be hit during that time.
- When only **one driver is left** alive, the 4 seconds drops to **2 seconds**, and Player 1 **can hit him on the ground**. Those strikes count toward his next knockdown. If one completes the count, he is knocked down again and the timer restarts; if it is the finisher, he is out.
- After getting up, a driver goes back to circling and waits for a free attacker slot.

**Cues instead of health bars.**

- Drivers slump and limp more as they pass each knockdown.
- A driver **one strike from a knockdown** wobbles visibly.
- After his 4th knockdown, when he gets up, a **finisher-ready icon** shows above his head.
- A “Drivers left” counter shows how many drivers are still in the fight.

**The finisher.** When Player 1 taps Attack toward a finisher-ready driver, he plays one stylised move lasting **2 seconds**. The other drivers are stunned for that time and then resume attacking, and Player 1 cannot be hurt while it plays. The driver is out for good, and Player 1 regains 15 health. The move plays automatically, with no timing needed from the player.

## Health, damage and the balance numbers

All values below go in the one data file and are starting points to tune by playtesting.

| Setting | Value |
| --- | --- |
| Player 1 health | 400 (about 40 hits taken) |
| Damage per Player 1 strike | 10 (a driver has 19 strikes, so 190 internal) |
| Damage per enemy hit on Player 1 | 10 |
| Enemy attack rhythm | each attacker about every 2.5 s (random 0.7 to 1.3 times) |
| Health regained per driver put out | +15 |
| Counter window | 0.6 s |
| Time on the ground | 4 s (2 s when one driver is left) |
| Get-up time | 1 s |
| Replacement joins after | about 1 s |
| Finisher length | 2.0 s |
| Countdown | 180 s |
| Attackers at once | 2 |

**Simulated results** (Player 1 at 400 health, strike counts never reset, 2.0 s finisher):

| Counter success | Chance of winning | Time to clear all six |
| --- | --- | --- |
| 30% | 66% | about 160 s |
| 40% | 99% | about 151 s |
| 50% | 100% | about 143 s |
| 60% | 100% | about 135 s |

So a player who counters well enough finishes before 180 s. Weaker players may run out of health or time, which ends in the police arriving.

**Passive player.** If Player 1 never attacks, one driver hits him about every 2.5 s for 10, so 400 health lasts about 100 seconds.

**Simulation assumptions.** Player 1 lands about 0.7 strikes per second, and about 25% of enemy attacks are interrupted. These are guesses, so test them.

**Tuning knobs.** If the fight is too hard, raise Player 1 health, raise the heal per driver, or lengthen the counter window. If too easy, do the opposite or shorten the enemy attack gap.

## Audio cues for the fight

All audio files go in the `audio` folder. The Draft 2 cues (`convo_start`, `driver_mumble`, `choice_tick`, `reply_calm`, `reply_snappy`, `reply_timeout`, `snap_scream`, `engine_rev`, `brake_screech`, `door_slam`) stay unchanged.

| File name | Plays when |
| --- | --- |
| `fight_start` | The snap ends and the 180 s countdown begins |
| `lunge_whoosh` | Player 1 lunges at a driver, or Driver A lunges back |
| `strike_light` | A normal strike lands |
| `strike_heavy` | The strike that completes a knockdown lands |
| `strike_miss` | A strike hits nothing |
| `counter_warning` | The counter icon appears above an attacker |
| `counter_success` | Player 1 counters in time |
| `dodge_roll` | Player 1 dodge rolls |
| `player_hit` | Player 1 is hit |
| `wobble_cue` | A driver is one strike from a knockdown |
| `knockdown` | A driver hits the ground |
| `getup` | A driver gets up |
| `phone_call` | Driver A makes the call (ringing and dialling) |
| `autos_arrive` | The five autos screech in |
| `driver_bark` | Short shouts from attacking drivers |
| `finisher_ready` | A driver becomes finisher-ready |
| `finisher` | The finisher move plays |
| `drivers_stunned` | The other drivers are stunned during the finisher |
| `driver_out` | A driver is put out for good |
| `player_low_health` | A heartbeat loop when Player 1 is below 25% health |
| `timer_warning` | A tick in the last 10 seconds |
| `police_siren` | The countdown reaches 00:00, or Player 1 is defeated |

**Rules.**

- Everything plays on an effects sound channel so volume can be set in one place.
- Only the two active attackers make attack sounds at once, to keep the fight clear.
- A missing audio file must never crash the game; it is skipped quietly and logged.
- Short cues are mono `.wav` or `.ogg`; loops (`player_low_health`) are `.ogg`.
- Placeholder sounds are fine for the first test.

## HUD during the fight

| Element | Where | Notes |
| --- | --- | --- |
| Player 1 health bar | Top left | The only health bar. Drivers have none. |
| 180 s countdown | Top centre | Starts when the fight begins, counts down to 00:00 |
| “Drivers left: N” | Top right | Counts drivers not yet out for good |
| Counter warning icon | Above the attacker | Shows for the 0.6 s counter window; an edge-of-screen icon shows for attackers off screen |
| Finisher-ready icon | Above the driver | Shows after his 4th knockdown and get-up |
| Knockdown circle | Above each driver | A small circle showing his stage: **red** while working toward knockdown 1 (6 strikes), **orange** toward 2, **yellow** toward 3, **blue** toward 4, then **glowing, blinking green** when finisher-ready. Hidden once he is out. The finisher-ready icon stays as well. (Designer change, Milestone 7.) |
| Call bubble | Beside Driver A | A comic-style speech bubble reading “naninina” pops out for the 2 s phone call, then disappears. (Designer change, Milestone 7.) |
| Attack, Counter and Dodge buttons | Right side | Placeholder layout |
| Left stick | Left side | Movement |
| End screen | Full screen | Shown when the police arrive |

## Fight endings, out of scope and assumptions to confirm

**Endings in Draft 3.**

- Player 1 is defeated: the police arrive and the game ends (for now).
- The countdown reaches 00:00: the police arrive and the mission ends.
- All six drivers put out (“Drivers left: 0”): the countdown stops, and after a short pause the police arrive and the mission ends. The end screen shows how much time was left.

**Out of scope for Draft 3.** Pick-up weapons, grab and throw, environmental fight moves, the victim card, the new auto, arrest and escape, rebalancing rage and tokens, real tasks and the skipped-stop-zone rule, other characters and abilities, and any non-combat changes.

**Assumptions, confirmed by the designer.** All confirmed as written, except the call and arrival timing (changed to 2 s and 1 s) and the combo counter (removed):

- “2 seconds instead of 4” means the time on the ground; the 1 s get-up animation stays.
- The finisher plays automatically, with no timing needed.
- If Player 1 never attacks, Driver A attacks after about 3 seconds.
- The call lasts about 2 s and the autos arrive over about 1 s, so all six are in play about 3 s after the call starts.
- The five autos stop 15 to 20 m away as static props.
- Pressing Counter with no icon showing does nothing and has no penalty.
- The lunge range is about 5 m.
- There is no combo counter on screen.
- Player 1’s first strike, including a counter, triggers the call.
- The camera and dodge numbers are placeholders.

## Build milestones, worked examples and test checklist

**Build order.** Test each step in the Windows preview before starting the next.

1. The models with hands and legs, and placeholder animations.
2. Freeflow combat against a single driver: lunge, strike chain, counter with the 0.6 s icon, dodge roll, automatic camera.
3. Per-driver strike counts, knockdowns, get-up and the wobble cue.
4. The finisher with the stun.
5. Player 1 health, the passive case, and defeat leading to the police and game over.
6. The first-strike trigger, the lunge back, the phone call, five autos, reinforcements, the two-attacker rule, replacements and “Drivers left”.
7. The 180 s countdown and the police end screen.
8. Audio wiring.
9. An Android Emulator performance run with six drivers and five autos.

**Worked examples.**

| Moment | Driver A | Driver B |
| --- | --- | --- |
| Player 1 has struck A five times | 5 of 6 | 0 of 6 |
| B attacks and Player 1 counters | 5 of 6 | 1 of 6 |
| Player 1 strikes A once | 6 of 6, knocked down | 1 of 6 |
| A gets up and is struck again | 1 of 5 | 1 of 6 |

- **Stage schedule:** 6, 5, 4, 3 strikes, then a finisher, which is 19 strikes per driver and 114 for all six.
- **Down time:** 4 s on the ground and 1 s to get up; with one driver left, 2 s on the ground.
- **Passive player:** about 100 s to be defeated.
- **Stun check:** during the 2 s finisher, the other drivers do not attack, then they resume.

**Test checklist.**

- [ ] Player 1 and Drivers A to F show heads, arms, hands, legs and feet.
- [ ] A first strike makes Driver A lunge back and call.
- [ ] Driver A cannot be hurt during the call.
- [ ] Five autos arrive and all six drivers are in play about 3 s after the call starts.
- [ ] Only two drivers attack at a time.
- [ ] The counter icon gives a 0.6 s window and a counter counts as a strike.
- [ ] Strike counts persist when another driver interrupts.
- [ ] A knocked-down driver stays down 4 s, gets up in 1 s, and a replacement joins.
- [ ] With one driver left, he is down 2 s and can be hit on the ground.
- [ ] The finisher stuns the others for its duration.
- [ ] Only Player 1 has a health bar; “Drivers left” is correct.
- [ ] The countdown starts at 180 s and the police arrive at 00:00.
- [ ] A passive Player 1 is defeated and the game ends.
- [ ] Every audio cue plays, and a missing file does not crash the game.
- [ ] The Android Emulator run stays smooth with six drivers and five autos.
