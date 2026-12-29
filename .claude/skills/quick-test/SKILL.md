---
name: quick-test
description: Runs the short checks of THE LAST RIDE (compile, settings file, ride, yard fight, rooftop, palace, island, Gauhati, save) and reports PASS or FAIL in simple words. Use when the designer types /quick-test, or asks whether the game still works.
argument-hint: "[compile|settings|ride|yard|rooftop|palace|island|gauhati|port|save]"
---

Asked for: $ARGUMENTS

1. Run the checks from the project folder with the Bash tool. No words = all nine, about 4 minutes, so run it in the background and wait for it to end:

   ```bash
   bash tests/run.sh $ARGUMENTS
   ```

   With one or more names it runs only those. Translate what the designer types into a name from the list above ("rooftop fight" = `rooftop`).
2. Do not run it while project files are being edited or while another test runs.
3. Read the lines `RESULT|...`, `NEW ERROR|...`, `KNOWN ERROR|...` and `TOTAL|...`.
4. Answer with a small table: check, PASS or FAIL, what happened, in simple words for a beginner. Below it: the time, the known old errors if there are any, and for a FAIL the file and line if there is one. More detail is in `.godot/quick_test/<name>.log`.
5. Only report. Fix nothing unless the designer asks.

The tests have a save folder of their own. Always start them with `tests/run.sh`, never directly, so that the real saves stay untouched.
