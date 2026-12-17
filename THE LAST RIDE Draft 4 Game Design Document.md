# THE LAST RIDE: Draft 4 GDD (Combat)

Dec 17, 2026 · @Hiru

## Overview

**Designer decisions at the start of Draft 4.** Kept from Draft 3: khaki shirts with a different trouser colour per driver, the 2 s call and 1 s arrival, police as soon as "Drivers left" reaches 0, and the knockdown-stage circle over each driver. Every assumption at the end of this document, and the parking rule, are confirmed.

Draft 4 rebuilds the combat so Player 1 and the drivers fight each other as equals: three drivers attack at once, drivers can block and counter, Player 1 dashes and chains dodges, and the drivers come in three body types. Everything outside the fight is unchanged from Draft 3 (road, rage, tokens, conversations, the snap). Draft 3 is kept as its own restore point and is not edited.

**Terms.** Player 1 is the playable character. Drivers A to F are the six enemies; A is the original auto driver and is always the Fat build.

**What changes from Draft 3**

| Area | Draft 3 | Draft 4 |
| --- | --- | --- |
| Attackers at once | 2 | Up to 3, refilled from the waiting drivers |
| Player 1 health | 400 | 800 |
| Dodge | Dodge roll | Dash that also re-targets the nearest driver in front |
| Attack chain | Basic strikes | 8 or more mixed punches and kicks |
| Target choice | Auto-targeting lunge | Stick direction picks the target; stick untouched picks the nearest driver in front of the camera |
| Counter | One counter, 0.6 s warning window | Dodge back then counter-strike, with a chain dodge of up to four drivers (window restarts after each dodge: 0.6 s, then 0.4 s, 0.4 s; designer change) |
| Drivers fighting back | Attack only | Counter 30% of Player 1’s strikes and block 20%, with no warning cue |
| Driver bodies | One build | Three builds: Fat, Normal, Thin and tall |
| Driver look | Normal driver | All drivers have dark skin and a heavy mustache |
| Reinforcement autos | Arrive and stop as props | Arrive and park in a line; drivers walk around obstacles |
| Knocked-down drivers | Wait on the ground | An inactive driver helps pull him up faster |
| Finisher | 2.0 s with stun | 2.0 s with stun, a slow-motion zoom and the countdown paused |
| Movement effect | None | A minimal stylised blur trail on strikes, dashes and counter-strikes |

**What stays from Draft 3.** The 180 s countdown that starts when the fight begins, the phone-call reinforcements, six drivers in play, per-driver strike counts that never reset (6, 5, 4, 3, then a finisher), 4 s on the ground (2 s for the last driver), the finisher with a stun, no driver health bars, the fully automatic Arkham-style camera, and the police ending.

**Reference.** The freeflow design follows the video *Recreating Batman Arkham’s Freeflow Combat* by Mix and Jam: stick-direction targeting, a lunge to the target, hit moments set on the animation, circling enemies, a counter prompt while an enemy is preparing an attack, a last-hit slow-motion zoom, and an enemy brain that decides who attacks. Draft 4 keeps the ideas and changes the numbers and rules to fit this game.

## Technical rules

These are working rules for the build. Godot 4, GDScript only, Mobile renderer.

1. **Inspect the Draft 3 build first.** Build the Draft 4 fight in separate scenes and scripts so Draft 3 can be restored.
2. **One data file for every combat number** (health, damage, timings, percentages, window lengths, attacker count). No numbers hidden in scripts.
3. **Everything is modular.** Player 1 moves, driver brain, counter system, chain dodge, knockdowns, helpers, finisher, camera and audio are separate parts that talk through simple signals.
4. **Use the video’s building blocks with Godot’s tools.**

| Video (Unity) | Godot 4 equivalent |
| --- | --- |
| Sphere cast for target choice | A shape cast from Player 1 in the stick direction |
| DOTween move-and-look | A Tween that moves and turns Player 1 toward the target |
| Animation event at the contact moment | A call-method track on the animation |
| Cinemachine group camera | A script-driven camera that frames Player 1 and a target |
| Time scale slow motion | The engine time-scale setting, with the countdown paused during the finisher |
| Distortion impact particle | A simple flash and spark sprite (cheap on phones) |
| Enemy states: idle, attacking, retreating, circling | The same four states, run by one driver brain |

5. **Animations come from a free library such as Mixamo** where possible, applied to one shared skeleton. Placeholder animations are fine for the first test.
6. **Walking around obstacles uses Godot’s built-in navigation.** Autos are marked as obstacles.
7. **Debug keys** (Windows preview only): spawn all five reinforcements, set Player 1 health, set a driver one strike from a knockdown, skip a driver to finisher stage, force a chain dodge, toggle slow motion, show attacker slots, show strike counts.
8. **Mobile performance.** Keep the blur to short trails, the hit flash cheap, and the five autos as static props with simple bodies. Check six drivers and five autos in the Android Emulator before adding more.
9. **Audio files** go in the `audio` folder; a missing file must never crash the game.
10. **Keep a `DEVELOPMENT_LOG.md`** noting what each step changed and what was tested.
11. **Take the first test in steps** (see the build milestones): do not combine the driver brain, counters and helpers in one step.

## Characters and models

Player 1 and all six drivers are jointed humanoids with visible hands (fists, able to hold a phone), arms, legs and feet in sandals, all sharing one skeleton and one animation set. Drivers differ by body build, not by skeleton.

**Driver builds**

| Build | Look | Fighting feel | Starting numbers (placeholders) |
| --- | --- | --- | --- |
| Fat | Bigger, heavier build | Heavy but mildly slow strikes | Damage 15, a swing about every 3.2 s |
| Normal | The Draft 3 driver | Balanced | Damage 10, a swing about every 2.5 s |
| Thin and tall | Thinner and taller | Fast but light strikes | Damage 7, a swing about every 1.8 s |

**Who gets which build**

- Driver A, the original auto driver, is always the Fat build.
- Drivers B to F, the five who arrive after the call, get a build at random each fight.

**Look for every driver**

- Dark skin and a heavy mustache.
- The recognisable Bengaluru auto driver outfit: shirt, trousers, sandals, optional towel. **All six wear a khaki shirt and are told apart by trouser colour** (designer decision, kept from Draft 3).
- Realistic proportions. The builds should read as different people, not as cartoon caricatures.

**Player 1.** Keeps the Draft 3 model, with the same hands, legs and feet.

**Animations needed** (one shared set, played on all builds)

| Group | Animations |
| --- | --- |
| Idle and movement | Idle, circle left and right, step in and out, run, dash |
| Player 1 strikes | 8 or more mixed punches and kicks, chosen by target position and chain step |
| Counter | Dodge back, counter-strike, chained counter-strike, dodge of a second and third attacker |
| Driver attacks | Punch wind-up and punch, with a speed and strength set per build |
| Driver defence | Block, counter-strike on Player 1, guard hold |
| Reactions | Flinch, bigger stagger on a combo’s last strike, knockback at a knockdown, stunned |
| Knockdown | Fall, lie on the ground, get up, being helped up, helping another driver up |
| Finisher | Player 1’s finisher move and the driver’s reaction |
| Phone call | Driver A lunges back and makes the call |
| Defeated | Player 1 and each driver put out for good |

**Performance note.** Three builds share one skeleton, so there is one animation set to make and test. Each build is a separate low-poly mesh, and the six drivers plus Player 1 must run smoothly on the Mobile renderer.

## Fight start and the five parked autos

The fight starts as in Draft 3. The only changes are how the reinforcement autos park and how the drivers move around them.

1. The snap ends and the 180 s countdown starts.
2. Player 1’s first strike (a counter counts) counts as strike 1 on Driver A.
3. Driver A lunges back and makes a phone call (**2 s**, invulnerable, always completes; designer decision, kept from Draft 3).
4. Five autos screech in over about **1 s**, from both directions, and **park in a line** along the roadside.
5. Drivers B to F get out and run in. All six drivers are in play about **3 s** after the call starts.
6. Up to three drivers attack at once and the rest circle (a fourth may join during a counter chain; designer change).

**Parking rule (approved by the designer).** The roadside has five fixed parking spots in a straight row, each far enough from the next to leave a gap a driver can walk through. Autos are static props once parked. They are marked as obstacles so drivers walk around them using Godot’s built-in navigation.

**Getting unstuck.** If a driver has not moved for 2 s while trying to reach Player 1, he is nudged to the nearest clear spot on the path. This fixes the Draft 3 problem where drivers got stuck between the parked autos.

**Edge cases**

| Situation | Result |
| --- | --- |
| Player 1 stands next to a parked auto | Drivers path around the auto and Player 1 can move freely beside it |
| A driver cannot find a route | He circles in place until a gap opens, then the unstuck nudge applies |
| Player 1 never attacks | Driver A attacks after about 3 s and the fight continues as in Draft 3 |

*As built (Milestone 10; test scene `scenes/test/d4_fight_start.tscn`):* Player 1's first strike on Driver A (a counter-strike counts) sets it off once. A hits back with a heavy attack (the "!", so it can be countered), then, as soon as he is free (up again if he was knocked down), takes out his phone for 2 s with the "naninina" bubble. He can't be hurt or stunned while calling, holds no attacker slot, and the call always completes. "Drivers left" counts the five on the way from the moment the call starts. Five autos drive in along the road over 1 s, 2 from behind and 3 from ahead (no auto drives through another's spot), each in its own lane, and swing into five fixed spots in a straight row on the fight's side of the road, 3.5 m from the centre line, level with the fight, 4.6 m apart (a 1.7 m gap between autos). If a spot would land within 2 m of Player 1 or a driver, the whole row slides along the road a spot at a time. Drivers B to F get out on the fight side; all six are in play 3 s after the call starts. When the autos park, a navigation mesh is baked at run time (a flat 60 m square round the fight with each auto's footprint cut out, widened by 0.5 m), and every driver walks the shortest way round them. A driver who wants to move but stays within 0.25 m for 2 s is nudged 0.8 m along his path to a clear spot. Player 1 slides along an auto's side. *The countdown with the Draft 4 fight (designer request):* 3:00 at the top centre from the moment the fight begins, red in the last 10 s. It counts in game time, so a hit freeze or debug slow motion slows it too. It is paused for the whole of every finisher, its hit stops included, so a finisher costs no clock time. It stops for good when Player 1 is defeated or the last driver goes out, even mid-finisher (the all-out end screen gives the time left). At 0:00 the police come, and Player 1 and the drivers stop fighting: a buffered strike or counter chain is dropped, a strike or finisher already playing finishes, then he stands.

## Player 1 moves

Player 1 fights freeflow style: one Attack button, the stick picks the target, and he glides to the target as the strike plays.

| Control | What it does |
| --- | --- |
| Left stick | Moves Player 1. Its direction, relative to the camera, also picks the target. |
| Attack (tap) | Glides to the chosen driver and strikes. With the stick untouched, he picks the nearest driver in front of the camera. |
| Counter | Pressed while a counter icon shows above an attacker (see the next section) |
| Dash | A short, fast burst in the stick direction. It ends facing the nearest driver in front, so Player 1 flows between enemies. |

**Target choice.** A shape cast runs from Player 1 in the stick direction and picks the first driver it touches. Strikes only land on the chosen target. *Designer change:* there is no distance limit. If the cast touches nobody, the nearest driver within about 45° of the direction pressed is the target.

**Getting to the target (designer change).** Player 1 always snaps to face his target and reaches him, however far he is. A different driver more than a short hop away (about 1 m beyond striking distance), or any driver far away (more than 2.5 m beyond it), means he dashes across (the dash move, can't be hit), snaps to face him on arrival and strikes with a reaching move when the trip was long. Otherwise he glides in while the strike plays. Dash itself stays an escape.

**Attack chain.** Eight or more mixed punches and kicks that loop. The animation depends on the chain step and on where the target is. Each strike has a contact moment set on its animation; the hit counts at that moment, and only on the chosen target. Every strike that lands counts as one strike toward that driver’s knockdown.

**Attack timing.** While a strike plays, Player 1 cannot walk. A short cooldown after it lets him strike again, as in the video. A driver’s counter or block can wipe out a strike (see Driver behaviour).

**Dash.**

- A quick burst that makes Player 1 hard to hit while it plays (length and distance are placeholders).
- It is an escape and a way to reach a new target. It is not required to survive, because every driver attack can be countered.
- It ends facing the nearest driver in front of the camera.

**Stylised blur.** A minimal blur trail follows his fists and feet on punches and kicks, and his body on dashes and counter-strikes. It uses short trails on the limbs and a faint afterimage on dashes, not a full-screen blur, so it stays cheap on a phone (a recommendation you approved).

**Hit reactions.** A flinch for a normal hit, a bigger stagger on the last strike of a combo, and a knockback at a knockdown. The same reactions play on Player 1 when he is hit.

**Impact feel.** Strong but light on the phone: a simple flash and spark at each hit, a small camera shake, and a tiny freeze on heavy hits and knockdowns.

## Counter and chain dodge

A successful counter dodges an attack and answers with a strike that **cannot be blocked or countered**. If other drivers attack shortly afterwards, Player 1 dodges them too and strikes them, up to four drivers in one chain (designer change).

**Single counter**

1. A driver winds up a **heavy** attack. A counter icon shows above him for 0.6 s while he is preparing it. (*Designer change:* a light attack shows a glowing spark instead and is countered alone, without a chain.)
2. Player 1 presses Counter in that window.
3. He dodges back out of the attack, then counter-strikes that driver. The strike counts as one strike on that driver and cannot be blocked or countered.
4. Pressing Counter with no icon showing does nothing and has no penalty.

**Chain dodge**

- After a dodge, a window opens. If another driver attacks inside it, Player 1 **auto-dodges that attack as well**, with no button press.
- The window **restarts after each dodge**. *Designer change:* it is 0.6 s after the first dodge (for a second attacker) and 0.4 s after the second and third dodges (for a third and a fourth attacker).
- Once the dodges are finished, Player 1 counter-strikes the drivers one after the other.

| Step | Driver | What happens |
| --- | --- | --- |
| 1 | First attacker | Dodged by the counter. Counter-strike is unblockable and counts as 1 strike. |
| 2 | Second attacker, inside the window | Auto-dodged. Counter-strike is unblockable and counts as 1 strike. |
| 3 | Third attacker, inside the restarted window (0.4 s) | Auto-dodged. *Designer change:* the counter-strike has a **50% chance of being blocked** by that driver: no damage to Player 1, and the strike does not count. Otherwise it lands and counts as 1 strike. |
| 4 | Fourth attacker, inside the restarted window (0.4 s); *designer change* | Auto-dodged. The counter-strike has a **50% chance of being blocked and countered**: Player 1 takes that driver’s normal damage and the strike does not count. Otherwise it lands and counts as 1 strike. |

So a full chain gives up to four strikes, one per driver. A normal single counter gives one strike. *Designer change:* while Player 1 is dodging in a counter chain, the brain lets a **fourth driver** attack (the waiting driver closest to Player 1, at once); outside chains there are still at most three attackers.

**Strike credit.** Each driver hit by a counter-strike gets one strike on his own count. Strike counts never reset, and counters are strikes (see the knockdowns section).

**Camera.** The camera pushes in briefly on each counter-strike, and the stylised blur plays on the dodge and the strikes.

## Driver behaviour

The drivers fight back: they attack, circle, counter, block and help each other. One shared brain decides who does what.

**Attack.** Every driver throws the same quick punch, with speed and damage set by his build (see Characters and models). *Designer change (after Milestone 6):* each attack is **light** or **heavy**.

- **Heavy (40% of all attacks).** The full punch: his build’s wind-up (0.6 s or more) and full damage. The counter icon **"!"** shows for the last 0.6 s of the wind-up. Countering it can **chain** up to four drivers.
- **Light (60%).** Quicker and weaker: a shorter wind-up (Fat 0.55 s, Normal 0.5 s, Thin 0.45 s; *designer change:* 0.05 s more than first set) and 70% of his build’s damage. A **glowing spark near his head** shows for the whole wind-up. Pressing Counter then counter-strikes him **alone**: a light attack is never chained into counter-strikes, and a light attacker never joins a heavy chain. *Designer change:* any other light attacks under way (or starting before the counter-strike) are **dodged automatically**, one after another just before each blow, like a chain dodge; they get no counter-strike. If a "!" and a spark show together, Counter takes the "!".
- **Heavy waves.** When a driver starts a heavy attack on his own, there is an 85% chance that others follow with heavies: 1, 2 or 3 of them (random), each 0.25 to 0.6 s after the one before, all within 5 s. The short gaps put them inside the chain windows, so the player can counter and chain them. A third follower may be a fourth attacker, let in for the wave.
- **Waves are planned in advance (designer change).** When a wave starts, the game decides at once how many drivers follow (1 to 3) and which ones, shuffled so it looks random to the player; slot holders are picked first, and one more driver may take the extra slot. Each planned follower starts his heavy at his planned moment, or as soon as he is free after it; one walking in for a light attack turns it into the heavy. While a wave runs, only its planned drivers attack heavy, and they start no light attack while waiting their turn.
- **Light attacks are spaced (designer change).** Two light wind-ups (sparks) never start at the same moment: each comes at least 0.1 s after the one before (designer change: was 0.15 s), so several can come almost together and each can still be countered. A driver ready to swing sooner holds his ground for the rest of the gap.
- **Slow motion for the others (designer change).** From a heavy counter until the last counter-strike of its chain lands, every driver who isn't part of it (not in the chain, not owed a counter-strike, not planned for the running wave) moves and animates at 0.02 of normal speed (designer change: so slow they look frozen), easing in and out over 0.15 s.
- **The 40% share.** Followers add heavies, so a driver starts a heavy on his own less often: h = 0.4 / (1 + m × 0.6), where m = 0.85 × 2 (average followers) = 1.7, giving h ≈ 20%. Waves that overlap bring fewer followers than that, so the brain also watches the real share during the fight and nudges h to keep it at 40%.

**Brain states** (from the video, one driver brain)

| State | What the driver does |
| --- | --- |
| Circling | Faces Player 1 and walks sideways around him, stepping in and out |
| Idle | Waits for a free attacker slot |
| Attacking | Walks up and throws a punch when in range |
| Retreating | Steps back after his attack finishes, then returns to circling |

**Three attackers at once**

- At most **3 drivers** are in the attacking state at any moment.
- If three are active, the other drivers keep circling and wait.
- If fewer than three are active (one is knocked down, stunned or far away), a waiting driver steps in to bring the count back to three, about 1 s later when a driver goes down.
- Slot-fill is automatic: the brain picks the waiting driver closest to Player 1.

**Countering and blocking Player 1.** When Player 1 strikes a standing driver, the driver may answer:

| Outcome | Chance | Result |
| --- | --- | --- |
| Driver counters | 30% | The strike does not count. The driver hits Player 1 for his normal damage. |
| Driver blocks | 20% | The strike does not count. Player 1 takes no damage. |
| Strike lands | 50% | The strike counts toward the driver’s knockdown. |

- There is **no warning cue**: the player cannot see the block or counter coming.
- Drivers **cannot block or counter** Player 1’s counter-strikes (single or chained, except the third driver’s 50% chance), strikes on a driver who is on the ground, or finishers.
- A driver who is down, getting up, stunned or being helped cannot counter or block.

**Helping a knocked-down driver**

- An inactive (circling or waiting) driver walks over and **pulls a knocked-down driver up faster**: the time on the ground is halved (4 s becomes 2 s).
- Player 1 can stop it by hitting the helper.
- No driver helps after a finisher, after a driver is out for good, or when a driver’s health is completely depleted.
- The helper counts as inactive, so he cannot be one of the three attackers while he helps.
- *As built (Milestone 7):* the brain sends the nearest waiting driver (no attacker slot, not in a heavy wave) the moment a driver goes down, within the first 3 s. He runs over (4 m/s) and stands beside him; the downed driver gets up 2 s after the knockdown (or at once, if the helper arrives later), and both play the pull-up together over the 1 s get-up. Once Player 1 hits a helper, that knockdown gets no other helper and the normal 4 s comes back.

## Knockdowns, strike counts and the finisher

Each driver needs five knockdowns before he is out for good, and each knockdown needs fewer strikes than the last. This is unchanged from Draft 3.

| Knockdown | Strikes needed | Total so far | Driver’s health left |
| --- | --- | --- | --- |
| 1st | 6 | 6 | about 68% |
| 2nd | 5 | 11 | about 42% |
| 3rd | 4 | 15 | about 21% |
| 4th | 3 | 18 | about 5% |
| 5th (finisher) | 1 finisher move | 19 | 0%, out for good |

That is 19 strikes per driver and 114 for all six drivers. Drivers show no health bars.

**Strike counts belong to each driver and never reset.** A count is kept when another driver interrupts, when Player 1 is hit, and over time. Counters and chained counter-strikes count as strikes; a strike that a driver blocks or counters does not.

**Example.** Player 1 has struck Driver A five times (5 of 6). Driver B attacks and Player 1 counters him (B is at 1 of 6). Player 1 returns to A and lands one strike: A is knocked down. A’s next count starts at 0 of 5, and B’s 1 of 6 is kept.

**Heavy counters knock down (designer change, built ahead of Milestone 7).** Countering a driver’s **heavy** attack knocks him down at once: the strikes still missing towards his next knockdown are completed. If A needed 4 more for his 1st knockdown, the counter does all 4; if he needed 2 more for his 2nd, the counter gives him his 2nd. In a heavy counter chain this applies to the **first two** drivers (the one who started it and the next one). The 3rd and 4th each take one strike as before, if it isn’t blocked or countered. A countered **light** attack is one strike. A driver who has had four knockdowns only needs the finisher, so countering his heavy is just a counter-strike.

*What it does to the numbers.* Without counters a driver takes 6 + 5 + 4 + 3 = 18 strikes to reach the finisher. Each countered heavy ends one of his four counts at once, saving whatever was left of it: at most 5, 4, 3 or 2 strikes (if it comes when his count is at 1). A player who counters one heavy per count from each driver needs only about 4 to 8 strikes per driver to reach the finisher. Heavies are 40% of driver attacks and mostly come in waves, so a two-driver chain knocks down two drivers at once.

**Countering again during counter-strikes.** A driver waiting for his counter-strike starts no new attack. If Player 1 counters a new heavy while counter-strikes from an earlier chain are still to come, the new chain is dodged and struck first, then the earlier chain's remaining counter-strikes follow, each keeping its knockdown. So every heavy wave the player counters knocks down its first two drivers.

**Light attacks during a heavy counter chain (designer change).** From the moment Player 1 counters a heavy until his last chained counter-strike, light attacks are harmless: a light blow that lands then does no damage, and the spark is hidden. No new light attack starts until the chain is over (a driver who rolls light then waits and tries again). Heavy attacks can still start, and can join the chain.


**When a driver goes down**

- He lies on the ground for **4 seconds**, then takes **1 second** to get up. He cannot attack, block or counter.
- If an inactive driver helps him, the time on the ground is halved to **2 seconds**.
- When **one driver is left** alive, the time on the ground is **2 seconds** and Player 1 can hit him on the ground. Those strikes count. If one completes his count, he goes down again with a restarted timer; if it is the finisher, he is out.
- When a driver goes down, a waiting driver takes his attacker slot about 1 s later.

**Cues instead of health bars**

- Drivers slump and limp more with each knockdown.
- A driver wobbles once he is **finisher-ready**, or once he is struck while working towards his **last (4th) knockdown** (designer change; was: one strike from any knockdown).
- After his 4th knockdown and getting up, a **finisher-ready icon** shows above his head.
- *As built (Milestone 7):* the knockdown-stage circle (kept from Draft 3) floats just above each head: red, orange, yellow, then blue while he works towards knockdowns 1 to 4. After his 4th knockdown, once he is up, it glows and blinks green: this is the finisher-ready icon. It hides while his "!" shows and once he is out. The wobble is a slow sway (4.2°, 1.6 times a second; designer change: 40% less); the slump, head droop and limp grow with each knockdown, and he moves 7% slower per knockdown.
- A “Drivers left: N” counter shows how many drivers are still in the fight.

**The finisher**

- Player 1 taps Attack toward a finisher-ready driver and plays one stylised move lasting **2.0 seconds**.
- The camera zooms in with **slow motion**, and the **180 s countdown pauses** while it plays.
- The other drivers are **stunned** for the length of the move, then resume attacking. The finisher cannot be blocked or countered.
- The driver is out for good and Player 1 regains **15 health**.
- No driver helps him afterwards.
- *As built (Milestone 8):* the finisher plays when Attack picks a finisher-ready driver (dashing in first if he is far), or the last driver lying after his 4th knockdown. The game runs at half speed for it, so the 2.0 s move is 1.0 s of game time; the camera zooms to 3 m and frames it from the side (70° off the line between them), so neither body hides the other. A punch already under way from another driver is cut off harmlessly. Health (Milestone 9) and the countdown (Milestone 10) will use the new finisher_started / finisher_ended signals; until then the 15 health is counted in the readout. The imported death clip (finisher_react) is re-aligned when loaded: it started 103° round and 1.5 m off, so the driver snapped round; now he starts as he stands, facing Player 1, and ends on his back facing him. *Designer changes:* the death fall is turned another 90° to the left; the finisher's six blows (a hook, three knees, two punches) each land on the driver: measured from the clip, each lands 10–29° to Player 1's right and 0.43–0.67 m out, so he turns left by that angle and stands at that reach plus the driver's body radius at every contact; the driver jolts at each and the last fells him. Every finisher blow hits massively: a big flash, a burst of fast sparks, a minute camera shake and a short hit stop (the game all but stops for 0.05 s); the last blow more so (0.12 s). The move is shortened by the time the stops take, so it still lasts 2.0 s.

## Health, damage and balance numbers

Player 1 starts with **800 health**. All numbers below go in the one data file and are starting points to tune by playtesting.

*As built (Milestone 9):* Player 1 has 800 health (`[d4_health]`), shown by the health bar at the top left (it turns red below a quarter) with the combo counter under it. Each driver blow takes its build's damage (Fat 15, Normal 10, Thin 7; a light attack 70% of that). Each finisher gives 15 back, never above 800. At 0 he is defeated: he falls and stays down, Attack, Dash and Counter do nothing, a punch already on its way hits nothing, and the drivers stand down. 1.5 s later the police drive in across the view and stop in front of him, and 1.5 s after they stop the end screen shows with Restart. When "Drivers left" reaches 0 the police come the same way. The countdown (and its police at 00:00) comes with Milestone 10. Test arena: L sets health to 200, 50, 10, then 800.

| Setting | Value |
| --- | --- |
| Player 1 health | 800 |
| Damage to a driver per Player 1 strike | 1 strike (19 strikes per driver) |
| Driver damage to Player 1 | Fat 15, Normal 10, Thin 7 per hit |
| Driver swing rhythm | Fat about every 3.2 s, Normal 2.5 s, Thin 1.8 s (each randomised 0.7 to 1.3 times) |
| Attackers at once | 3 |
| Driver counters a Player 1 strike | 30% |
| Driver blocks a Player 1 strike | 20% (no damage; Player 1 keeps his combo; designer change) |
| Counter window | 0.6 s icon; chain window 0.6 s after the first dodge, 0.4 s after the second and third (designer change) |
| Third chain driver blocks the chained strike | 50% (no damage; designer change) |
| Fourth chain driver blocks and counters the chained strike | 35% (designer change) |
| Countered heavy: knocks down (completes his count) | first 2 drivers of a heavy chain (designer change) |
| Light attacks during a heavy counter chain | harmless; new ones wait until the chain ends (designer change) |
| Driver attacks that are heavy (counterable with "!", chainable) | 40% of all attacks, followers included (designer change) |
| Own heavy chance (worked out so followers bring the share to 40%) | about 20%, corrected during the fight |
| Heavy wave: followers after a lead heavy | 85% chance; 1, 2 or 3 (random), 0.25 to 0.6 s apart, within 5 s |
| Heavy wave plan | decided when it starts: 1 to 3 followers, which drivers and their order (shuffled) (designer change) |
| Gap between light wind-ups | at least 0.1 s (designer change) |
| Drivers outside a heavy counter chain | 0.02 speed (look frozen) until its last counter-strike (designer change) |
| Light attack | wind-up Fat 0.55 s, Normal 0.5 s, Thin 0.45 s; 70% of the build damage (designer change: +0.05 s) |
| Health regained per driver put out for good | +15 |
| Time on the ground | 4 s (2 s with a helper, 2 s for the last driver) |
| Get-up time | 1 s |
| Replacement joins after | about 1 s |
| Finisher length | 2.0 s (countdown paused) |
| Countdown | 180 s |

**Simulated win chance** (Player 1 health 800, drivers counter 30% and block 20%, helpers on, mixed builds). The columns compare a chain limited to two drivers with the three-driver chain you chose:

| Player 1 counter success | Two-driver chain | Three-driver chain | Typical time to clear all six |
| --- | --- | --- | --- |
| 30% | 5% | 21% | about 156 s |
| 40% | 61% | 77% | about 148 s |
| 50% | 96% | 98% | about 136 s |
| 60% | 100% | 100% | about 125 s |
| 70% | 100% | 100% | about 115 s |

A player who counters about half of all attacks wins comfortably. A player who counters less than 40% is in real danger. The time is real time, so the finisher pauses add a few seconds.

**Passive player.** If Player 1 never attacks, Driver A (Fat) attacks alone and hits for 15 about every 3.2 s. That takes about 170 s to wear 800 health down, which is nearly the whole countdown, so either ending is close. This is an estimate, not a simulated figure.

**Simulation assumptions.** Player 1 lands about 0.7 strikes per second, about 25% of enemy attacks are interrupted, and the chain happens whenever another driver’s swing is due inside the window. These are guesses, and the first test will correct them.

**Tuning knobs.** If the fight is too hard: raise Player 1 health, raise the heal per driver, lengthen the counter window, or lower the driver counter and block chances. If too easy: do the opposite or shorten each driver’s swing rhythm.

## Audio cues, HUD and camera

**Audio.** All Draft 2 and Draft 3 cues stay. Draft 4 adds the cues below. Files go in the `audio` folder.

| File name | Plays when |
| --- | --- |
| `dash_whoosh` | Player 1 dashes |
| `dodge_back` | Player 1 dodges back on a counter |
| `chain_dodge` | An extra attacker is auto-dodged inside the chain window |
| `counter_chained` | A chained counter-strike lands on the second or third driver |
| `counter_blocked` | The third chained strike is blocked and countered |
| `driver_block` | A driver blocks a Player 1 strike |
| `driver_counter` | A driver counters a Player 1 strike |
| `strike_miss_blocked` | A strike is wasted on a block or counter |
| `fat_swing`, `normal_swing`, `thin_swing` | The punch whoosh, heavier or lighter by build |
| `driver_help_run` | A driver rushes to help a knocked-down driver |
| `driver_pull_up` | A helper pulls a driver up |
| `finisher_slowmo_in`, `finisher_slowmo_out` | The finisher zoom starts and ends |
| `autos_park` | The five autos finish parking in a line |
| `footstep` | Each stride Player 1 or a driver walks or runs (designer addition) |
| `auto_start`, `auto_stop`, `auto_brake` | The real game's auto pulls away, halts, brakes hard (designer addition) |
| `autos_engine` | The five autos race in (designer addition) |
| `player_punch_swing`, `player_kick_swing` | Player 1 throws a punch or kick (designer addition) |
| `player_punch`, `player_kick` | Player 1's punch or kick lands (designer addition) |
| `player_hurt`, `driver_hurt` | Grunts when hit (designer addition) |
| `driver_yell` | Each of Drivers B to F as he gets out of his auto (designer addition) |
| `slowmo_engage` | The finisher's slow motion starts (designer addition) |
| `player_death`, `driver_death` | Player 1 is defeated; a driver is put out (designer addition) |

Plus the Draft 3 fight cues, including `fight_start`, `phone_call`, `autos_arrive`, `strike_light`, `strike_heavy`, `counter_warning`, `counter_success`, `player_hit`, `knockdown`, `getup`, `finisher_ready`, `finisher`, `driver_out`, `player_low_health`, `timer_warning` and `police_siren`.

Rules: effects channel, a limit on how many attack sounds play at once (the three attackers), a missing file is skipped quietly and logged, short cues as mono `.wav` or `.ogg`, loops as `.ogg`.

*As built (Milestone 11):* every cue above has a placeholder `.wav` in the `audio` folder, generated from simple waveforms by `scripts/tools/make_placeholder_sounds.gd` (Godot ships no sounds). A real recording dropped in under the same name replaces it, and the tool never overwrites a file. `D4Audio` plays them from the fight's signals on the SFX bus. Driver whooshes play by build just before the blow lands, at most 3 at once. The heartbeat loops while health is under a quarter, the timer ticks each second of the last 10, and the police car plays `police_siren`. *Designer additions:* `footstep` (Player 1 and every driver, positional, one per stride walked or run); the auto's `auto_start`, `auto_stop` and `auto_brake`, with `engine_rev` now running whenever the real game's auto moves, its pitch rising with speed; `autos_engine` as the five autos race in, with the braking screech timed to their swing into the spots; Player 1's `player_punch_swing` and `player_kick_swing`, then `player_punch` and `player_kick` impacts; grunts `player_hurt` and `driver_hurt`; `driver_yell` as each of B to F gets out; `slowmo_engage` as the finisher starts; and `player_death` and `driver_death`. Voices are pitched by build (Fat lower, Thin higher). Drivers have no kicks yet, so there is no driver-kick sound. Numbers: `[d4_audio]` and `[auto_sounds]`.

**HUD**

| Element | Where | Notes |
| --- | --- | --- |
| Player 1 health bar | Top left | The only health bar (800) |
| Countdown | Top centre | 180 s, paused during each finisher |
| “Drivers left: N” | Top right | Drivers not yet out for good |
| Combo counter | Near the health bar | Display only, resets when Player 1 is hit |
| Counter icon | Above the attacker | Shows for the 0.6 s window; edge-of-screen icons for attackers off screen |
| Finisher-ready icon | Above the driver | After his 4th knockdown and get-up |
| Attack, Counter and Dash buttons | Right side | Placeholder layout |
| Left stick | Left side | Movement and target choice |
| End screen | Full screen | Shown when the police arrive |

There is no HUD cue for a driver’s block or counter, by design.

**Camera.** Fully automatic like Arkham, close behind Player 1, pulling back as the crowd grows, with manual turning by dragging on the right side of the screen (it re-centres after about 2 s). It pushes in on counter-strikes and takedowns. On a finisher it zooms in with slow motion, framing Player 1 and the finisher driver. Camera numbers are placeholders for the data file.

## Endings, out of scope and assumptions to confirm

**Endings in Draft 4**

- Player 1 is defeated: the police arrive and the game ends (for now).
- The countdown reaches 00:00: the police arrive and the mission ends.
- All six drivers put out ("Drivers left: 0"): the countdown stops, and after a short pause the police arrive and the mission ends (designer decision, kept from Draft 3).

**Out of scope.** More variety in driver attacks (to be discussed later), pick-up weapons, grab and throw, environmental fight moves, the victim card, the new auto, arrest and escape, rebalancing rage and tokens, real tasks and the skipped-stop-zone rule, other characters and abilities, and non-combat changes.

**Assumptions, all confirmed by the designer as written:**

- The 30% counter and 20% block apply to a normal Player 1 strike on a standing driver. Strikes from a chain, strikes on a downed driver and finishers are exempt. The only exception is the third chained driver’s 50%.
- The counter chain window restarts after each dodge (0.6 s, then 0.4 s and 0.4 s; designer change) and applies to attackers whose swing starts inside it.
- The chain’s strikes land after the dodges finish, in the order the drivers attacked.
- The dash makes Player 1 hard to hit while it plays; its length and distance are placeholders.
- Helpers halve the time on the ground (4 s to 2 s) and can be interrupted by hitting them.
- The waiting driver nearest to Player 1 fills an empty attacker slot.
- Counter presses with no icon do nothing and have no penalty.
- The finisher plays automatically with no timing needed.
- Player 1’s first strike (a counter counts) triggers the phone call.
- The lunge range is about 5 m and the camera and dash numbers are placeholders.
- The passive-player time of about 170 s is estimated, not simulated.
- Win chances come from a simple model that does not include drivers’ attack variety, since all drivers use one punch.

## Build milestones, worked examples and test checklist

**Build order.** Test each step in the Windows preview before starting the next.

1. The three driver builds and Player 1 with hands, legs and feet, with placeholder animations.
2. Player 1 freeflow against one driver: stick-direction targeting, the lunge, the 8-move chain, dash, hit reactions and the automatic camera.
3. Impact flash, small shake, hit freeze and the stylised blur trails.
4. The driver brain with the four states, and the three-attacker slot-fill rule.
5. The single counter with the 0.6 s icon, the dodge back, and the chain dodge up to three drivers.
6. Driver counters and blocks (30% and 20%).
7. Per-driver strike counts, knockdowns, get-up, helpers, the wobble cue and “Drivers left”.
8. The finisher with the stun, slow motion and the paused countdown.
9. Player 1 health (800), defeat, the police and the end screen.
10. The call, the five autos parking in a line, navigation around them, and the 180 s countdown.
11. Audio wiring.
12. An Android Emulator performance run with six drivers and five autos. *(Postponed by the designer on 2026-12-18; Draft 4 ends at Milestone 11 for now.)*

*As built (after Milestone 11):* the real game now plays the Draft 4 fight after the snap (`D4Session`; `[draft4] fight = false` brings back Draft 3). Player 1 and Driver A use the Draft 4 models from the very start: seated in the auto (a sitting pose built from the bones, `[d4_seated]`), walking at the shops and at the snap. Driver A is the Fat build throughout.

**Worked examples**

*Chain dodge.* Driver A (Fat) swings and Player 1 counters. Driver B (Thin) swings 0.5 s later and is auto-dodged. Driver C (Normal) swings 0.7 s after that, still inside the restarted window, and is auto-dodged. Player 1 strikes A (strike counted, unblockable), strikes B (strike counted, unblockable), then strikes C. There is a 50% chance C blocks and counters: Player 1 loses 10 health and C gets no strike; otherwise C gets one strike.

*Driver counter.* Player 1 strikes Driver D. Of every ten strikes, about three are countered (Player 1 takes that driver’s damage and no strike counts), about two are blocked (no damage, no strike), and about five land.

*Helper.* Driver B is knocked down. Driver E, who is circling, walks over and pulls him up; the 4 s on the ground becomes 2 s. If Player 1 hits Driver E first, the help stops.

*Finisher.* Driver C has had four knockdowns and is up with the finisher-ready icon. Player 1 taps Attack toward him. The countdown pauses, the camera zooms in with slow motion for 2.0 s, the other drivers are stunned, and Driver C is out for good. Player 1 regains 15 health. The countdown resumes and no one helps Driver C.

**Test checklist**

- [ ] Driver A is always Fat; B to F get a random build each fight.
- [ ] All drivers have dark skin and a heavy mustache.
- [ ] Pressing Attack picks the driver in the stick direction, or the nearest in front when the stick is untouched.
- [ ] Player 1’s chain shows 8 or more different strikes.
- [ ] Dash ends facing the nearest driver in front.
- [ ] The blur is visible on strikes, dashes and counter-strikes, and the frame rate holds.
- [ ] At most three drivers attack at once (four during a counter chain), and an empty slot is filled within about 1 s.
- [ ] A heavy attack's "!" gives a 0.6 s window, a light attack's spark shows for its whole wind-up; pressing with neither showing does nothing.
- [ ] About 40% of driver attacks are heavy, mostly in waves of 2 to 4 drivers; light attacks are countered alone and never chained.
- [ ] A blocked strike keeps Player 1's combo.
- [ ] Countering a heavy knocks that driver down at once (the first two of a heavy chain); light attacks do nothing during a heavy counter chain.
- [ ] A second and third attacker inside the window are auto-dodged.
- [ ] Counter-strikes cannot be blocked or countered, except the third chained driver’s 50%.
- [ ] Drivers counter about 30% and block about 20% of ordinary strikes.
- [ ] Strike counts never reset and count correctly for A and B interrupting each other.
- [ ] Knockdowns need 6, 5, 4, 3 strikes and then a finisher.
- [ ] A helper halves a driver’s time on the ground, and no one helps after a finisher.
- [ ] With one driver left, he is on the ground for 2 s and can be hit there.
- [ ] The finisher zooms in, pauses the countdown and stuns the other drivers.
- [ ] The five autos park in a line and no driver stays stuck.
- [ ] The countdown starts at 180 s and the police arrive at 00:00.
- [ ] A defeated Player 1 ends the game and brings the police.
- [ ] Every audio cue plays, and a missing file does not crash the game.
- [ ] The Android Emulator run stays smooth with six drivers and five autos.
