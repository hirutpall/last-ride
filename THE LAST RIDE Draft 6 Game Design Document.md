# THE LAST RIDE: Draft 6 Game Design Document

Dec 18, 2026 · @Hiru

## Overview

Draft 6 gives the fight more danger and more payoff: drivers get three new attacks and a combo, Player 1 gets an execution move, and a new personality meter tracks what Player 1 becomes. Waiting bystanders and NPCs now stay at the roadside instead of circling.

Everything in Drafts 4 and 5 stays as written unless this document changes it. That includes Player 1 at 800 health, up to 3 attackers at once (shared by drivers and hostile NPCs), light and heavy waves, counters and the chain dodge, the three driver builds, knockdowns at 6, 5, 4 and 3 strikes then a finisher, the five bystanders, the backup call, the taunt, the red and blue glows, and the 180 s countdown. Scope is Mission 1 and its first playable test only.

Every number in this document is a placeholder. All values go in the one data file and are tuned after the combat tests.

### Designer decisions (2026-12-19)

These override the text below wherever they differ.

1. **Heavy damage:** Draft 5's rule stays. Heavy punches hit triple (45 / 30 / 21) only during the taunt's reckless effect; the rest of the time they hit as in Draft 4. The shoulder charge's 45 is its own number and applies always.
2. **The last driver's finisher ends the fight,** even if hostile NPCs are still fighting: they stop, the meter goes to Criminal, and the police come as in Draft 5 (the end screen follows). This replaces Draft 5's "police only once every hostile NPC is out" for this case.
3. **Dead hostile NPCs are still dragged away** by bystanders (the Draft 5 designer change), to the roadside like a finished driver.
4. **Animations:** the designer downloads three Mixamo clips: the execution (a head stomp), the shoulder charge and the grab and shove. Stand-ins are used until they arrive. Everything else reuses clips we have (double jab = jab; shock = step back and the scared clip; helper stumble = a hit reaction; leg strike = a kick).
5. **Milestone 8 (the Android Emulator run)** stays postponed unless the designer asks for it.

**Interpretations (mine, to check in testing):**
- There is no pause menu yet, so Milestone 7 adds a small one (Esc, or a pause button on screen) that shows the personality level.
- The store-rating check for the head-crush gore is the designer's to do before release; the gore on/off switch goes in the data file now (on).

| Area | Draft 5 | Draft 6 |
| --- | --- | --- |
| Waiting bystanders and NPCs | Position not fixed | Wait near the road edge or beside the autos. Only active NPCs circle. |
| Pulling a driver away | Bystanders pull any knocked-down driver except the last one | Only a driver who faced the finisher is pulled, all the way to the roadside, and he stays out |
| After a finisher | The driver is simply out | Player 1 can execute him during a 3 to 4 s window |
| Taunt cooldown | Fixed 20 s | Each execution takes 8 s off. A ready taunt becomes a power-up taunt. |
| Driver counter or block | No follow-up | 20% chance of a combo, blocked by the counter button |
| Driver attacks | Light and heavy | Plus shoulder charge and grab and shove (the double jab was removed; see As built) |
| Personality meter | None | Five levels from Civilian to Criminal |
| Last driver’s finisher | Undecided | Ends the fight |
| Player 1 defeated | Game over | Game over, and the meter stays as it is |

## Technical rules and mobile limits

Draft 6 adds no new engine rules: Godot 4 Standard, GDScript only, Mobile renderer, tested in the Windows preview with early checks in the Android Emulator.

- **One data file.** Every Draft 6 number (windows, damage, chances, meter points, cooldown refund) lives in the one combat data file, never inside a script.
- **Separate pieces.** The execution move, the driver combo, the three new attacks and the personality meter are each their own scene or script that reads the data file. Any of them can be switched off for a test without touching the rest.
- **Development log.** Every change is added to `DEVELOPMENT_LOG.md`.
- **Missing audio never crashes the game.** Audio files go in the `audio` folder. A cue with no file stays silent.
- **Character count.** The worst case on screen is 17 characters plus 5 autos: 6 drivers, 5 NPC fighters, 5 bystanders and Player 1. Waiting bystanders and idle NPCs only stand and play idle animations, so they need no circling or movement logic until they become active. That keeps the cost down.
- **Cheap effects.** Blood is a small puff of particles, not a fluid simulation. The head disappears by hiding it, with no mesh splitting. The blue spark is one small particle effect. The red and blue glows stay a cheap outline or tint.
- **Gore setting.** The graphic effect has an on/off setting, stored with the other settings, to be built later. With it off, the same moment plays without blood and the head stays on.
- **Mobile check.** Check the Android Emulator as soon as the first fight with all characters on screen works, before adding more effects.

## Waiting bystanders and NPCs

Bystanders and idle NPCs stand and wait near the road edge or beside the parked autos. They do not circle Player 1. Only an NPC who becomes active, hostile or ally, leaves his spot and takes part in the fight.

- **Waiting.** Each bystander has a waiting spot at the road edge or beside an auto. While waiting he randomly plays a taunting, phone call or scared animation (all from Mixamo). There are always 5 bystanders.
- **Becoming active.** An NPC who joins runs in from his waiting spot to the circle and then behaves like a driver: he takes one of the 3 shared attacker slots (hostile) or fights on Player 1’s side (ally). The Draft 5 rules for who joins and when are unchanged: a hit NPC joins against Player 1, random joins can start after at least two drivers have faced finishers, and with two or more hostile NPCs there is an 80% chance one NPC joins Player 1’s side, then 40% for one more.
- **Replacements.** An NPC who joins is replaced by a new bystander who walks in from the road or the nearby shops to a free waiting spot. Replacements never join the fight. Only the original five NPCs can.
- **Stray hits.** A waiting bystander who is hit by accident counts as a hit NPC, as in Draft 5, and joins against Player 1 if he is one of the original five. A replacement bystander who is hit only flinches or stumbles and stays out of the fight.
- **Backup call.** Unchanged: only the first NPC to join makes the call, with a 3 s warning above his head. If Player 1 hits him in time, no one else joins and he keeps fighting.

*As built (Milestone 1):* `D5Crowd` makes the waiting spots once the autos park: one beside each auto, 1.6 m out on the fight's side (about 4.9 m from the road's centre line), and more along the road edge on the fight's side (5.5 m from the centre line, every 2.2 m within 14 m of the fight, kept 2 m from the autos and 1.2 m apart). Each NPC from an auto takes the spot beside his own auto. A replacement walks to the free spot nearest where he comes from, avoiding spots within 4 m of Player 1 when he can. Waiting, he only turns to watch the fight and plays his idles; he never circles or follows. Only if he is pushed or dragged more than 1.5 m off his spot does he walk back. An NPC who joins leaves his spot (it is free for the replacement) and runs into the fight as a fighter. A stray Player 1 strike that lands with a waiting bystander right in front of him (1.6 m, 50° either side) hits him: an original NPC joins against Player 1, a replacement only flinches (`hit_body`) and stays. Numbers in `[d5_crowd]`.

## Pulling and picking up

Only a driver who has faced the finisher is pulled away for good. A normal knockdown is never pulled. A leg-struck enemy is pulled away but comes back.

| Case | Who helps | What happens |
| --- | --- | --- |
| Normal knockdown (after 6, 5, 4 or 3 strikes) | A free driver, or nobody | The driver stays down for 4 s and gets up in 1 s. A free driver who picks him up halves the time on the ground (4 s to 2 s). Only drivers pick up. NPCs never do. The last driver stays down for only 2 s and can always be hit on the ground. |
| Finished driver (he faced the finisher) | The nearest free bystander or NPC | The helper walks to the body and drags it all the way to the roadside. The driver stays out for the rest of the fight. |
| Leg-struck enemy (power-up taunt) | The nearest free bystander or NPC | The helper drags him away, and he becomes active again and rejoins from the roadside. If no helper is free, he gets up on his own after about 8 s. |

- **A helper must be free.** A bystander or NPC who is already dragging a body is busy, and the next nearest one comes. Finishers are usually about 20 s apart, so this rarely matters.
- **Pulling does not change time on the ground.** Only a driver picking up another driver halves it.
- **The last driver is never pulled.** His finisher ends the fight, so there is nothing to pull.
- **Hostile NPCs have no knockdowns.** They are simple health pools. When one runs out of health he is out, with nothing to pull.

*As built (Milestone 2):* `D5Pulling`. A normal knockdown is never pulled; a free driver can still pick him up (Draft 4). Every body put out for good (a driver after his finisher, and, by the designer's decision, a hostile NPC out of health) gets the nearest free bystander, who drags it by the wrists all the way to the roadside. The place is on a line 6.8 m from the road's centre line on the fight's side (beyond the parked autos and the waiting bystanders), level with where the body lay, and at least 1.3 m from any other body left there. Then the helper walks back to his waiting spot. The body stays out. **The last driver is never pulled: his finisher ends the fight** (designer decision 2): the countdown stops, no more waves or joins, and the police come as before. **Designer change:** any active NPC still standing, hostile or ally, flees: he runs away from Player 1 (round the parked autos) at 5 m/s and is gone 25 m out. Numbers in `[d5_pull]` (body_line_side, body_gap) and `[d5_npc]` (flee_speed, flee_distance).

## Execution move

After a driver faces the finisher, Player 1 has 3 to 4 s to execute him: crush his head. A successful execution speeds up the taunt, or charges a power-up taunt if the taunt is already ready. There are at most 5 executions per fight, one for each of drivers A to E, because the last driver’s finisher ends the fight.

### The window

1. The finisher ends and the execute prompt appears next to the body.
2. At the same moment the nearest free bystander or NPC starts walking to the body to pull it away. He reaches it in a random 3 to 4 s, and a farther helper simply moves faster.
3. The move can be started until he reaches the body and starts pulling. If Player 1 presses the button before then, the move starts and finishes even if the helper arrives during the animation.
4. If Player 1 hits the approaching helper, he stumbles for about 1 s, which adds about 1 s to the window. The hit counts as a hit NPC under the normal join rules. A hit replacement bystander only stumbles.

### The move

- Player 1 crushes the driver’s head. For now, blood splatters and the head disappears. The effect is stylised and cheap, and a placeholder Mixamo clip is used until a better animation is chosen.
- The other attackers stand in shock and walk 2 steps back. A few random attackers (about 1 in 3 as a placeholder) play the scared animation. No driver or NPC attacks while this lasts.
- The move cannot be countered, interrupted by a driver, or used on the last driver.

### Rewards

- **Taunt refund.** Each successful execution takes 8 s off the 20 s taunt cooldown. If less than 8 s remain, the taunt is ready at once.
- **Power-up taunt.** If the taunt is already ready when an execution succeeds, the taunt is charged instead. When Player 1 next presses it, after the taunt animation, the driver or active NPC with the red glow (the one selected for the next attack) takes a devastating leg strike. Blood comes out and he falls. The strike counts as one strike toward his knockdown count (an NPC loses one health point). He has to be dragged away by a bystander or NPC before he is active again, as set out in the pulling section. The charge is used up when the taunt is pressed, and the normal 20 s cooldown follows.
- **Personality meter.** The first execution moves the meter to Dangerous, and each one adds more points (see the personality meter section).

### Gore and store rating

Head-crushing gore can push the age rating of the game to the highest tier on Google Play and the App Store. The current store rules have not been checked and must be checked before this effect is committed to. The effect stays stylised and cheap, and a gore on/off setting is added later.

| Value | Placeholder |
| --- | --- |
| Window | 3 to 4 s, random per body |
| Helper stumble when hit | 1 s |
| Taunt cooldown refund | 8 s per execution |
| Executions per fight | 5 at most |
| Attackers who play the scared animation | About 1 in 3 |
| Leg-struck enemy with no helper free | Gets up after about 8 s |

## Driver combo and the blue spark block

When a driver counters or blocks one of Player 1’s ordinary strikes, he has a 20% chance of following up with a combo. A blue spark above his head shows Player 1 the window to stop it: one press of the counter button in time blocks the whole combo.

- **When it can happen.** Only after a driver’s counter (30% of Player 1’s ordinary strikes) or block (20%). It does not follow strikes on a downed driver, finishers, or chained counter-strikes. It also does not follow the third driver’s 50% block-and-counter in the chain dodge. That last case is an assumption to confirm.
- **The combo.** 3 punches, each at half of the driver’s normal damage. The total is 22.5 for a Fat driver, 15 for Normal and 10.5 for Thin, on top of the counter hit itself.
- **The signal.** Right after the driver’s counter or block, a blue spark appears above his head. It is used only for combos, and it is different from the counter icon used for normal attacks. The window is 0.6 s, the same length as the normal counter window.
- **The answer.** Pressing the counter button inside the window blocks all 3 punches automatically. There is no counter strike after the block, and Player 1 cannot dash out of the combo. If the window is missed, all 3 punches land.
- **No reply.** A combo cannot be countered for a strike and cannot be chained.

| Value | Placeholder |
| --- | --- |
| Chance after a driver counter or block | 20% |
| Punches | 3, at half of the driver’s normal damage each |
| Blue spark window | 0.6 s |
| Combos per fight | About 6 to 7 with no block, about 3 to 4.5 once Player 1 can block |

## New driver attacks

Drafts 4 and 5 gave the drivers a light punch and a counterable heavy punch. Draft 6 adds three attacks that each need a different answer from Player 1, so the fight is not one counter button.

| Attack | Used by | Type | Player 1’s answer | Result if it lands |
| --- | --- | --- | --- | --- |
| Shoulder charge | Fat drivers only | Heavy, 0.8 s warning | Dash sideways. It cannot be countered. | 45 damage (triple a Fat driver’s 15), knocked back, Player 1 cannot attack for about 1 s |
| Double jab | Thin drivers only | Light, two quick punches | Counter after the first punch | 7 damage per punch, so 14 if both land |
| Grab and shove | All builds | Light, rare (about 10% of light attacks) | Dash away. It cannot be countered. | The driver’s normal damage and a short shove back (about 0.5 s without attacking) |

- **Heavy waves.** A Fat driver planned as a heavy attacker always uses the shoulder charge. Normal and Thin heavy attackers keep the counterable triple-damage punch from Draft 5. The shoulder charge takes one of the 3 shared attacker slots like any other attack.
- **Light waves.** About half of a Thin driver’s light attacks are the double jab. A light attack from any driver has about a 10% chance to be a grab and shove instead.
- **Own icons.** Each of the three attacks has its own warning icon, so Player 1 can tell by looking which answer is needed. The counter icon is not used for the shoulder charge or the grab.
- **No strike for dashing.** A successful dash earns no strike. The dash still re-targets the nearest driver in front, as before.
- **During the taunt.** While the taunt’s reckless period lasts, any attack can be countered and chained, including these three.
- **Not yet varied.** The Normal build gets no new attack of its own in Draft 6. More variety is a later draft.

## Personality meter

The personality meter is a number from 0 to 100 that tracks what Player 1 becomes: a civilian at the start, a criminal at the end. It has no effect on gameplay yet. It is saved so later drafts and missions can use it.

| Level | Meter range | How Player 1 gets there |
| --- | --- | --- |
| Civilian | 0 to 19 | Start of the game |
| Bad Civilian | 20 to 39 | Mostly rude choices before the snap |
| Cracked Civilian | 40 to 59 | The driver snaps and the fight starts |
| Dangerous | 60 to 79 | The first execution |
| Criminal | 80 to 100 | The finisher on the last driver, or the countdown reaching 0 |

### Before the snap

Every option before the snap moves the meter. It never goes below 0 and is capped at 39 until the snap.

| Option | Points |
| --- | --- |
| Calm reply (“Okay Okay”) | −1 |
| Snappy reply (“Thu”) | +4 |
| Offer cigarettes to the driver at a shop | −1 |
| “FOR YOU” only, or the driver option locked | +2 |
| Forced stop | +3 |

A conversation reply that times out counts as whichever reply the game picks at random.

### The snap and the fight

1. **The snap.** The meter becomes 40 plus half of the points collected before the snap (rounded down). It is 40 for a player who stayed calm and at most 58 for the rudest possible player.
2. **During the fight.** The meter never goes down. Only executions and the last finisher move it. Strikes, counters, normal finishers and the taunt do not.
3. **Executions.** Each execution adds 4 points, and the first one jumps the meter to at least 60. Executions cannot take the meter above 79, so they cannot reach Criminal.
4. **The ending.** The finisher on the last driver sets the meter to 100, which is Criminal. If the countdown reaches 0, the meter also goes to Criminal automatically. This is temporary and will be settled in the next draft.
5. **Defeat.** If Player 1 is defeated, the meter stays as it is and the game is over.

### What the player sees

The player sees only the level name, in the pause menu and as a short banner when the level changes. The number stays hidden. The game also saves two extra numbers for later drafts: the points collected before the snap and the number of executions, because every player ends the fight at 100.

| Player type | Before the snap | At the snap | After executions 1 to 5 | Last finisher |
| --- | --- | --- | --- | --- |
| Always calm | 0 (Civilian) | 40 | 60, 64, 68, 72, 76 | 100 |
| Typical mix (3 snappy, 2 calm, 3 FOR YOU, 2 offers) | 14 (Civilian) | 47 | 60, 64, 68, 72, 76 | 100 |
| Always rude (5 snappy, 5 FOR YOU, 2 forced stops) | 36 (Bad Civilian) | 58 | 63, 67, 71, 75, 79 | 100 |

## Health, damage and balance numbers

Draft 6 is clearly harder than Draft 5. At 50% counter success, Player 1 wins 79% of fights with unlimited time (99% in Draft 5), and 64% within the 180 s countdown. All numbers below are placeholders to be tuned after the combat tests.

### Damage to Player 1 (800 health)

| Source | Fat | Normal | Thin |
| --- | --- | --- | --- |
| Normal hit (every 3.2 s, 2.5 s, 1.8 s) | 15 | 10 | 7 |
| Heavy punch (triple) | 45 | 30 | 21 |
| Shoulder charge | 45 | not used | not used |
| Double jab, per punch | not used | not used | 7 |
| Grab and shove | 15 | 10 | 7 |
| Combo, per punch (half), 3 punches | 7.5 | 5 | 3.5 |

A hostile NPC hits for 6 about every 2.5 s. Allied NPCs have 30% of a driver’s health and hostile NPCs have 70%.

### Simulation results

Each cell is the share of fights Player 1 wins: within the 180 s countdown / with unlimited time. Each setting is 300 simulated fights, so the margin is about 3 points. “Counter success” is how often Player 1 counters or blocks correctly.

| Counter success | Draft 5 | Draft 5 plus the combo | Draft 5 plus the three new attacks | Draft 6 (combo and three new attacks) |
| --- | --- | --- | --- | --- |
| 30% | 27 / 40 | 21 / 26 | 16 / 24 | 12 / 13 |
| 40% | 55 / 86 | 49 / 67 | 41 / 64 | 34 / 45 |
| 50% | 80 / 99 | 78 / 97 | 66 / 89 | 64 / 79 |
| 60% | 93 / 100 | 94 / 100 | 84 / 97 | 81 / 95 |

- The three new attacks cost more than the combo, and the shoulder charge is the biggest cause.
- With the blue spark block, the combo happens 3 to 4.5 times per fight and costs about 45 to 80 health.
- In Draft 6, Player 1 is defeated in 87%, 55%, 21% and 5% of fights at 30%, 40%, 50% and 60% counter success.
- The 180 s countdown cuts off winnable fights, for example at 50% counter success (64% within 180 s against 79% with unlimited time). The countdown stays as a placeholder until the combat tests.

### What the simulation assumes

- A dash against the shoulder charge or the grab succeeds as often as a counter. A dash may be easier in play, which would raise the numbers.
- The three new attacks give no strike credit and no chain dodge.
- The simulation does not include the execution move, the taunt refund, the power-up leg strike or the helper timing. These help Player 1 or do not change the result, so the real fights are somewhat easier than shown.
- The easiest levers to adjust are the shoulder charge damage (45), the share of light attacks that are a grab (10%), and the combo chance (20%).

## HUD, audio and camera cues

Each new system gets one clear signal, so Player 1 always knows what to do and when.

### On screen

| Signal | When | Notes |
| --- | --- | --- |
| Execute prompt | From the end of the finisher until the helper reaches the body | Shown next to the body. Disappears when the helper starts pulling. |
| Helper walking in | During the window | The helper is visible as he walks toward the body, so Player 1 can judge the time left. |
| Blue spark | Right after a driver’s counter or block that starts a combo | Above the driver’s head, 0.6 s. Used only for combos. |
| Shoulder charge and grab icons | Warning before each attack (0.8 s for the charge) | Each has its own icon, different from the counter icon. |
| Taunt button | Always | The 20 s cooldown ring from Draft 5. An execution shortens it. A charged power-up taunt makes the button glow. |
| Personality banner | When the level changes | The level name only, shown briefly. The level is also shown in the pause menu. |

The red glow on the enemy Player 1 would hit next, the soft blue glow on allies, the backup call warning and the visible countdown all stay as in Draft 5.

### Audio

All audio is a placeholder. A missing file never crashes the game.

| Cue | Used for |
| --- | --- |
| `execute_crush` and `blood_splat` | The execution |
| `crowd_gasp` and `npc_scared` | The shock and the scared animation after an execution |
| `spark_zap` | The blue spark |
| `combo_hit` | Each combo punch |
| `charge_rush` | The shoulder charge |
| `grab_grunt` | The grab and shove |
| `leg_strike_crack` | The power-up leg strike |
| `level_sting` | The personality banner |
| `taunt_laugh` | The taunt (from Draft 5) |

### Camera

The execution has a short push-in on Player 1 and the body, lasting only as long as the move. The countdown keeps running during the execution window and the move. This is an assumption to confirm.

## Endings, out of scope and assumptions to confirm

The fight has three endings, and what happens after the first one is still open.

| Ending | What happens |
| --- | --- |
| The finisher on the last driver | The fight ends and the meter goes to Criminal. What follows (a victory moment, the countdown stopping, the police) is not decided yet. |
| The countdown reaches 00:00 | The police end the fight and the meter goes to Criminal automatically. This is temporary and will be settled in the next draft. |
| Player 1 is defeated | Game over. The meter stays as it is. |

### Out of scope for Draft 6

- More driver attack variety beyond the three new attacks, and a Normal-build attack of its own.
- The lock-on system, which the red glow prepares for.
- Environment and pick-up objects in the fight.
- Everything after the fight: a new auto, the victim card, arrest and escape, “cops are looking for you”.
- The custom taunt animation, the taunt stun length and proper audio.
- More bystander kinds.
- Gameplay effects of the personality meter.
- Rebalancing rage and tokens, and the real task list.
- Missions 2 to 5 and the other characters.

### Assumptions to confirm

These are my assumptions, not decisions.

1. The blue spark window is 0.6 s, the same as the normal counter window.
2. A driver’s combo does not follow the third driver’s 50% block-and-counter in the chain dodge.
3. A successful block of the combo gives no counter strike.
4. The power-up taunt also has the normal taunt effect (the stun, then the reckless period), with the leg strike added.
5. If an execution succeeds while the taunt is already charged, nothing extra is added.
6. A leg-struck enemy who is dragged away rejoins the fight from the roadside.
7. The shock after an execution lasts as long as the move and nobody attacks during it.
8. The countdown keeps running during the execution window and the move.
9. A Fat driver planned as a heavy attacker always uses the shoulder charge, about half of a Thin driver’s light attacks are the double jab, and about 10% of light attacks are a grab.
10. A hostile NPC has no block or counter and punches for 6 about every 2.5 s, as in Draft 5.
11. In the simulation a dash succeeds as often as a counter.

## Build milestones, worked examples and test checklist

Build Draft 6 in this order, testing each step in the Windows preview (F5) before starting the next.

1. **Waiting spots.** Bystanders and idle NPCs stand at the road edge or beside the autos with idle animations. An NPC who becomes active runs in and circles. Replacement bystanders walk in.
2. **Pulling.** A finished driver is dragged to the roadside by the nearest free helper. A normal knockdown is not pulled, and a free driver can still pick him up.
3. **Execution move.** The prompt, the 3 to 4 s window, the helper walking in, the move, and the shock reaction.
4. **Taunt refund and power-up.** The 8 s refund, the charged taunt, and the leg strike.
5. **Driver combo.** The 20% roll, the blue spark, the one-press block.
6. **New attacks.** The shoulder charge, the double jab, then the grab and shove, each with its own icon.
7. **Personality meter.** Points before the snap, the snap, executions, the ending, and the banner.
8. **Mobile check.** Run the Android Emulator with the full cast on screen.

### Worked examples

| Situation | What happens |
| --- | --- |
| An execution | The finisher ends at 0.0 s and the helper starts walking. He is 3.6 s from the body. Player 1 presses the button at 2.1 s and the move finishes at about 3.6 s as the helper arrives. The taunt had 14 s left and now has 6 s. The meter, at 47 after the snap, jumps to 60 (Dangerous). |
| A combo, blocked | A Normal driver counters Player 1’s strike (10 damage), and the 20% roll succeeds. The blue spark appears. Player 1 presses the counter button within 0.6 s and all 3 punches are blocked. |
| A combo, missed | The same combo, but Player 1 misses the window. All 3 punches land for 5 each, so 15 more damage. |
| A power-up taunt | The taunt is ready when an execution succeeds, so it is charged. Player 1 presses it, the taunt animation plays, and the driver with the red glow takes a leg strike. He falls, counts one strike, and a bystander drags him away. |

### Test checklist

- [ ] Waiting bystanders never circle Player 1, and a joining NPC runs in from his waiting spot.
- [ ] A replacement bystander walks in after an NPC joins, and he never joins the fight.
- [ ] Only a driver who faced the finisher is dragged away, and he stays out.
- [ ] A normal knockdown is never pulled, and a driver can pick him up.
- [ ] The execute prompt appears when the finisher ends and disappears when the helper starts pulling.
- [ ] The window is between 3 and 4 s, and a button press before the helper arrives finishes the move.
- [ ] Hitting the approaching helper adds about 1 s.
- [ ] Others stand in shock, step back twice, and a few play the scared animation.
- [ ] Each execution takes 8 s off the taunt cooldown, and a ready taunt becomes charged.
- [ ] The power-up taunt’s leg strike hits the glowing target, counts one strike, and the enemy is dragged away and returns.
- [ ] The combo follows a counter or block about 20% of the time, and the blue spark shows for 0.6 s.
- [ ] One counter press blocks all 3 combo punches.
- [ ] The shoulder charge cannot be countered and is only used by Fat drivers.
- [ ] ~~The double jab can be countered after the first punch.~~ (Removed by the designer.) The grab and shove can be countered in its warning (Player 1 shoves back).
- [ ] The grab and shove is rare (about 10% of light attacks).
- [ ] The meter shows the right level at the start, at the snap, after the first execution, and after the last finisher.
- [ ] The meter stays put when Player 1 is defeated, and goes to Criminal when the countdown reaches 0.
- [ ] The game stays smooth in the Android Emulator with all characters on screen. (Milestone 8: postponed by the designer.)

## As built: designer changes after Milestone 2 (2026-12-19)

- **The three new clips** are fixed in memory (`[d6_clips]`, `D5Rig.fix_clips`):
  - the stomp hits at 0.58 s, foot down;
  - the shoulder charge is cut to its run-up and a low lunge (0.99 s, hit 0.95 s, ending upright);
  - the grab and shove drops its still parts and pushes faster (1.23 s, hit 0.62 s).
- **Attackers spread out** (`D5Spacing`, `[d6_spacing]`). A group's spots are fixed from Player 1's facing: front, about 75° left and right, then back-left, back-right, behind. Each attacker takes the nearest free spot, goes round to it and swings there (within 30°, or after 2 s). Three attackers: front, left, right.
- **Milestone 3 (the execution move):** `D5Execution`, `[d6_execute]`.
  - The window opens when the finisher ends: a red EXECUTE prompt over the body, an EXECUTE button (G on the keyboard; R restarts the game). The helper takes hold only when a random 3–4 s is up (one already close stands by, a farther one walks faster); hitting him on his way adds 1 s.
  - Player 1 stomps from beside the head, on the side clear of the helper, and nothing can hit him meanwhile.
  - With gore on (a data switch, on for now), blood bursts, a pool stays and the head disappears.
  - The others are stunned, step back about 1 m, and about 1 in 3 look scared; they resume 0.4 s after the move.
  - The camera pushes in for the move. At most 5 per fight; never the last driver.
  - Interpretation: hitting the helper means a strike that lands, or a missed swing, with the helper right in front of Player 1 (Player 1's attacks snap to drivers, never to bystanders).
- **Milestone 4 (taunt refund and power-up):** `D5Taunt.on_execution`, `D6LegStrike`, `[d6_taunt]`.
  - Each execution takes 8 s off the cooldown (ready at once if less was left), or charges a ready taunt; the TAUNT button then shows a pulsing glow ring.
  - The power-up taunt plays as a normal one. **Designer change:** Player 1 glows orange with flames (`D6Flames`, `[d6_flames]`) from the press to the end of the effect, instead of the yellow glow and golden aura.
  - When its animation ends, Player 1 kicks the red-glow enemy (strike_front_kick); he bleeds and falls, counting one strike (an NPC loses one health).
  - No driver picks him up; a bystander drags him to the roadside, where he gets up and rejoins (alone after 8 s if nobody comes).
- **Milestone 5 (driver combo):** `D6Combo`, `[d6_combo]`.
  - After a driver's counter or block of an ordinary strike, 20% of the time: a blue spark above his head for 0.6 s while Player 1 is held (no dash out).
  - Counter inside it blocks all 3 punches (no counter strike).
  - Missed: 3 punches at half damage, 0.35 s apart, the first as the window ends.
  - Arena debug key: comma (every counter or block starts a combo).
- **Combo dodges (designer change):** combo punches aim at Player 1's head. A blocked combo is shown as head slips alternating left and right, bending from the waist (no guard), with a slight blur of his head; `[d6_combo]` slip_*, blur_*.
- **Milestone 6 (new attacks):** `D6Attacks`, `[d6_attacks]`.
  - Shoulder charge: Fat heavies; »» icon for 0.8 s from 4 m, then a straight rush; dash sideways; 45 damage, knocked back, 1 s lock.
  - Double jab: half of Thin lights; ×2 icon, first punch not counterable, second has the light spark; 7 each.
  - Grab and shove: 10% of lights; ‹ › icon for 0.6 s; dash away; normal damage, shove, 0.5 s lock.
  - During the reckless taunt no specials are picked (all attacks are ordinary and counterable) — interpretation.
  - Arena debug key: full stop cycles a forced kind.
- **Designer changes after Milestone 6:**
  - The double jab is removed.
  - The grab and shove can be countered: Player 1 shoves the driver back (no damage).
  - A shoulder charge never starts during Player 1's special moves, and during a charge Player 1 can't start a counter, finisher, taunt or execution.
  - A blocked combo plays in slow motion (60%, others slower) with a close-up on Player 1's head slips (`[d6_combo]` focus_*).
- **Designer changes (autos and opening):**
  - The ride auto is a navigation obstacle from the start.
  - Parked autos keep 2.0 m clear of it (that spot is skipped); the unstick nudge comes after 1 s.
  - Player 1's first strike on Driver A makes his hit-back a locked-on shoulder charge (any build) that stuns Player 1 until Driver A's call ends.
- **Player lunge (designer change):** a dash-in of 2 m or more to a target is a lunge whose blow is the attack combo's next strike (punch, kick…), timed to land on arrival; it always connects and counts as one strike. Nearer targets keep the old dash and strike (`[d6_lunge]`).
- **Taunt and charges (designer change):** the taunt can be used during a shoulder charge and calls it off; while the taunt is on (animation and effect) no shoulder charge happens, and Fat heavies are ordinary heavy punches.
- **Taunt cancels a charge (designer change):** the charging driver stops and is scared (npc_scared) or jeers back (npc_taunt), half and half (`[d6_attacks] taunt_scared_share`).
- **Opening charge vs taunt (designer change):** Driver A's opening charge is an exception: the taunt never cancels, delays or affects it.
- **Milestone 7 as built (personality meter):**
  - The `Personality` autoload, with the rules as in the section above.
  - A banner with a sting at each level change; a new pause menu (Esc or the II button) showing the level; saved to user://personality.cfg.
  - Executions follow the rule (+4, the first to at least 60, cap 79), so the "always rude" row is 62, 66, 70, 74, 78 rather than 63…79.
- **HUD icon (designer change):** the personality level is a coloured badge with rank chevrons beside the pause button; a level change pulses it with an up/down arrow (moves inside a level show nothing; number hidden).
- **Two-kick power-up (designer change):** the power-up taunt kicks two enemies, right leg (front kick) then left leg (roundhouse); same results, but the second is down 4 s instead of 8 s when nobody drags him.
- **Blood on every hit (designer change):** a tiny spray sized by the blow on every hit. Stains: hostile NPCs, allies and Player 1 get one per blow (at most 14); drivers get stains with each knockout, a few at the first, and are covered (face, hands, arms, legs, torso) at the last before the finisher. Off with gore = false (`[d6_blood]`).
