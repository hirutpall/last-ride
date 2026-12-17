# THE LAST RIDE: Draft 2 Game Design Document

Dec 17, 2026 · @Hiru

## Overview and what Draft 2 changes

Draft 2 stretches the Draft 1 loop to five shops, adds a five-conversation system in which the driver’s mood can break the ride at any moment after shop 1, and replaces fixed fight pull-offs with a fast “snap” that stops the auto almost anywhere.

**The game.** THE LAST RIDE is a third-person 3D action/adventure for Android and iOS, built in Godot 4. The player is a passenger in a Bengaluru black-and-yellow auto-rickshaw with a grumpy, increasingly irritable driver. The journey is the setup; the confrontation is the payoff. The tone is parody and comedy, but the fight should feel serious and weighty.

**What stays from Draft 1.** The player starts seated in the auto. The auto drives itself. The player can press STOP inside stop zones, buy cigarettes for themselves or for the driver, and the fight ends when the police arrive after a 60-second countdown. Art is grey placeholders.

| Area | Draft 1 | Draft 2 |
| --- | --- | --- |
| Shops | 3, about 180 m apart | 5, 300 m apart |
| Road length | about 750 m | about 1,750 m |
| STOP penalties | +20 / +30 / +40 | +5 / +10 / +15 / +20 / +25 |
| Driver not offered cigarettes | 0, or +30 if the option is locked | +10 every time |
| Conversations | None | Five per ride, two replies each |
| When the fight can start | Only on the third STOP | Any time after shop 1 once rage reaches 100, on the fifth STOP, or at stop zone 5 at the latest |
| Where the fight happens | 3-4 fixed pull-offs after shop 3 | Wherever the auto stops after the snap |
| Audio | None | Conversation cues and a comic scream |

Every number is a Draft 2 test value and will change in later drafts.

## Rules for Claude Code and technical setup

**Tools.** Godot 4 Standard, GDScript only (no C#), Mobile renderer. Windows laptop with 16 GB RAM. Project folder: `C:\GameDevelopment\THE_LAST_RIDE`. Daily testing happens in the Godot Windows preview (F5 runs the project, F6 runs the current scene). The Android Emulator is for occasional checks only, because it is heavy on 16 GB. There is no physical Android phone. iOS testing needs a Mac with Xcode and comes later.

**The developer is a complete beginner.** Explain every step in simple language and give exact steps to test each milestone.

**Working rules.**

1. Inspect the existing Godot project, including the Draft 1 build, before changing anything.
2. Build in small, testable steps, in the milestone order at the end of this document.
3. Do not overwrite or delete working files without explaining why.
4. Keep every Draft 2 number (rage, tokens, distances, speeds, timers, reply values) in one data file, not buried in scripts.
5. Keep systems modular (rage, tokens, stop zones, conversations, snap, shop, fight, police, audio) so later missions and characters can be added.
6. Use placeholder art only. No car assets: the vehicle is a three-wheel auto-rickshaw.
7. Design for touch controls and mobile performance, with keyboard equivalents for testing on Windows.
8. Add debug keys that set rage and tokens to any value, force the next conversation, and force a snap.
9. Audio files live in an `audio` folder and are loaded by the file names in the audio table. If a file is missing, the game must still run silently and print a warning.
10. Keep a `DEVELOPMENT_LOG.md` with changes, completed features, known issues and next steps.
11. Stay inside Draft 2 scope. If something is missing, ask; do not invent features.

## The road

The road is one straight stretch of about 1,750 m with five shops 300 m apart. The auto drives itself at a steady 15 m/s (about 54 km/h), so the road is about 117 s of pure driving, and a full run should take about 5 minutes with stops, conversations and the fight.

| Feature | Position (m from start) | Notes |
| --- | --- | --- |
| Start | 0 | Player is already seated in the auto |
| Conversation 1 | 100 | Driver speaks; rage is capped at 99 until shop 1 is finished or passed |
| Stop zone 1, shop 1 | 180-250, shop at 250 | Fixed short walk of 8-10 m from the auto to the counter |
| Conversation 2 | 370 (120 m past shop 1) | Happens whether or not the player stopped at shop 1 |
| Stop zone 2, shop 2 | 480-550, shop at 550 |  |
| Conversation 3 | 670 (120 m past shop 2) |  |
| Stop zone 3, shop 3 | 780-850, shop at 850 |  |
| Conversation 4 | 970 (120 m past shop 3) |  |
| Stop zone 4, shop 4 | 1,080-1,150, shop at 1,150 |  |
| Conversation 5 | 1,270 (120 m past shop 4) |  |
| Stop zone 5, shop 5 | 1,380-1,450, shop at 1,450 | Built and visible, but zone 5 always starts the fight (a STOP there, or driving out of it without stopping), so shop 5 is never visited |
| End of road | 1,750 | Barrier |

**Stop zones.** Each zone is 70 m, about 4.7 s of driving. A “shop ahead” hint appears when the auto enters a zone.

**No fixed pull-offs.** The fight starts wherever the auto stops after the snap (see The snap). The roadside must therefore be a flat, open, clear strip along the whole road, with trees, barriers and buildings kept back from the road edge so a fight can happen at any point. The latest a snap can start is about 1,450 m, and the auto needs about 175 m to stop, so the end barrier is never reached.

**Environment.** Grey road and shoulders, one simple building block with a counter for each shop, and a few barriers and trees set back from the road. Nothing else is interactive.

## Rage, tokens and STOP

Rage decides when the fight starts. Tokens are a shared pool spent on goodwill gestures and, in later drafts, on the victim card with the police.

| Meter | Start | Range | Notes |
| --- | --- | --- | --- |
| Driver rage | 30 | 0-100 | A fight starts when rage reaches 100 or more, after shop 1 is finished or passed. Rage never drops below 0. Until the player has finished shop 1 or the auto has driven past it, rage is capped at 99. |
| Player tokens | 10 | 0-100 | Offering cigarettes to the driver costs 5 |

**How STOP works.** The STOP button is active only inside a stop zone.

1. The player presses STOP. The game checks rage before adding any penalty. At 70 or more the driver refuses, and the player can press FORCE STOP. Below 70 he agrees.
2. The penalty for that stop number is added (table below). A forced stop adds a further +5.
3. If this is the fifth stop, the stop is in zone 5, or rage is now 100 or more, the snap starts (see The snap). Otherwise the auto pulls into the shop’s spot and stops.

Stops are counted by accepted or forced STOP presses over the whole ride, not by which shop the player is at.

| Event | Rage change | Token change |
| --- | --- | --- |
| 1st STOP | +5 | 0 |
| 2nd STOP | +10 | 0 |
| 3rd STOP | +15 | 0 |
| 4th STOP | +20 | 0 |
| 5th STOP | +25, then the snap starts | 0 |
| FORCE STOP after a refusal | +5 on top of that stop’s penalty | 0 |
| Confirm “Buy Cigarettes for You and Auto Driver” | -5 | -5 |
| Confirm “Buy Cigarettes FOR YOU”, or the driver option is locked because tokens are under 5 | +10 | 0 |
| Conversation: calm reply | -3 | 0 |
| Conversation: snappy reply | +15 | 0 |
| Waiting at a shop without pressing CONFIRM | Creeps up over time (placeholder: +1 every 3 s, about +20 a minute) | 0 |
| Driving through stop zone 1 / 2 / 3 / 4 without stopping (or refused and not forced) | +15 / +20 / +25 / +30 | 0 |
| Driving through stop zone 5 without stopping | +35, then the snap starts | 0 |

**Skipped stop zones.** Driving through a zone without an accepted or forced STOP (including a refusal the player does not force) adds that zone's skip penalty: +15, +20, +25, +30, +35 for zones 1-5. Each equals the STOP penalty that zone would carry as that stop number (5 x zone) plus the +10 of Buy Cigarettes FOR YOU, so skipping is never cheaper than stopping; it only saves time. A skipped zone does not count as a stop.

**Zone 5 always ends in the fight.** A STOP in zone 5 starts the snap after its penalty (like the fifth STOP), and so does driving out of zone 5 without stopping. A simulation of all 1,024 combinations (stop or skip at each zone, calm or snappy at each conversation, offers whenever affordable) shows every ride reaching the fight by zone 5. Skip penalties alone left 11 very calm rides with no fight (ending at 80-95 rage); penalties large enough to close that gap on their own (+25 to +45) would start most fights at zone 2 or 3 and drown out the conversations.

## Conversations

The driver starts five conversations per ride, one in each stretch of road, and each reply moves his rage. In Draft 2 every conversation is the same.

| Item | Draft 2 value |
| --- | --- |
| Driver’s line | “Nanninini Nananini” |
| Calm reply (green) | “Okay Okay”, rage -3 |
| Snappy reply (red) | “Thu”, rage +15 |
| Position of the two replies | Shuffled each time |
| Choice timer | 5 seconds, shown as a countdown ring on the bubble |
| If the timer runs out | One of the two replies is picked at random (50/50), applied as if the player chose it, and the bubble shows which one |

**Presentation.** A dialogue bubble appears with the driver’s line and two reply buttons. The camera does not change and the auto keeps moving.

**When a conversation can start.** All of these must be true:

- The driver and the player are both inside the auto.
- The auto is moving.
- The auto is not inside a stop zone.
- No snap is in progress and no fight is pending.

If a trigger point is reached while one of these is false, that conversation is skipped. Tokens are not affected by conversations.

**Where they happen.** Conversation 1 starts 100 m after the start. Conversations 2 to 5 start 120 m past shops 1 to 4 (370, 670, 970 and 1,270 m), whether or not the player stopped there. After a stop the auto pulls out from the shop's own spot, so for a player who stops this is the same as 120 m after getting back in. At 15 m/s a 5-second conversation covers 75 m and always ends before the next stop zone. A fight that starts earlier removes the remaining conversations.

**Why five.** With one conversation per stretch, tokens and calm replies both matter. With two per stretch, calm replies alone would carry the player to the fifth stop and tokens would stop mattering. The table shows how many shop visits the player gets before the fight, when the conversation replies are the only variable.

| Snappy replies chosen | Offers at shops 1 and 2 | Never offering |
| --- | --- | --- |
| 0 | 4 shop visits | 3 shop visits |
| 1 | 4 | 2 to 3 |
| 2 | 3 to 4 | 1 to 3 |
| 3 or more | 2 to 3 | 1 to 2 |

A player who lets every timer expire gets random replies and sees all four shops only about 18% of the time.

## The snap

The snap is how every fight starts: the driver loses it, floors the auto for 2 seconds, and stops about 175 m ahead, wherever that is.

**What triggers it.**

- A conversation reply takes rage to 100 or more (only after shop 1 is finished or passed).
- A STOP press takes rage to 100 or more, is the fifth STOP, or is in zone 5.
- Skipping a stop zone takes rage to 100 or more, or the auto drives out of zone 5 without stopping.
- Rage reaches 100 at a shop (see the shop case below).

**The sequence.**

1. STOP, FORCE STOP and any open conversation are disabled at once.
2. The driver’s snap line appears as a subtitle (placeholder text: “Enough!”) and the comic scream plays once.
3. The auto accelerates to 4 times its cruise speed: 15 m/s becomes 60 m/s (about 216 km/h).
4. After 2 seconds of travel, the auto brakes hard and stops on the roadside, about 175 m from where the snap started.
5. The driver gets out, then the player. The camera changes to the free third-person action camera.
6. The fight begins. The visible 60-second countdown starts at this moment, never earlier.

The auto must keep to the road during the run. If the auto stops inside a stop zone, the zone is ignored.

**The shop case.** If rage reaches 100 when the player confirms a purchase at a shop, the driver gets out almost instantly (about 2 seconds) and the fight starts at the shop, with no run-up. If the player is already back in the auto in that time, the normal snap runs instead. The scream plays in both cases.

**Before shop 1.** Rage is capped at 99 until shop 1 is finished or the auto has driven past it (250 m), so no fight can start in the first stretch.

## Audio cues

Draft 2 adds sound to the conversations and a funny scream when the driver snaps. All sounds are placeholders: use free-licence sounds or recordings, saved in the `audio` folder under the file names below.

| File name | Plays when | What it should sound like |
| --- | --- | --- |
| `convo_start` | The dialogue bubble appears | A short, friendly two-note chime so the player notices it |
| `driver_mumble` | Together with the driver’s line “Nanninini Nananini” | A comic, gibberish-style mumble in the driver’s voice |
| `choice_tick` | Each second of the last 2 seconds of the 5-second timer | A soft tick |
| `reply_calm` | The player picks “Okay Okay” | A soft, positive chime, optionally a voiced “okay okay” |
| `reply_snappy` | The player picks “Thu” | A spitting “thu” sound with a sharp low thud |
| `reply_timeout` | The timer runs out and a reply is picked at random | A short buzzer, then the picked reply’s sound |
| `snap_scream` | The snap starts, or rage reaches 100 at a shop | A funny, exaggerated cartoon-style scream, about 1-2 seconds |
| `engine_rev` | During the 2-second run at 4 times speed | An engine revving up, pitch rising with speed |
| `brake_screech` | The auto brakes at the end of the run | A tyre screech |
| `door_slam` | The driver gets out | A door slam |

**Rules.**

- `snap_scream` plays exactly once per snap, at the moment it starts. It is comic, not violent, and loud without clipping.
- When the snap starts, any conversation cue still playing is cut off.
- Put cues on a separate sound-effects bus so overall volume can be tuned later.
- Short cues as `.wav` or `.ogg`, mono, kept small for mobile.

## HUD and controls

The screen is designed for a phone held sideways, with a keyboard and mouse equivalent for testing in the Windows preview.

| Element | Shown when | Notes |
| --- | --- | --- |
| Rage bar | Whole ride and fight | 0-100 with the number, and a marker at 70 showing the refusal line |
| Token counter | Whole ride | Tokens out of 100, starting at 10 |
| Dialogue bubble | During a conversation | The driver’s line, two reply buttons (green calm, red snappy, shuffled), and a 5-second countdown ring |
| Reply result flash | After a reply, including a random one on timeout | Shows the rage change, for example -3 or +15 |
| STOP button | Only inside a stop zone | Large, on the right; a “shop ahead” hint appears when the zone starts |
| FORCE STOP button | After the driver refuses | Replaces STOP |
| Shop choice wheel | After each accepted stop | Two options: Buy Cigarettes FOR YOU, and Buy Cigarettes for You and Auto Driver (greyed out below 5 tokens) |
| CONFIRM button | Next to the shop counter | Completes the purchase and applies its effects |
| Snap subtitle | During the snap | The driver’s snap line, placeholder “Enough!” |
| Health bars | During the fight | One for the player, one for the driver |
| 60-second timer | During the fight | Top centre, always visible |
| End screen | After the police arrive | Simple text and a restart button |

**Controls.** On foot and in the fight, a left virtual stick moves the character and dragging on the right side turns the camera. Three buttons on the right (Attack, Block, Dodge) are used in the fight. In the auto the player does not steer or accelerate; the only inputs are STOP, FORCE STOP, the conversation replies and the shop choice wheel.

## The fight

The fight is unchanged from Draft 1, except that it happens wherever the auto stops after the snap.

- **Arena:** the open strip beside the road where the auto stopped. No pick-up objects yet.
- **Controls:** Move, Attack, Block (hold) and Dodge.
- **Health:** both fighters start at 100 and have visible bars.
- **Countdown:** the 60-second countdown starts when the fight begins and is always visible. The police never appear before it.
- **Feel:** hits should read as heavy even with placeholder art: a short stagger, push-back, a brief hit pause, and simple sound and screen-shake placeholders. The driver AI walks up, attacks at intervals and sometimes blocks, and should be tuned so a fight can last the full 60 seconds.

| How the fight ends | What happens in Draft 2 |
| --- | --- |
| Driver’s health reaches 0 | Police arrive, mission ends |
| Player’s health reaches 0 | Police arrive, mission ends |
| Timer reaches 00:00 with both standing | Police arrive, mission ends |

All three endings lead to the same end screen. The new auto, the victim card, arrest and escape, and retry all come in later drafts.

## Out of scope and assumptions to confirm

**Not in Draft 2.**

- The on-foot start outside the house, and the walk to the auto.
- A colour-coded dialogue wheel for stop requests, and more than one conversation.
- The victim card, the new auto, the “cops are looking for you” state, random police at stops, arrest and escape.
- Picking up objects, grab and throw, destructibles, and environmental fight moves.
- Mission retry after the player is knocked out.
- Other task types, driver personality lines, Kannada signage, traffic, a destination and a reason for the trip.
- Missions 2-5 and the other playable characters.

**Draft 2 values that will change.** The road layout, all rage and token numbers, the refusal line of 70, the reply values of -3 and +15, the cruise speed of 15 m/s, the 2-second run at 4 times speed, and the 60-second timer are test values. A better balance between rage and tokens is still to be designed.

**Assumptions to confirm.**

| # | Assumption | Why it matters |
| --- | --- | --- |
| 1 | If rage reaches 100 at a shop, the driver gets out about 2 seconds after the purchase is confirmed and the fight starts at the shop | The answer given was “almost instantly”, which may replace “when the player gets back to the auto” |
| 2 | The snap line is the placeholder “Enough!” | The line was not specified |
| 3 | A flat open strip about 20 m wide runs beside the road for its whole length | Fights can start at any point |
| 4 | The waiting creep at a shop is +1 rage every 3 s | Set by the designer; a normal shop visit adds about +1 or +2 before CONFIRM, so real-play numbers can run slightly above the worked examples |
| 5 | Both fighters start with 100 health | Health was not specified |
| 6 | No “reached Point B” screen is needed | Skip penalties and the zone 5 rule mean every ride ends in a fight |

## Build milestones, worked examples and test checklist

Build in this order and test each milestone in the Godot Windows preview (F5) before starting the next.

| # | Build | How to test |
| --- | --- | --- |
| 1 | Project check, road blockout of about 1,750 m with five shop markers, stop zones and conversation points | Run F5 and see a grey road with every marker in the right place |
| 2 | The auto driving itself at 15 m/s with the chase camera | The auto drives from start to end in about 120 s |
| 3 | Rage and token data file, plus the HUD bars | Bars show 30 and 10; debug keys change them |
| 4 | Stop zones, STOP, the five penalties, refusal and FORCE STOP | STOP is active only in zones; set rage to 70 to test refusal and the +5 force penalty |
| 5 | The shop sequence: wheel, walk, CONFIRM, return | Offer gives -5 rage and -5 tokens; “FOR YOU” gives +10; both apply only on CONFIRM |
| 6 | The conversation system: bubble, shuffled replies, 5-second ring, random pick on timeout, five trigger points | Each conversation starts only under the rules above; a debug key forces the next one |
| 7 | The snap: 4 times speed for 2 s, stop, exit, fight start; scream and audio cues wired | A forced snap stops about 175 m ahead; the scream plays once |
| 8 | The fight, 60-second timer, police and end screen | All three endings reach the same end screen |
| 9 | One run in the Android Emulator | The full loop plays; note any slowdown |

**Worked examples.** Each must come out exactly as shown. Rage is shown after each event, with tokens in brackets where they change.

| Path | Event by event | Result |
| --- | --- | --- |
| Conversations off, never offer | Start 30, STOP 1 35, shop 1 45, STOP 2 55, shop 2 65, STOP 3 80, shop 3 90, STOP 4 refused and forced 115 | Fight at stop 4, 3 shops done |
| All calm replies, offers at shops 1 and 2 | Start 30, talk 1 27, STOP 1 32, shop 1 27 (tokens 5), talk 2 24, STOP 2 34, shop 2 29 (tokens 0), talk 3 26, STOP 3 41, shop 3 51, talk 4 48, STOP 4 68, shop 4 78, talk 5 75, STOP 5 refused and forced 105 | Fight at stop 5, 4 shops done |
| Offers at shops 1 and 2, snappy replies at conversations 4 and 5 | As above to shop 3 at 51, talk 4 66, STOP 4 86, shop 4 96, talk 5 111 | Fight from conversation 5, 4 shops done |
| Never offer, calm at 1, 4 and 5, snappy at 2 and 3 | Start 30, talk 1 27, STOP 1 32, shop 1 42, talk 2 57, STOP 2 67, shop 2 77, talk 3 92, STOP 3 refused and forced 112 | Fight at stop 3, 2 shops done |

**Test checklist.**

- [ ] The road matches the layout table and the auto drives it from start to end.
- [ ] STOP is inactive outside the five stop zones.
- [ ] The driver refuses at rage 70 or more, and FORCE STOP adds +5 on top of the stop penalty.
- [ ] The driver option is greyed out below 5 tokens.
- [ ] Rage and tokens change only when CONFIRM is pressed.
- [ ] Conversations only start when both are in the auto, the auto is moving and it is outside a stop zone.
- [ ] The two replies swap sides between conversations, and a timeout picks one at random.
- [ ] No fight can start before shop 1 is finished or passed.
- [ ] Driving through a zone without stopping adds +15 / +20 / +25 / +30 / +35, and conversations still happen at 370, 670, 970 and 1,270 m.
- [ ] Zone 5 always starts the fight, whether the player stops there or not.
- [ ] A snappy reply that takes rage to 100 triggers the snap with the scream.
- [ ] The snap runs at 4 times speed for 2 seconds and stops about 175 m ahead.
- [ ] The 60-second timer starts only when the fight begins.
- [ ] All four worked examples match.
- [ ] A missing audio file does not crash the game.
