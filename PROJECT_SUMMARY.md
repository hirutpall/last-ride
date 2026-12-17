# THE LAST RIDE — project summary (state at Draft 3, Milestone 7)

Paste this into any AI assistant to discuss the game. It describes what is built **now**; the design documents in the project hold the full rules.

---

## 1. What the game is

**THE LAST RIDE** is a short mobile action game set in Bengaluru.

- **The player:** "Player 1", a passenger in a self-driving auto-rickshaw.
- **The ride:** the auto drives down one long road past cigarette shops. The player can ask to stop, buy cigarettes for himself or for the driver too, and answer the driver's chatter.
- **Rage:** every choice raises or lowers the **driver's rage**.
- **The snap:** at rage 100 (or the 5th stop) the driver **snaps**. He floors it, brakes hard onto the roadside, and both get out.
- **The fight:** a **freeflow melee fight**, in the spirit of rhythm-based brawlers: lunging strikes, counters on a warning icon, dodge rolls, an automatic camera. The driver phones his friends and **five more auto drivers** arrive.
- **The end:** the fight ends when the **police** arrive.

**Platform and art:**
- Android phone, landscape, touch-first. Keyboard equivalents exist for testing on Windows.
- All art is grey-box or blocky placeholder. The characters are jointed box humanoids with code-made animations.

## 2. Technology and project rules

**Engine and setup:**
- **Godot 4.8**, **GDScript only**, Mobile renderer.
- Developed on a Windows laptop by a beginner designer working with an AI coding assistant.
- Version control: git (local, via GitHub Desktop).
- Tags `draft-1`, `draft-2` and **`draft-3-m7`** (this state).
- Backups (git bundle + zip) are in `C:\game DeV\LAST RIDE\backups\`.

**Working rules:**
- **Every gameplay number lives in one data file, `data/draft3.cfg`**, read at start-up by the `Config` autoload (`Config.value("section", "key")`). No numbers are buried in scripts.
- Modular systems, one job per script. New Draft 3 systems are in separate scripts, so Draft 2 still works.
- Placeholder art, built in code where possible.
- Debug keys for every system (GDD "working rule 8").
- `DEVELOPMENT_LOG.md` records every milestone: what was built, tested and decided.
- Design documents in the repo: `THE LAST RIDE Draft 1/2/3 Game Design Document.md`.
- Commits happen only when the designer asks.

## 3. Draft history

| Draft | What it added | Status |
| --- | --- | --- |
| Draft 1 | Road blockout, self-driving auto, rage and token meters, stops, one shop visit, confrontation, a simple one-on-one fight, 60 s police timer | Done, tag `draft-1` |
| Draft 2 | 1,750 m road, five shops, conversations, the snap, a better one-on-one fight, audio cues (code-made placeholder sounds) | Done, tag `draft-2`. Its Android Emulator test was postponed. |
| Draft 3 | The freeflow fight against six drivers (replaces the one-on-one fight) | **Milestones 1–7 done** (tag `draft-3-m7`). Milestone 8 (audio wiring) and 9 (Android Emulator) remain. |

## 4. The ride (Draft 2 rules, still in use)

### Road and auto
- **Road:** 1,750 m long and straight, with an end barrier.
- **Lanes:** traffic keeps left. A paved shoulder runs the whole left side, and a 20 m clear strip beside the road allows a fight anywhere.
- **The auto:**
  - It drives itself at **15 m/s** in the left lane; the player never steers.
  - It pulls onto the shoulder to stop at shops.
  - It stops 4 m before the barrier.
- **Shops** at 250, 550, 850, 1150 and 1450 m.
  - Each has a **stop zone** 70 m long ending at the shop (180–250, 480–550, …).
  - STOP is only offered inside a zone.

### Meters
- **Rage:** starts at 30, range 0–100.
  - At **70+** the driver refuses a STOP; the player may then **FORCE STOP** (+5 extra rage).
  - At **100** the snap/confrontation starts.
  - Until shop 1 is done, rage is capped at 99.
- **Tokens:** start at 10, range 0–100.

### Stops and shops
- The 1st–5th STOP add **+5, +10, +15, +20, +25** rage.
- **The 5th STOP always starts the fight.**
- Driving through a zone without stopping adds **+15, +20, +25, +30, +35**. That is never cheaper than stopping.
- Leaving zone 5 without stopping also starts the fight. So every ride reaches the fight by zone 5 at the latest.

**At a shop:**
- A choice wheel offers:
  - **"Buy Cigarettes FOR YOU"**: +10 rage.
  - **"Buy for You and Auto Driver"**: −5 tokens, −5 rage. It is locked below 5 tokens.
- The player walks about 9 m to the counter, presses CONFIRM, then walks back and gets in.
- Waiting without confirming adds **+1 rage every 3 s**.
- If rage hits 100 at a shop, the fight starts there.

### Conversations
- **Five talks per ride:** at 100 m, then 120 m after each of shops 1–4 (370, 670, 970, 1270 m). They happen whether or not the player stopped.
- **The exchange:**
  - The driver says "Nanninini Nananini".
  - Two shuffled reply buttons: green **"Okay Okay"** (−3 rage) and red **"Thu"** (+15 rage).
  - The player has a 5 s countdown ring; on timeout a random reply is picked.

### The snap
- At rage 100 the driver shouts "Enough!".
- He floors it at **4× speed (60 m/s) for 2 s**, then brakes hard onto the shoulder. That covers about 175 m.
- The driver gets out, then Player 1. The fight begins there.

## 5. The fight (Draft 3 freeflow, what is built)

Switch: `[draft3] freeflow_fight = true` in the data file. Set it to `false` to get the Draft 2 one-on-one fight back.

### Characters
- **Player 1:** a blue-shirted jointed humanoid.
- **Drivers A–F:**
  - Same body and animation set. All wear **khaki shirts**; each has a different **trouser colour** (navy, maroon, green, purple, black, light grey).
  - Some wear a towel.
  - Driver A is the original driver; B–F arrive as reinforcements.
- The same humanoids are used **throughout the game**:
  - seated in the auto (the driver's hands on the handlebar),
  - walking to the shop counter,
  - getting out at the snap,
  - and in the fight.

### Controls (touch, with keyboard equivalents)
- **Left stick / WASD:** move. The stick direction also picks the target.
- **ATTACK / F:**
  - Lunge up to 5 m to the chosen driver and strike.
  - Tapping again within 0.6 s continues the chain: jab → hook → uppercut → kick.
- **COUNTER / Q:** works only while the red **"!"** warning shows over an attacking driver (a 0.6 s window). Player 1 blocks and strikes back.
- **DODGE / Space:** a roll away from the nearest driver.
- **Drag** on the right side of the screen to turn the camera. It recentres after 2 s.

### Knockdowns, strike counts and the finisher
- Each driver needs **6, 5, 4, then 3 strikes** for knockdowns 1–4. Counts are per driver and never reset.
- **Wobbling:** one strike from a knockdown, a driver wobbles.
- **Down and up:** he stays down 4 s, then takes 1 s to get up.
  - If he is the **last driver**, he stays down only 2 s and can be hit on the ground.
- **Looks worse:** after each knockdown he slumps, droops and limps more, and moves 7% slower.
- **Finisher:**
  - After knockdown 4 and getting up, he is **finisher-ready**. A gold diamond shows, and his stage circle blinks green.
  - Tapping ATTACK toward him plays a **2 s finisher**. Player 1 can't be hurt during it, and the other drivers are stunned.
  - The driver is then **out for good**, and Player 1 regains **15 health**.
- **Stage circle above each driver:**
  - red while working toward knockdown 1, then orange, yellow and blue;
  - glowing, blinking **green** when finisher-ready;
  - hidden once out.

### Health
- Player 1 has **400 health**. Each driver hit does 10 (about 40 hits).
- **Drivers have no health bar**; only strike counts matter.
- The health bar turns red below 25%.
- At 0, Player 1 is defeated.

### Driver behaviour
- **Two attackers at a time:**
  - At most **2 drivers** hold "attack slots" and attack, about every 2.5 s (random 0.7–1.3×).
  - The others circle at about 4.2 m and keep 1.3 m apart.
  - A freed slot is refilled **1 s** later by the nearest circling driver.
- **Telegraphed attacks:** each attack is a wind-up showing the "!" (counter window), then the swing.
- **If Player 1 never attacks:** Driver A attacks on his own after about 3 s. There is no call and no reinforcements. With no counters, Player 1 is defeated in about 100 s.

### The reinforcement sequence (happens once)
1. Player 1's **first strike on Driver A** (a counter counts) sets it off.
2. **Driver A lunges back:** a normal attack with the "!".
3. **Driver A makes a 2 s phone call.**
   - He can't be hurt or targeted while calling.
   - A comic speech bubble reading **"naninina"** pops out of his phone.
4. **Five autos screech in** along the road over **1 s**: 3 from ahead, 2 from behind.
   - Each stops 15–20 m from the fight and stays as a static prop.
   - Each arrives with its driver seated.
5. **Drivers B–F get out** and run in. All six are in play about 3 s after the call starts.

**"Drivers left: N"** (top right of the screen):
- It shows 1 until Driver A dials, then 6.
- It drops with each finisher.
- It counts drivers still on their way.

### How the fight ends (the police)
- **The countdown:** a visible **180 s countdown** at the top centre starts when the fight begins. It turns red in the last 10 s.
- **The police arrive** (a car drives in along the road and stops beside the fight) when:
  - the countdown reaches **00:00**: "Time's up. Drivers put out: N of M." Mission over.
  - **Player 1 is defeated**, after a 1.5 s pause: "Player 1 was beaten down." Game over (for now).
  - **"Drivers left" reaches 0** (all drivers put out): the clock stops, and the police come after 1.5 s. "All N drivers put out with MM:SS left on the clock." Mission over.
- **Afterwards:** everyone stops, and the end screen shows a **RESTART** button.

### Fight camera
- **Automatic over-the-shoulder camera:**
  - It swings to look past Player 1 at his target.
  - It pulls back 0.5 m per extra nearby driver.
  - It pushes in on counters and finishers.
- **Keeping Player 1 in view:**
  - If a driver stands between the camera and Player 1, the camera rises 1.8 m and looks down over him.
  - If something solid, such as the parked auto, blocks the view, it swings round to the nearest clear angle.

### Fight HUD
- Health bar (top left), countdown (top centre), "Drivers left" (top right).
- ATTACK / COUNTER / DODGE buttons on the right; the movement stick on the left.
- The end screen.
- No combo counter (the designer removed it).

## 6. Debug keys (Windows testing)

**Ride (`scenes/main.tscn`, F5):**
- Space: STOP
- 1 / 2: shop choice or reply
- E: confirm / get in
- C: camera
- T: fast ×4
- R: restart
- X: snap now
- N: next talk now
- Y / H: rage ±10
- U / J: tokens ±5
- F1: meter panel

**Freeflow fight** (real game after the snap, and the test arena):
- Z: slow motion
- P: drivers passive
- B: Drivers B–F join at once
- K: target one strike from a knockdown
- J: target to finisher stage
- H: cycle Player 1's health
- O: countdown −10 s

**Test arena** (`scenes/test/freeflow_arena.tscn`, F6): all the fight keys above, plus:
- R: restart
- C: call on/off
- V: strike counts over the drivers

**Humanoid showcase:** a test scene that plays every animation.

## 7. Code map (main files)

| Area | Files |
| --- | --- |
| Data and settings | `data/draft3.cfg`, `scripts/autoload/config.gd`, `scripts/autoload/meters.gd` (rage, tokens) |
| Main scene | `scenes/main.tscn`, `scripts/main.gd` (wires everything; starts the freeflow fight after the snap) |
| Ride | `scripts/vehicle/auto_rickshaw.gd`, `RideController`, `ShopSequence`, `ConversationSystem`, `ConfrontationSequence`, `scripts/world/road_builder.gd`, `Track` (road coordinates) |
| Characters | `scripts/characters/humanoid_rig.gd` (jointed body), `humanoid_animations.gd` (all code-made animations), `humanoid_body.gd` (puts humanoids on the ride characters), `player.gd` / `driver.gd` (ride and shop characters) |
| Freeflow fight | `scripts/freeflow/`:<br>– `freeflow_session.gd`: builds one whole fight<br>– `freeflow_player.gd`<br>– `freeflow_driver.gd`<br>– `freeflow_fight.gd`: rules, attack slots, stats<br>– `freeflow_reinforcements.gd`<br>– `freeflow_ending.gd`: countdown and police<br>– `fight_camera.gd`<br>– `freeflow_hud.gd`<br>– `driver_markers.gd`: stage circle and call bubble |
| Draft 2 fight (switchable, kept) | `scripts/systems/fight_controller.gd`, `scripts/combat/fighter.gd` |
| Test scenes | `scenes/test/freeflow_arena.tscn`, the humanoid showcase |

Automatic test scripts (headless Godot) exist for every Draft 3 milestone and all pass. They live outside the repo, in a temporary folder.

## 8. What's next, and open questions

**Next milestones:**
- **Milestone 8, audio wiring:** the GDD lists cues such as `fight_start`, `phone_call`, `autos_arrive`, `police_siren` and a `player_low_health` heartbeat loop. They play on one effects channel, and a missing file must never crash the game.
- **Milestone 9:** test on the Android Emulator, including the frame rate with six drivers on screen.

**Known placeholder issue:** near the very end of the road, arriving autos can drive past the barrier.

**Out of scope for Draft 3** (ideas for later drafts):
- pick-up weapons, grab and throw, environmental moves;
- arrest and escape;
- the victim card, the new auto, other characters and abilities;
- rebalancing rage and tokens, the skipped-stop-zone rule.

**Interpretations already confirmed by the designer:**
- The call and the arrival happen one after the other (about 3 s in total).
- "Drivers left" shows 1 until the call.
- Stage circle colours: red, orange, yellow, blue, then green for finisher-ready (pink unused). The gold diamond stays too.
- The police come when Drivers left reaches 0.

When discussing changes, keep to the project rules: every number in `data/draft3.cfg`, modular scripts, placeholder art, touch-first controls with keyboard equivalents, and debug keys for testing.
