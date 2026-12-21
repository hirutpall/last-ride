# Draft 15 G0: Power-Up Taunt Level 2, inspection and plan

Draft 14 is built and committed (c3edcde), so Draft 15 can start.

## How the pieces work today

- **Power-up taunt (Level 1)**
  - An execution while the taunt is ready charges it (`D7Taunt.on_execution`, with the `[d7_power] charge_chance` roll).
  - The next press is a power-up (`D5Taunt.power`, orange glow and flames).
  - When its 3 s animation ends, `D7Taunt._animation_over` emits `power_strike`, and the countered attackers' chain follows (`_chain_due`).
- **Level 1 leg strike**
  - `D6LegStrike.start` is connected to `power_strike` in `D6LegStrike.watch`.
  - It kicks two enemies: the red-glow one (or the target locked at the press, `D7Taunt.power_target`), then the next.
  - Each kick: blood, a knockdown and a flight.
  - On the last driver it is the finisher (`_finisher_kick`: `fight.start_finisher`, `take_finisher`, `finisher_landed`, then `end_finisher` and +15 heal).
- **Execution head crush**
  - `D5Execution._stomp` hides the head joint (`rig.joints["head"].visible = false`) and calls `_blood(head)` (cubes plus a pool), behind `[d6_execute] gore`.
  - `_shock()` makes everyone else stand in shock, step back twice, and about a third play "npc_scared"; `_end_shock` releases them.
  - The execution count is `D5Execution.executions`; each one emits `executed`.
- **Finisher count and the fight's end**
  - `D4Driver.take_finisher` calls `put_out`, which emits `driver_out`.
  - `D4Ending` ends the fight when `drivers_left() == 0`; Personality reacts to the same signal.
  - `finisher_landed` also counts for D5Joins and opens an execution window (`D5Execution._on_finisher_landed`).
- **Nearest enemy and red glow:** `D5Glow.target` is the enemy the next attack goes at; `D6LegStrike.pick` falls back to the nearest standing enemy.
- **Slow-mo:** `Engine.time_scale` (the finisher: `[d4_finisher] slow_motion`; the counter slow-mo: `D7CounterSlow` multiplies and divides it).
- **Camera:** `D4Camera.close_up` (a node to push in on, as the execution does) and `shake()`.
- **Countdown pause:** `D4Fight.countdown_hold` (the taunt uses it; `D4Ending` holds the clock while it is on).
- **Player 1 safe during a move:** `D4Player.start_execute(clip)` (the EXECUTE state: nothing hits him, no buttons), as the execution and the kicks do.
- **Two-character sync:** both clips start on the same frame; Player 1 glides to a stand point in front of the victim (as the kick does); the victim is held with `stun(true)` and plays his own clip from the shared library.
- **New clips:** built like the Draft 7 taunt (`D7TauntAnim`). Poses are offsets from the combat stance in a config section and are solved on the same Mixamo skeleton. Player 1 and the drivers share the animation library, so a victim clip works on any driver.
- **Removing the arms:** the body pieces are boxes on `BoneAttachment3D` joints (`l_elbow` is the forearm, `l_wrist` is the fist). Hiding those two joints removes the forearm and hand. Copies of their boxes become the torn pieces, held in Player 1's hands, then dropped. Blood comes from `_blood` at each elbow.
- **Taunt HUD:** `D5TauntButton` (a TouchButton). The badge, red ring and counter are added as children; nothing in the button changes.
- **Ghost car (G4):**
  - Yard: the Draft 14 blockers and cars are on the entrance side, so the car comes from the far end along the lane on the side away from the parked autos, at 12 m/s, and leaves past the entrance side's lane.
  - Roadside fight: along the near lane of the main road through the fight point.
  - The car has no collision. Bystanders within 2.5 m of its path step back.
  - Exact path built and pictured in G4.

## Plan (files)

- New `scripts/draft15/d15_power_l2.gd` (`D15PowerL2`): the Level 2 state, the unlock, the target, the random pick without repeats, the shared kill, shock, countdown hold and gore switch, and the HUD badge. One function per finisher, `_fin_<name>`, listed in `[power_taunt_l2] finishers`.
- New `scripts/draft15/d15_finisher_anim.gd` (`D15FinisherAnim`): builds the finisher clips from pose sheets (`[fin_*_anim]`) with D7TauntAnim's solver.
- New `scenes/test/finisher_preview.tscn` with `scripts/test/d15_finisher_preview.gd`: Player 1 and a driver play a finisher, with step, pause, switch and gore keys.
- `d5_session.gd`: create D15PowerL2 when `[power_taunt_l2] enabled`. It takes over `power_strike` and calls `D6LegStrike.start` itself whenever Level 2 isn't due, so Level 1 runs unchanged.
- `data/draft4.cfg`: `[power_taunt_l2]`, `[fin_power_punch_anim]`, `[fin_break_hands_anim]`, `[fin_break_hands_victim_anim]`.
- Order: G1, then G2 Power Punch, then G3 Break Hands, then G4 Throw and car, then G5 slow-mo and close-up, then G6 X-ray and quality, then G7 checks.
