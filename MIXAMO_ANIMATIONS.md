# Mixamo animations for Draft 4: what to download, and how

Mixamo (mixamo.com, by Adobe) has free motion-captured animations you may use in your own games. Downloading needs your own free Adobe account, so you download the files, and Claude then hooks them up in Godot.

**Where the files go:** `assets/animations/mixamo/` in this project (the folder already exists).

## One-time setup

1. Go to **mixamo.com** and sign in with your Adobe account (free).
2. Keep the default character, **Y Bot**, for **every** download. All the animations must come from the same character so they share one skeleton.

## Download settings for every file

When you click **Download**, set:

| Setting | Value |
| --- | --- |
| Format | **FBX Binary (.fbx)** |
| Skin | **Without Skin** (only the first file, the reference, is **With Skin**) |
| Frames per Second | **30** |
| Keyframe Reduction | **none** |

On the animation's page (right side), tick **In Place** whenever that box is shown. The game moves the characters itself.

Save each file under the **file name in the list**. Rename it if your browser saves it as something else.

## The list

Mixamo's names can differ slightly from the search words. Search for the words, preview a few results, and pick the closest. Write down what you picked if it isn't an obvious match.

### 1. Reference (download this first)

| File name | Search Mixamo for | Notes |
| --- | --- | --- |
| `ybot_reference.fbx` | **T-Pose** | **With Skin.** Gives Godot the skeleton. |

### 2. Idle and movement

| File name | Search for | In Place |
| --- | --- | --- |
| `idle.fbx` | Idle | — |
| `fight_idle.fbx` | Fight Idle (or Bouncing Fight Idle) | — |
| `walk.fbx` | Walking | ✔ |
| `run.fbx` | Running | ✔ |
| `strafe_left.fbx` | Left Strafe Walking | ✔ |
| `strafe_right.fbx` | Right Strafe Walking | ✔ |
| `step_back.fbx` | Walking Backwards | ✔ |
| `dash.fbx` | Dodge (a quick forward or sideways dodge) | ✔ if shown |

### 3. Player 1's strikes (8 or more, mixed)

| File name | Search for |
| --- | --- |
| `strike_jab.fbx` | Lead Jab |
| `strike_cross.fbx` | Cross Punch |
| `strike_hook.fbx` | Hook Punch |
| `strike_uppercut.fbx` | Uppercut |
| `strike_body.fbx` | Body Jab Cross |
| `strike_elbow.fbx` | Elbow Punch |
| `strike_front_kick.fbx` | Mma Kick (or Front Kick) |
| `strike_roundhouse.fbx` | Roundhouse Kick |
| `strike_knee.fbx` | Knee Kick (or Knee Strike) |

### 4. Counter and chain dodge

| File name | Search for |
| --- | --- |
| `dodge_back.fbx` | Standing Dodge Backward (or Dodging) |
| `counter_strike.fbx` | Punch Combo (a fast, strong punch) |

### 5. Drivers: attack and defence

| File name | Search for |
| --- | --- |
| `driver_punch.fbx` | Punching |
| `driver_block.fbx` | Center Block (or Body Block) |
| `driver_counter.fbx` | Cross Punch, a different one from Player 1's if you can |

### 6. Reactions

| File name | Search for |
| --- | --- |
| `hit_head.fbx` | Head Hit |
| `hit_body.fbx` | Stomach Hit |
| `hit_heavy.fbx` | Big Hit (a big stagger backwards) |
| `stunned.fbx` | Dizzy Idle |

### 7. Knockdown and helping

| File name | Search for |
| --- | --- |
| `knockdown.fbx` | Knocked Down (or Falling Back Death) |
| `get_up.fbx` | Getting Up |
| `helped_up.fbx` | Stand Up (slower, being pulled up) |
| `help_up.fbx` | Pulling (or Picking Up), the helper's motion |

### 8. Finisher, phone call, defeat

| File name | Search for |
| --- | --- |
| `finisher.fbx` | Flying Knee Punch Combo (or any big flashy combo) |
| `finisher_react.fbx` | Falling Back Death (or Flying Back Death) |
| `phone_call.fbx` | Talking On Phone (or Cell Phone) |
| `defeated.fbx` | Defeated (or Dying) |

That's 35 files (the reference plus 34 animations). If one is missing or nothing fits, skip it: the game falls back to its own placeholder animation for that move.

## When you're done

Tell Claude "Mixamo files are in". Claude will then:

1. Import them in Godot with the humanoid bone map, so they fit any body.
2. Rebuild the Draft 4 body (all three builds and Player 1) on a real bone skeleton, keeping the blocky look.
3. Put the contact moment ("hit counts now") on each strike.
4. Check every animation on Fat, Normal and Thin in the showcase scene.

The Draft 3 bodies and animations are not touched.

## Draft 5: new animations to download

Same character (**Y Bot**) and the same download settings as above. Put the files in `assets/animations/mixamo/` next to the others. Until a file arrives, the game uses a stand-in, so nothing breaks.

| File name | Search Mixamo for | In Place | Used for | Stand-in until then |
| --- | --- | --- | --- | --- |
| `taunt.fbx` | Taunt (pick a cocky, "come on" one about 2 s long) | — | Player 1's taunt | fight_idle |
| `npc_taunt.fbx` | Taunt (a different one from Player 1's), or Yelling | — | Bystanders and idle NPCs jeering | idle |
| `npc_scared.fbx` | Terrified, or Scared | — | Bystanders and idle NPCs scared | idle |
| `drag.fbx` | Pulling, or Dragging (walking backwards pulling something) | ✔ if shown | An NPC pulling a downed driver away | step_back |
| `dragged.fbx` | Lying (a body lying on its back; a slight struggle is fine) | — | The downed driver being pulled | the knockdown's last frame |

**Not needed:** the heavy punch uses the existing `driver_punch`, the NPC punch uses the existing light punch, and the NPC phone call uses the existing `phone_call`.

When they are in, tell Claude "Draft 5 mixamo files are in", and Claude reruns the importer.

## Draft 6 (designer downloads, 2026-12-19)

Download from mixamo.com on the Y Bot, **FBX Binary, Without Skin, 30 fps, no keyframe reduction**, and save into `assets/animations/mixamo/` under exactly these names. Stand-ins are used until each file is there.

| Save as | What to look for on Mixamo (search words) | Used for | Notes |
| --- | --- | --- | --- |
| `execute.fbx` | "stomp", "stomping" (one foot stamping down hard) | Player 1's execution: crushing the finished driver's head | Untick **In Place** if offered; about 1–2 s is ideal |
| `shoulder_charge.fbx` | "shoulder", "tackle", "charge" (running lunge leading with the shoulder) | The Fat driver's shoulder charge | Tick **In Place**; the game moves him |
| `grab_shove.fbx` | "push", "shove", "grab" (two-handed push) | Any driver's grab and shove | Tick **In Place** if offered |

Reused, no download: double jab (`strike_jab`), shock (`step_back`, `npc_scared`), helper stumble (`hit_body`), leg strike (`strike_front_kick`), Player 1 knocked back (`hit_heavy`).

**Draft 6 clips are in (2026-12-19):** execute, shoulder_charge and grab_shove are imported. They are trimmed, sped up and re-timed in memory by `D5Rig.fix_clips()` from `[d6_clips]` in `data/draft4.cfg`; the .fbx files are unchanged. Replacing a file: rerun `scripts/tools/import_mixamo.gd`, then re-measure and update `[d6_clips]`, because the times there are for these exact downloads.

## Draft 7 addition: Player 1 thrown

| File name | Search for | In Place | Notes |
| --- | --- | --- | --- |
| `player_thrown.fbx` | **Flying Back Death** (or "Falling Back Death") | tick if shown | Without Skin, 30 fps, like the rest. Player 1 plays it when a driver's counter-combo throws him; he gets up with the existing `get_up` right after. |

Put it in `assets/animations/mixamo/`, then tell Claude: it runs the importer and the game uses it in place of `finisher_react` (`[d7_counter_back] thrown_clip`).

| File name | Search for | In Place | Notes |
| --- | --- | --- | --- |
| `player_get_up.fbx` | **Getting Up** (from lying on the back) | tick if shown | Without Skin, 30 fps. Player 1 gets up with it after being thrown (`[d7_counter_back] getup_clip`); until then the drivers' `get_up` is used. |
