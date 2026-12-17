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
