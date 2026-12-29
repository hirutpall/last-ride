---
name: phone-test
description: Puts the newest APK of THE LAST RIDE on the designer's phone over the USB cable, starts it, and collects memory, temperature and errors while they play. Only the designer starts it.
disable-model-invocation: true
---

The designer is a beginner: simple words, one step at a time. Keep a task list.
All commands run in Git Bash from the project folder. `P=.claude/skills/phone-test/phone.sh`
It uses `D:\androidsdk\platform-tools\adb.exe`, from the Android SDK that Godot uses. The game is called `com.lastride.road` on the phone.

**Never** uninstall the game, clear its data, change a setting of the phone, look at other apps, or take pictures or files from the phone (a picture of the game only if the designer asks). Uninstalling deletes the save. Use no `adb` commands beyond the script for any of this.
Stop at a `STOP:` line, and explain it in simple words.

1. **Phone:** `bash $P find`
   - `READY`: go on.
   - `NONE`: ask which phone it is (brand and model) before naming any menu. Then explain step by step for that phone; look up its exact menu names if you are not sure, do not guess. In every case: Developer options are switched on by tapping the build number seven times, then USB debugging is switched on there, the cable is connected (a cable that carries data, not only power), and "Allow" is tapped on the phone. Wait for "done", then run `find` again.
   - `NOT ALLOWED YET`: ask the designer to unlock the phone, look at it and tap "Allow".
   - `SEVERAL`: ask which one, then put `PHONE=<its number> ` before every command.
   - `OFFLINE`: pull the cable out and in again, unlock the phone.
2. **Room and battery:** `bash $P look`. Less than 2 GB free or less than 30 % battery: say so and wait. Note the numbers of the game on the phone and of the newest APK.
3. **Install over the old one:** `bash $P install` (a minute or two, in the background; the phone may ask a question). It must say `SAVE STILL THERE`, or that the game was not on the phone before. If it says `SAVE CHANGED`: stop and tell the designer.
4. **Start:** `bash $P start`. Say that the game comes up now. `TotalTime` is how long until the phone shows the first picture, not until the menu. Ask the designer to say "menu" when the menu is there; that gives only a rough time, so report it as rough.
5. **Watch:** `bash $P watch` in the background, right after the start.
6. **The designer plays.** Give at most six things to try, taken from "Not checked" in the last entries of `DEVELOPMENT_LOG.md`. Ask them to switch on SETTINGS > COUNTERS in the pause menu, to remember the FPS where it is slow, and to say "finished" (the game may stay open). Then wait.
7. **"Finished":** `bash $P stop`.
8. **Three questions:** Did it run smoothly (which FPS did COUNTERS show)? Did the phone get hot? Did anything look or sound wrong?
9. **Report**, as a short table: phone and Android version, APK number, start time, memory (start, highest), temperature (start, highest), errors with file and line, the designer's answers. Compare with the last "Phone test" entry in the log, if there is one.
   The frame rate comes only from COUNTERS. A number that is missing is "not measured": never invent one. The temperature is the battery's; the cable charges the phone and warms it a little too.
10. **Log:** a short entry "Phone test (date, phone, APK number)" at the end of `DEVELOPMENT_LOG.md`. For slow or hot places name the matching "Phone knobs" from the log. Fix nothing unless asked, and commit only when asked (or with the next `/finish-draft`).
