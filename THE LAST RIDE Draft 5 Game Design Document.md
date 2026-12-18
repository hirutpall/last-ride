# THE LAST RIDE: Draft 5 GDD (Combat)

Dec 18, 2026 · @Hiru

## Overview

Draft 5 keeps the Draft 4 fight and makes it more advanced: drivers now attack in waves of light and heavy attacks, five NPCs from the reinforcement autos can join either side, Player 1 gets a taunt, and the fight shows who is targeted and who is an ally. Everything outside the fight (road, rage, tokens, conversations, the snap) is unchanged. Draft 4 and earlier drafts are kept as restore points and are not edited.

**Terms.** Player 1 is the playable character. Drivers A to F are the six drivers; A is the original and always the Fat build. NPCs are the people who arrive in the five reinforcement autos besides the drivers. Hostile NPCs fight Player 1; allied NPCs fight the drivers. Bystanders are NPCs who are only watching.

**What changes from Draft 4**

| Area | Draft 4 | Draft 5 |
| --- | --- | --- |
| Driver attacks | Up to 3 drivers swing freely | Up to 3 attackers step in as a wave: light 60%, heavy 40%, with 1 s between waves |
| Heavy attack | None | Counterable, triple damage, 0.8 s warning |
| NPCs | None | One NPC per reinforcement auto. They can join either side, make a backup call and fight as allies |
| Bystanders | None | Always 5 bystander NPCs, replaced as they join |
| Taunt | None | A button that stuns the drivers during the animation, then makes them swing recklessly for about 5 s |
| Target feedback | None | A soft red glow on the targeted enemy and a soft blue glow on allies |
| Pulling a knocked-down driver | A driver helps him up and halves his time on the ground | NPCs pull him away without changing his time; a free driver picking him up still halves it. The last driver is never pulled |
| Attacker slots | 3, drivers only | 3, shared by drivers and hostile NPCs |

**What stays from Draft 4.** Player 1 at 800 health, the stick-direction targeting, the 8-move chain, dash, the single counter and chain dodge, driver builds (Fat, Normal, Thin and tall), driver counters (30%) and blocks (20%), strike counts that never reset (6, 5, 4, 3, then a finisher), the finisher with slow motion, no driver health bars, and the 180 s countdown (a placeholder to tune after combat tests).

**Reference.** The freeflow design follows the video *Recreating Batman Arkham’s Freeflow Combat* by Mix and Jam, including its one-driver-at-a-time attack cycle, which Draft 5 turns into waves.

## Designer decisions (2026-12-18, before building)

These override the text below wherever they differ.

1. **Draft 4's attack rules stay.** These Draft 4 rules all stay:
   - light attacks at 70% damage, with the spark;
   - a countered heavy knocks the first 2 drivers in its chain down at once;
   - heavy chains reach up to 4 drivers;
   - the other drivers freeze in slow motion during a heavy counter.

   **Triple damage and the 0.8 s heavy icon apply only while the taunt's effect runs.** For those 5 s, heavy attacks do triple the build's damage and show their counter icon for 0.8 s. The rest of the time, heavies behave as in Draft 4.
2. **Ending:** the police come once every driver **and every NPC still fighting** is out. The countdown still ends the fight at 0:00, and Player 1's defeat still brings the police.
3. **Timing:** Driver A's call lasts **3 s** and the autos arrive over **2 s** (Draft 4 used 2 s and 1 s).
4. **Animations:**
   - **Heavy punch:** uses the existing heavy `driver_punch`.
   - **NPC punch:** uses the existing light-attack punch.
   - **Designer downloads:** Player 1's taunt, the NPC idles (taunting, scared), dragging a driver and being dragged. See MIXAMO_ANIMATIONS.md, Draft 5. Stand-ins are used until they arrive.
5. **The Android Emulator run (milestone 11)** stays postponed unless the designer asks for it.
6. **Taunt reaction (designer change):** during Player 1's taunt animation, the drivers (and hostile NPCs) **do not look stunned**. **A few of them, chosen at random,** play the jeering `npc_taunt` animation back at him; the others look **a bit stunned**. Nobody attacks until it ends. How many jeer goes in the data file.
7. **NPC clothes (designer change):** the NPCs and bystanders are all **dressed in white** (shirt and trousers, in slightly different whites). Skin tones still vary.
8. **Taunt glow (designer change):** Player 1 gets a **soft yellow glow** from the moment the taunt starts until the taunt's effect ends (the animation plus the reckless period). Like the red and blue glows, it is a cheap outline or tint, never a full-screen effect.
9. **Taunt timing (designer decisions):**
   - The taunt clip plays **faster** (x2), and his **getting up** at its end faster still (x3), so it lasts about 3.1 s (`[d5_retime]`).
   - **No driver or NPC starts an attack until the taunt animation has finished.**
   - The taunt's **5 s effect timer starts only once the animation is over.**
*As built (Milestone 1):* the five new clips (`taunt`, `npc_taunt`, `npc_scared`, `drag`, `dragged`) are imported into the shared library with the Draft 4 ones (39 clips in all; the idles and drag clips loop, the taunt plays once; the designer's third taunt clip is 6.87 s long). Every clip plays on Player 1, the Fat, Normal and Thin builds and the new NPC model (`D5Rig`: the Normal shape, ordinary clothes from `[d5_npc_look]`, varied skin, sandals, no moustache). Check them in `scenes/test/d5_showcase.tscn`. Designer follow-ups: the NPCs are dressed in white; pulling is by the wrists, with the hands really meeting (`D5Drag`, `D5Reach`, `[d5_drag]`: the puller bends over, the driver's arms reach up to him, and the `dragged` body is lowered to the floor). Key D in the showcase shows two pulls.


## Technical rules and mobile limits

Godot 4, GDScript only, Mobile renderer. These are working rules for the build.

1. **Inspect the Draft 4 build first.** Build the Draft 5 additions in separate scenes and scripts so Draft 4 can be restored.
2. **One data file for every combat number** (wave chances, heavy multiplier, NPC health and damage, window lengths, cooldowns, slot counts). No numbers hidden in scripts.
3. **Modular parts that talk through simple signals:** the wave brain, the NPC manager, the backup call, the taunt, the target glow, the pulling rule, plus the Draft 4 parts (counter, chain dodge, knockdowns, finisher, camera, audio).
4. **One shared humanoid skeleton** for Player 1, the three driver builds and the NPCs, so every Mixamo animation plays on every character. Check a Mixamo clip on the Fat and Thin models first.
5. **Walking around obstacles uses Godot’s built-in navigation.** Parked autos are obstacles, with an unstuck nudge after 2 s.
6. **Debug keys** (Windows preview only): spawn the five NPCs, force a light or heavy wave, force an NPC to join, force a backup call, toggle the taunt cooldown, set Player 1 health, set a driver one strike from a knockdown, show attacker slots, show wave type, show glows.
7. **Audio files** go in the `audio` folder. A missing file must never crash the game.
8. **Keep a `DEVELOPMENT_LOG.md`** noting what each step changed and what was tested.
9. **Build in steps** (see the build milestones). Do not combine waves, NPCs and the taunt in one step.

**Mobile limits.** In the worst case the fight holds 6 drivers, 5 NPC fighters, 5 bystanders and Player 1: 17 characters, plus 5 parked autos. That is the heaviest scene so far.

| Part | Rule |
| --- | --- |
| Bystanders | A very simple low-detail model with walk, watch and pull animations only. No fighting logic. |
| NPC fighters | The simple NPC model with a small animation set; no knockdowns |
| Glows | A cheap outline or tint on the model, not a full-screen effect |
| Blur | Short limb trails only |
| Autos | Static props with simple bodies |
| Check | Run the worst case in the Android Emulator early, before adding more |

## Characters, models and glows

Player 1, the six drivers and the NPCs all share one humanoid skeleton and one animation set, with hands, arms, legs and feet in sandals. Player 1 and the drivers are unchanged from Draft 4.

**Driver builds** (unchanged)

| Build | Look | Fighting feel | Light attack (placeholder) |
| --- | --- | --- | --- |
| Fat | Bigger, heavier build | Heavy but mildly slow | Damage 15, a swing about every 3.2 s |
| Normal | The Draft 3 driver | Balanced | Damage 10, about every 2.5 s |
| Thin and tall | Thinner and taller | Fast but light | Damage 7, about every 1.8 s |

Driver A is always Fat; B to F get a random build. A heavy attack from any driver does triple that driver’s light damage. All drivers have dark skin and a heavy mustache, with realistic proportions.

**NPCs and bystanders**

- Five NPCs arrive in the five reinforcement autos, one per auto, besides the driver.
- NPCs share the simple human model: ordinary clothes, realistic proportions, one set of shirt colours. Hostile and allied NPCs use the same model.
- Replacement bystanders walk in from the road or nearby shops, on the same model. They never join the fight.
- NPCs and bystanders who are not attacking play a random idle animation: **taunting**, **a phone call** or **scared**. They pick a new one every few seconds. The phone-call idle must look different from the backup call, which also shows a warning icon above the NPC’s head.

**Glows**

| Glow | Who | When |
| --- | --- | --- |
| Soft red | The enemy Player 1 would hit next: the one picked by stick direction, or the nearest in front of the camera when the stick is untouched | Before and while Player 1 attacks; moves as the choice changes |
| Soft blue | Allied NPCs | For as long as they are on the battlefield |
| Soft yellow | Player 1 | From the start of his taunt until its effect ends (designer change) |

Both glows are a cheap outline or tint, never a full-screen effect. The red glow is groundwork for the lock-on system planned for a later draft. Bystanders get no glow.

*As built (Milestone 2):* `D5Glow` puts a soft additive tint (20% strength, a slow pulse; `[d5_glow]`) over the body. Red asks the same target choice as Player 1's strike every frame, so it always marks exactly who he would hit, and it stays on the struck driver during a strike. Blue and yellow are switched on per body (allies from Milestone 6, the taunt from Milestone 5). Red wins on a body that is also blue. Test it in `scenes/test/d5_arena.tscn`.

**Animations needed from Mixamo** (one shared set, played on all builds)

| Group | Animations |
| --- | --- |
| Idle and movement | Idle, circle left and right, step in and out, run, dash |
| Player 1 strikes | 8 or more mixed punches and kicks |
| Counter | Dodge back, counter-strike, chained counter-strike, auto-dodge |
| Taunt | Player 1’s taunt, and a stunned reaction for drivers during it |
| Driver attacks | A light punch and a heavy punch, by build |
| Driver defence | Block, counter-strike on Player 1 |
| NPC fighting | A simple punch, hit reaction, defeated |
| NPC idles | Taunting, phone call, scared, walk, run, pull a driver away |
| Reactions | Flinch, bigger stagger on a combo’s last strike, knockback at a knockdown, stunned |
| Knockdown | Fall, lie on the ground, get up, being pulled away, helping another driver up |
| Finisher | Player 1’s finisher and the driver’s reaction |
| Phone call | Driver A lunges back and makes the call; an NPC making the backup call |
| Defeated | Player 1, drivers and NPCs put out for good |

## Fight start, NPC arrival and the five bystanders

The fight starts as in Draft 4. The change is that each reinforcement auto also brings an NPC, and there are always five bystanders.

1. The snap ends and the 180 s countdown starts (a placeholder, tuned after the combat tests).
2. Player 1’s first strike (a counter counts) counts as strike 1 on Driver A.
3. Driver A lunges back and makes a phone call (about 3 s, invulnerable, always completes).
4. Five autos screech in over about 2 s and park in a line along the roadside. Each carries a driver and one NPC.
5. Drivers B to F get out and run in. The five NPCs get out and stand nearby as **bystanders**. All six drivers are in play about 5 s after the call starts.
6. The drivers circle Player 1 and attack in waves (see the next section).

**Five bystanders at all times**

- At any moment there are 5 bystander NPCs standing near the fight.
- When an NPC joins the fight, the bystanders drop to 4, and a **replacement bystander** walks in from the road or the nearby shops to make 5 again.
- Replacement bystanders can never join the fight. Only the five NPCs from the autos can join.
- All bystanders, including replacements, can pull a knocked-down driver away (see Counter, chain dodge, knockdowns and pulling).
- A bystander plays a random taunting, phone-call or scared animation while idle.

*As built (Milestone 6):* `D5Crowd` and `D5Npc`. When the autos park, one NPC (white clothes) gets out of each beside its driver and walks to a spot near the fight: round Player 1 at 7.5 m, spread out, clear of the parked autos, walking round them. Standing, he faces the fight and plays a random idle (`npc_taunt`, `phone_call`, `npc_scared`), a new one every 4–8 s. If the fight drifts 3 m from his spot he follows, and if Player 1 comes within 3.5 m he moves to a new spot. Once the NPCs are here there are always five bystanders: when one leaves (joining is Milestone 8; the arena's 5 key stands in), a replacement walks in from 18 m away along the road or from the shops side. Replacements can never join. Numbers in `[d5_crowd]`. Test it in `scenes/test/d5_fight_start.tscn` (Driver A, the call, the autos) or press 4 in `d5_arena.tscn`.

**Parking and getting unstuck.** The five autos park in a straight row along the roadside, with gaps wide enough to walk through. They are marked as obstacles and everyone paths around them using Godot’s built-in navigation. A character who has not moved for 2 s while trying to reach his target is nudged to the nearest clear spot.

| Situation | Result |
| --- | --- |
| Player 1 never attacks | Driver A attacks after about 3 s. No call is made, so no reinforcements arrive. |
| Player 1 stands next to a parked auto | Characters path around the auto |
| A character cannot find a route | He circles in place until a gap opens, then the nudge applies |

## Driver waves: light and heavy attacks

Drivers circle Player 1, moderately spread out, and attack in waves of up to three. Each wave is light 60% of the time and heavy 40% of the time.

**Circle and slots**

- Drivers circle Player 1 at a moderate distance and spread around him, not bunched on one side.
- At most **3 attackers** step in at once. The 3 slots are **shared** by drivers and hostile NPCs.
- The other drivers keep circling and wait for a free slot.

**Waves**

| Wave | Chance | Who attacks | Others |
| --- | --- | --- | --- |
| Light | 60% | Up to 3 drivers or hostile NPCs, all with light attacks | Retreat to the circle |
| Heavy | 40% | The heavy attackers planned for this wave, at least one | The rest of the wave’s members fall back to the circle |

- The game plans the heavy attackers for each wave at random before the wave starts, so any build can be heavy.
- When one driver starts a heavy attack, all planned heavy attackers move forward and the others fall back. When a light wave comes in, the reverse happens.
- Each attacker in a wave swings once. The next wave starts **1 s** after the last swing finishes.
- In a light wave, an empty slot is refilled about 1 s later from the waiting drivers.

**Heavy attack**

- It is counterable, like a light attack, and a successful counter works as before: the counter-strike counts as one strike on that driver and can complete a knockdown.
- It does **triple** the driver’s light damage (Fat 45, Normal 30, Thin 21).
- Its counter icon shows for **0.8 s**, longer than the 0.6 s of a light attack, so it is easier to read but costs a lot if missed.

*As built (Milestone 4):* `D5Reckless` is the taunt's effect (5 s, `[d5_reckless]`). While it runs, heavies do 3× the build's damage (Fat 45, Normal 30, Thin 21) and show their counter icon for 0.8 s; their wind-up is lengthened to 0.95 / 0.88 / 0.82 s (Fat / Normal / Thin) so the whole icon fits (Draft 4 heavies wind up in only 0.6–0.75 s). A swing keeps the numbers it started with, so a heavy started just before the effect ends still hits triple. Light attacks are unchanged. The taunt (Milestone 5) starts it once its animation has finished; the Draft 5 arena's 9 key starts it now.

**Drivers fighting back** (unchanged from Draft 4)

- Drivers counter 30% and block 20% of Player 1’s ordinary strikes, with no warning cue.
- They cannot block or counter Player 1’s counter-strikes (except the third chained driver’s 50%), strikes on a downed driver, or finishers.
- A driver who is down, getting up, stunned or being picked up cannot counter or block.

*As built (Milestone 3):* `D5Brain` (built on the Draft 4 brain, which still hands out the 3 slots and the 4th chain slot) sends the waves. A wave's members are the slot holders free to attack. A light wave sends them all in with light attacks (the Draft 4 0.1 s light gap still spaces the wind-ups). A heavy wave plans each member heavy with 60% (at least one) before it starts; the heavies step in 0.25–0.6 s apart and the others fall back to the circle. Each member swings once, and the next wave starts 1 s after the last swing. Drivers no longer attack on their own rhythm; only the extra chain attacker can, and he comes in heavy. Numbers in `[d5_waves]`. Debug keys 7 / 8 force the next wave light / heavy.

## Player 1 controls, the taunt and the target glow

Player 1 keeps the Draft 4 freeflow controls and gains a taunt button.

| Control | What it does |
| --- | --- |
| Left stick | Moves Player 1; its direction relative to the camera also picks the target |
| Attack (tap) | Glides to the chosen enemy and strikes (8 or more mixed punches and kicks). With the stick untouched, he picks the nearest enemy in front of the camera. |
| Counter | Pressed while a counter icon shows above an attacker; dodges back, then counter-strikes |
| Dash | A quick burst in the stick direction that ends facing the nearest enemy in front |
| Taunt | New. Plays the taunt animation and a laugh, then makes the drivers swing recklessly. 20 s cooldown. |

**Taunt, step by step**

1. Player 1 presses the Taunt button. The button greys out and a cooldown ring starts (20 s).
2. His taunt animation plays (from Mixamo) with the `taunt_laugh` sound. A placeholder length of about 2 s applies until the real clip is chosen.
3. For that whole animation, **all attacks by drivers and NPCs stop** and the drivers **look stunned**.
4. When the animation ends, the taunt effect starts and lasts about **5 s**. The drivers swing recklessly. The counter icon changes meaning: **any attack can be countered and chained**, including attacks that normally show no icon.
5. The counter window keeps its normal length unless playtesting says otherwise.
6. When the effect ends, normal waves resume.

The taunt is for Player 1 only; drivers do not taunt in Draft 5.

*As built (Milestone 5):* `D5Taunt` (E or the TAUNT button, right side between COUNTER and DASH, greyed out with a shrinking cooldown ring). Only when he is free and the 20 s cooldown (which starts at the press) is over. His sped-up taunt clip plays once (about 3.1 s) and he glows soft yellow. Attack, dash and counter do nothing meanwhile. During the animation the brain holds its waves, any attack under way is called off (a punch on its way hits nothing), 1 or 2 random drivers jeer back with `npc_taunt` and the others play the stunned clip slowed to 0.6 (a bit stunned); a driver who gets up meanwhile joins the stunned ones. When the animation is over, the 5 s effect (`D5Reckless`) starts and the first wave comes 0.3 s later. **Interpretation of "any attack can be countered and chained":** during the effect every wave is a full heavy wave, so every attack shows the 0.8 s icon and can join a chain (`[d5_taunt] reckless_all_heavy`; false gives normal 60/40 waves). Waves come 0.6 s apart during the effect. The yellow glow ends with the effect. Numbers in `[d5_taunt]`. Debug key 0 turns the cooldown off. The laugh comes with the audio (Milestone 10).

*Designer change (after Milestone 5):* from the press until the effect ends Player 1 also has a **golden aura**: a pulsing gold ring on the ground round him (it brightens and swells about 1.2 times a second) with gold sparks rising that surge on each beat (`D5Aura`, `[d5_aura]`). Pressing Taunt also **pushes the attackers back**: each within 4 m slides 1 m straight away from him over 0.3 s (`[d5_taunt]` push_radius / push_distance / push_time).

**Target glow.** The enemy Player 1 would hit next shows a soft red glow, chosen by stick direction or, with no input, the nearest enemy in front of the camera. The glow moves as the choice changes and shows before he presses Attack. Allied NPCs show a soft blue glow while they fight. Both are a cheap outline or tint (see Characters, models and glows).

**Unchanged from Draft 4.** The 8-move chain, the lunge (about 5 m, a placeholder), hit reactions, impact effects (flash, small shake, a tiny freeze on heavy hits), and the stylised blur trails on strikes, dashes and counter-strikes.

## NPC system: joining, backup call and allies

The five NPCs from the reinforcement autos start as bystanders. They can join the fight against Player 1 or on his side, under the rules below.

**NPC stats**

| Kind | Health | Damage | Notes |
| --- | --- | --- | --- |
| Hostile NPC (fights Player 1) | 70% of a driver’s health, about 13 strikes | 60% of a driver’s damage, so 6 against a Normal driver’s 10 | Shares the 3 attacker slots with drivers |
| Allied NPC (fights the drivers) | 30% of a driver’s health, about 6 strikes | The same as a hostile NPC | Soft blue glow. Stays for as long as his health lasts |

NPCs have a simple health pool and no knockdowns. When it runs out, the NPC is out for the rest of the fight. They do not block or counter. A hostile NPC attacks with a light punch about every 2.5 s.

**How NPCs join against Player 1**

1. **Hit by mistake.** If Player 1 hits an NPC who is pulling a driver away, that NPC joins against Player 1.
2. **Random join.** After at least two drivers have faced finishers, a bystander NPC may join against Player 1 at random.

**How NPCs join Player 1’s side.** If two or more NPCs are fighting against Player 1, there is an **80%** chance that one NPC joins against the drivers, and then a **40%** chance that one more does.

**Replacing bystanders.** Each NPC who joins either side is replaced by a bystander who walks in from the road or nearby shops, so there are always 5 bystanders. Replacements never join the fight. Only the original five NPCs can join.

**Backup call** (only the first NPC to join the fight)

1. The first NPC to join against Player 1 first makes a call. A warning icon appears above his head for **3 seconds**.
2. If Player 1 **hits him inside the 3 s**, the call fails: no one else joins, and he continues fighting.
3. If Player 1 does **not** hit him in time, the call succeeds and **another NPC joins against Player 1 instantly**.
4. No other NPC makes a backup call in Draft 5.

**Allies and enemy attention.** About 1 in 4 enemy attacks target an ally instead of Player 1, so allies share the damage and can fall. Allies strike the drivers.

**Bystanders** never join and have no health. They stand near the fight, play a random taunting, phone-call or scared animation, and pull knocked-down drivers away. More kinds of bystander come in a later draft.

| Situation | Result |
| --- | --- |
| The first NPC joins and Player 1 hits him within 3 s | The call fails and he keeps fighting alone |
| The first NPC joins and Player 1 is busy for 3 s | A second NPC joins instantly |
| Two NPCs are fighting Player 1 | 80% that one NPC changes to Player 1’s side, then 40% that another does |
| An NPC runs out of health | He is out for the rest of the fight. His replacement bystander already walked in when he joined |

*As built (Milestone 8):* `D5Joins`. A hostile NPC (`D5Enemy`) is a Draft 4 driver with the NPC's white look: he shares the attacker slots and the waves, is out after 13 strikes with no knockdowns, never blocks, counters or gets a finisher, and his punch is the light one at 60% of a Normal driver's damage (6). In heavy waves he comes in light after the heavies. Player 1 targets him like a driver (red glow). "Drivers left" does not count him, but the police only come once all drivers **and** hostile NPCs are out. An ally (`D5Ally`, blue glow) runs to the nearest standing driver and punches him every 2.5 s (0.5 s wind-up, 1.1 m reach); each punch that lands is one strike on that driver's count. He is out after 6 blows. About 1 in 4 wave attacks (`ally_target_share` 0.25) go at the nearest standing ally instead of Player 1; those show no counter icon or spark. The 80% / 40% ally roll happens once, the first time two NPCs fight against Player 1. A random join is rolled every 10 s at 25% once two drivers have faced finishers. **Interpretation:** the GDD gives no rate for the random join; 25% every 10 s is my pick and is in `[d5_npc]`. Only the original five can join; each one who does is replaced. Numbers in `[d5_npc]`. The backup call is Milestone 9. Debug keys 5 / 6: a bystander joins against / with Player 1.

*As built (Milestone 9):* the backup call. The first NPC to join against Player 1 (whichever way he joins) stops where he is, takes out his phone and calls for 3 s; any punch of his already on its way is called off. A red **!** inside a red ring that runs down over the 3 s floats above his head (`D5CallWarning`), drawn on top of everything, so it can't be mistaken for a bystander's phone-call idle. Unlike Driver A he **can** be hit while calling. Player 1's first strike that lands stops the call: it fails and he fights on. If no strike lands in time the call succeeds and another NPC joins against Player 1 at once (one dragging a body drops it if no one else is free). He doesn't attack during the call. Only the first NPC of a fight calls. `D5Joins` signals `backup_call_started` / `backup_call_ended` for the audio (Milestone 10). Numbers in `[d5_backup]`. **Draft 5 timing (decision 3):** in the Draft 5 scenes Driver A's call now lasts 3 s and the autos arrive over 2 s (`[d5_call]`); the Draft 4 game keeps 2 s + 1 s. Debug key **-** forces a backup call.

## Counter, chain dodge, knockdowns and pulling

The counter, chain dodge and knockdown schedule are unchanged from Draft 4. The pulling rule is new.

**Counter and chain dodge**

- A counter icon shows above a preparing attacker (0.6 s for a light attack, 0.8 s for a heavy one). Pressing Counter then dodges back and counter-strikes him.
- After a dodge, the window restarts after each dodge (about 1.2 s in total), and a second and third attacker inside it are auto-dodged.
- Counter-strikes cannot be blocked or countered. Each driver hit gets one strike on his own count. The third driver’s counter-strike has a 50% chance of being blocked and countered, costing Player 1 that driver’s damage.
- During a taunt effect, any attack can be countered and chained.
- Pressing Counter with no icon does nothing and has no penalty.

**Knockdowns** (same for all six drivers)

| Knockdown | Strikes needed | Total so far |
| --- | --- | --- |
| 1st | 6 | 6 |
| 2nd | 5 | 11 |
| 3rd | 4 | 15 |
| 4th | 3 | 18 |
| 5th (finisher) | 1 finisher move | 19 |

Strike counts belong to each driver and never reset; counters count as strikes. A driver lies on the ground for 4 s, then takes 1 s to get up. A waiting driver or hostile NPC takes his attacker slot about 1 s later. After the 4th knockdown and get-up, a finisher-ready icon shows. The finisher lasts 2.0 s, stuns the other drivers, zooms in with slow motion and pauses the countdown, and Player 1 regains 15 health.

**Pulling a knocked-down driver away**

- Bystander NPCs, including replacements, drag a knocked-down driver back into the circle or a little away from it. Pulling away does **not** change his time on the ground.
- Hitting an NPC by mistake while he pulls makes him join against Player 1.
- **The last driver is never pulled.** He stays where he fell and Player 1 can always hit him on the ground.
- With one driver left, the time on the ground is 2 s instead of 4 s.

**Picking a driver up**

- A free driver (one not in the current wave) can pick up a knocked-down driver. This **halves** the time on the ground (4 s to 2 s), as decided in Draft 4.
- Only drivers pick up. NPCs only pull away, and they do not pick up.
- Player 1 can stop it by hitting the helper. No driver helps after a finisher or a full knockout.

*As built (Milestone 7):* `D5Pulling`. When a driver goes down, with 70% chance the nearest standing bystander (an original NPC or a replacement) who can reach him in time runs over, swings him round by the wrists and drags him (`D5Drag`, hands really meeting). **Designer change:** he drags him towards the road, the outermost circle (where the bystanders stand) or the nearest other bystander, picked at random. Pulling never changes the time on the ground. At the 0.32 m/s drag speed that is about 0.5–0.9 m in the time he has. The bystander lets go just before the get-up, which plays from the lying pose. The last driver is never pulled. A driver picking him up wins (the bystander lets go, and the time is halved as in Draft 4). A Player 1 strike that lands while a pulling bystander is right in front of him (1.6 m, 50° either side) hits him too, and he joins against Player 1 (fighting comes at Milestone 8). Numbers in `[d5_pull]`. In the Draft 5 arenas the drivers use the Draft 5 rig, so their arms can reach. Debug key I knocks the nearest driver down and sends a bystander to pull him.

*Designer change (after Milestone 7):* bystanders now only drag **dead** bodies: a driver put out by his finisher, or a hostile NPC out of health. A driver who is only knocked down is left to the drivers, who pick him up as in Draft 4. Every dead body is pulled: the nearest free bystander runs over, swings it round by the wrists and drags it all the way to the nearest other bystander (0.7 m/s, stopping 1.2 m from him). If no one is free, the body waits for the next free bystander. The hit-by-mistake rule still applies while he drags. Debug key I now puts the nearest driver out.

*Designer change, the circle:* the drivers keep a circle round Player 1, spread evenly: slot holders on a 2.8 m ring, the others on a 4.8 m ring, at equal angles, each ring turning slowly (`[d5_circle]`; see the development log for the spacing calculation).

## Health, damage and balance numbers

Player 1 starts with **800 health**. Every value goes in the one data file and is a starting point for playtesting.

| Setting | Value |
| --- | --- |
| Player 1 health | 800 |
| Attacker slots (drivers and hostile NPCs) | 3 |
| Wave type | Light 60%, heavy 40% |
| Gap between waves | 1 s |
| Light attack damage | Fat 15, Normal 10, Thin 7 |
| Heavy attack | Triple damage, 0.8 s counter warning |
| Light attack counter warning | 0.6 s |
| Driver counters / blocks a Player 1 strike | 30% / 20% |
| Counter window restart in a chain | about 1.2 s in total |
| Third chained driver blocks and counters | 50% |
| NPC damage | 60% of a driver’s (6 against Normal 10) |
| Hostile NPC health | 70% of a driver’s, about 13 strikes |
| Allied NPC health | 30% of a driver’s, about 6 strikes |
| Enemy attacks that target an ally | about 1 in 4 |
| Allies appear (two or more hostile NPCs) | 80%, then 40% for one more |
| Backup call window | 3 s |
| Taunt animation / effect / cooldown | about 2 s / 5 s / 20 s |
| Time on the ground | 4 s (2 s with a driver picking him up, 2 s for the last driver) |
| Health regained per driver put out | +15 |
| Finisher | 2.0 s, countdown paused |
| Countdown | 180 s (placeholder) |

**Simulated win chance** (800 health; waves with a 1 s gap, NPCs, the backup call, allies and the taunt used; a 2 s taunt stun):

| Player 1 counter success | Draft 4 (for comparison) | Draft 5 within 180 s | Draft 5 with unlimited time | Typical time |
| --- | --- | --- | --- | --- |
| 30% | 21% | 27% | 40% | about 169 s |
| 40% | 77% | 55% | 86% | about 169 s |
| 50% | 98% | 80% | 99% | about 161 s |
| 60% | 100% | 93% | 100% | about 150 s |

- Draft 5 is about as winnable as Draft 4 if the countdown is ignored, but it runs longer, so the 180 s countdown cuts off some winnable fights. It is tuned after the combat tests.
- NPCs make the fight longer more than harder. The taunt is a strong tool: at 40% counter success it roughly doubled the win chance in an earlier run.
- The backup call barely changes the result. A 3 s or 4 s window, or the player responding 50% to 90% of the time, moves the win chance by under 5 points.

**Assumptions in the simulation.** Player 1 lands about 0.7 strikes per second, about 25% of enemy attacks are interrupted, a wave has 3 attackers in a light wave and heavy members at 60% each, an NPC hit by mistake while pulling is a 15% chance, and a random NPC join is a 25% chance every 10 s after two finishers. These are guesses.

**Tuning knobs.** If it is too hard: raise Player 1 health, raise the heal per driver, lengthen the counter windows, shorten the gap between waves, or lower the driver counter and block chances. If too easy, do the opposite.

## Audio cues, HUD and camera

**Audio.** All earlier cues stay. Draft 5 adds the cues below to the `audio` folder. The file names are proposals.

| File name | Plays when |
| --- | --- |
| `taunt_laugh` | Player 1 taunts (a placeholder laugh clip for now; proper audio comes in a later draft) |
| `taunt_stun` | The drivers are stunned during the taunt animation |
| `wave_advance` | A wave steps in to attack |
| `heavy_warning` | The heavy attack’s counter icon appears (0.8 s) |
| `heavy_swing`, `heavy_hit` | A heavy punch swings and lands |
| `npc_join` | An NPC joins the fight against Player 1 |
| `npc_call` | The first NPC makes the backup call (the warning above his head) |
| `npc_call_fail` | Player 1 hits the caller in time |
| `npc_call_success` | The call succeeds and another NPC joins |
| `ally_join` | An NPC joins Player 1’s side |
| `npc_hit`, `npc_out` | An NPC is hit, and is put out |
| `bystander_arrive` | A replacement bystander walks in |
| `pull_away` | A knocked-down driver is pulled away |
| `target_switch` | The red target glow moves to a new enemy (a light tick) |

Rules: effects channel, a limit on how many attack sounds play at once, a missing file is skipped quietly and logged, short cues as mono `.wav` or `.ogg`.

*As built (Milestone 10):* `D5Audio` plays every cue above, on top of all the Draft 4 cues. `taunt_laugh` is the designer's recording (1.7 s). The rest are placeholders made by `scripts/tools/make_placeholder_sounds.gd` (drop a real recording into `audio/` under the same name to replace one; the tool never overwrites). How they trigger: `taunt_stun` with the laugh when the drivers react; `wave_advance` when a wave starts; `heavy_warning` when a heavy's 0.8 s icon appears during the taunt effect (outside it Draft 4's `counter_warning` plays); `heavy_swing` just before a heavy blow (it shares Draft 4's limit of 3 attack sounds at once); `heavy_hit` when a heavy lands on Player 1; `npc_hit` / `npc_out` for hostile NPCs and allies; `pull_away` when the bystander starts dragging a body; `target_switch` when the red glow moves, at most one tick per 0.12 s (`[d5_audio]`).

*In the real game (2026-12-18):* after the snap the real game now plays the Draft 5 fight (`D5Session`, `[draft5] fight = true`; false brings back Draft 4). It includes every part above. Keys: F attack, Q counter, Space dash, E taunt, plus Draft 4's debug keys N (autos now), P (clock -10 s) and L (health). The Draft 5 test arenas keep the other debug keys.

**HUD**

| Element | Where | Notes |
| --- | --- | --- |
| Player 1 health bar | Top left | The only health bar (800) |
| Countdown | Top centre | 180 s placeholder, paused during each finisher |
| “Drivers left: N” | Top right | Drivers not yet out for good |
| Combo counter | Near the health bar | Display only |
| Counter icon | Above the attacker | 0.6 s for light and 0.8 s for heavy attacks. During a taunt it shows above every attacker |
| Backup-call warning | Above the calling NPC’s head | A 3 s ring |
| Taunt button | Right side | A cooldown ring over 20 s; greyed out until ready |
| Attack, Counter and Dash buttons | Right side | Placeholder layout |
| Red / blue glows | On enemies and allies | See Characters, models and glows |
| Left stick | Left side | Movement and target choice |
| End screen | Full screen | Shown when the police arrive |

There is no HUD cue for a driver’s block or counter, by design.

**Camera.** Fully automatic like Arkham, close behind Player 1, pulling back as the crowd grows, with manual turning by dragging on the right side of the screen. It pushes in on counter-strikes and takedowns, and zooms in with slow motion on each finisher. Camera numbers are placeholders for the data file.

## Endings, out of scope and assumptions to confirm

**Endings in Draft 5**

- Player 1 is defeated: the police arrive and the game ends (for now).
- The countdown reaches 00:00: the police arrive and the mission ends.
- All six drivers put out: **not decided.** For Draft 5 the fight carries on until 00:00. Any NPCs still fighting do too.

**Out of scope.** The lock-on system (only its red glow is in this draft), more kinds of bystander, more variety in driver attacks, drivers taunting, proper audio, pick-up weapons, grab and throw, environmental moves, the victim card, the new auto, arrest and escape, rebalancing rage and tokens, real tasks and the skipped-stop-zone rule, and other characters and abilities.

**Assumptions to confirm.** These are mine, not your decisions yet:

- “NPCs have 60% damage” means 60% of a driver’s damage (6 against a Normal driver’s 10).
- A hostile NPC attacks with a light punch about every 2.5 s, and NPCs never block or counter.
- A hit by mistake while pulling is a 15% chance per pull; a random NPC join is a 25% chance every 10 s after two finishers.
- A heavy wave contains each planned member as heavy with a 60% chance, and at least one.
- A successful counter on a heavy attack gives one strike, like any counter.
- The backup call applies to the first NPC to join against Player 1; he stands still and vulnerable while he calls.
- Only the five NPCs from the autos can join; replacement bystanders cannot.
- During a taunt the counter window keeps its normal length, and the 2 s taunt animation is a placeholder.
- Any attack counts as counterable during a taunt, including NPC punches.
- NPC pulling is only movement. A free driver picking up a downed driver still halves his time, whether or not an NPC also pulls him.
- All bystanders, including replacements, can pull.
- The red glow also shows on hostile NPCs, and the blue glow stays on allies for as long as they fight.
- The waves, the NPC joins and the taunt are balanced only in a simple simulation. The first test will correct them.
- The 17-character worst case needs a performance check in the Android Emulator.

## Build milestones, worked examples and test checklist

**Build order.** Test each step in the Windows preview before starting the next.

1. Check that Mixamo animations play on the shared skeleton for Player 1, the three driver builds and the NPC model.
2. The target glows: red on the chosen enemy, blue on allies.
3. The wave brain: circling, three slots, light and heavy waves with the 1 s gap.
4. The heavy attack: triple damage and the 0.8 s counter icon.
5. The taunt: button, cooldown ring, animation, stunned drivers, then the 5 s reckless effect.
6. The five NPCs arriving in the autos, the bystander idles, and the always-five bystanders with walk-in replacements.
7. Pulling a knocked-down driver away, the last-driver rule, and a free driver picking up a downed driver.
8. NPCs joining either side, health and damage, and the 80% and 40% ally rules.
9. The backup call with its 3 s window.
10. Audio wiring, including the placeholder laugh.
11. An Android Emulator performance run with 17 characters and 5 autos.

**Worked examples**

*Heavy wave.* The game picks a heavy wave with Drivers A (Fat), C (Thin) and E (Normal). It plans A and E as heavy. A, then E, move forward while C falls back to the circle. A’s heavy punch shows a 0.8 s counter icon. If Player 1 misses it, he takes 45 damage; if he counters, A gets one strike.

*Taunt.* Player 1 presses Taunt. All attacks stop and the drivers look stunned for the 2 s animation while the laugh plays. Then the drivers swing recklessly for 5 s, every attack shows a counter icon, and a chain of two or three counters is likely. The button cools down for 20 s.

*Backup call.* The first NPC joins against Player 1 and a warning ring appears above his head. If Player 1 hits him in 3 s, no one else joins. If Player 1 is busy and does not, a second NPC joins instantly.

*Last driver.* Only Driver F is left. He falls after a strike. No one pulls him away, and Player 1 hits him on the ground for 2 s, so the next finisher comes quickly.

*Driver pick-up.* Driver B is knocked down. A free driver picks him up, so his 4 s on the ground becomes 2 s. A bystander also pulls him a little away from the circle, which does not change that time.

**Test checklist**

- [ ] The red glow follows the stick direction, or the nearest enemy in front when the stick is untouched.
- [ ] Allied NPCs show a blue glow for as long as they fight.
- [ ] Drivers circle Player 1, spread out, and at most 3 enemies attack at once.
- [ ] About 60% of waves are light and 40% are heavy, and the heavy attackers move forward while the others fall back.
- [ ] A heavy attack hits for triple damage and its counter icon shows for 0.8 s.
- [ ] The taunt stops all attacks and stuns drivers during its animation, then the drivers swing recklessly for about 5 s.
- [ ] The taunt cooldown ring runs 20 s and the laugh plays.
- [ ] The five NPCs arrive with the autos and the bystander count is always 5.
- [ ] Replacement bystanders walk in from the road or shops and never join the fight.
- [ ] Bystanders and idle NPCs play random taunt, phone-call and scared animations.
- [ ] The last driver is never pulled and can always be hit on the ground.
- [ ] Pulling a driver away does not change his time on the ground; a driver picking him up halves it.
- [ ] Hitting an NPC by mistake while he pulls makes him join against Player 1.
- [ ] After two finishers, NPCs can join against Player 1 at random.
- [ ] With two or more hostile NPCs, allies join at 80% then 40%.
- [ ] The first NPC to join makes a backup call; hitting him in 3 s stops a second NPC from joining.
- [ ] Hostile NPCs have about 13 strikes of health, allies about 6, and NPC damage is 60% of a driver’s.
- [ ] The countdown starts at 180 s and the police arrive at 00:00.
- [ ] Every audio cue plays, and a missing file does not crash the game.
- [ ] The Android Emulator run stays smooth with 17 characters and 5 autos. *(Postponed by the designer on 2026-12-18: "we will do later".)*
