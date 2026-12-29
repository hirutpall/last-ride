---
name: finish-draft
description: Closes a draft of THE LAST RIDE safely - quick test, log, commit, push to GitHub, phone app. Only the designer starts it.
argument-hint: '36 "short title" [no-app]'
disable-model-invocation: true
---

Typed by the designer: $ARGUMENTS

Typing `/finish-draft` is the designer's yes to commit, push to GitHub and build the phone app (their decision, 2026-12-29).
It is no yes to anything else: ask before deleting, and never force a push.
The designer is a beginner: simple words. Keep a task list, one line for each step.

If the number or the title is missing, propose both from the last entries of `DEVELOPMENT_LOG.md` and ask once.
If they say "rehearsal", put `DRY=1 ` before every command except `look`, `test` and `old-apks`, and write nothing in the log.

All commands run in Git Bash from the project folder. `F=.claude/skills/finish-draft/finish.sh`

**Go in this order. Stop at the first step that fails (exit code not 0), and say in simple words what is wrong and what is already done. Do not repair the game without being asked. Never get round a `STOP:` with git commands of your own.**

1. **Look:** `bash $F look`. Say what changed, in simple words. Is something there that does not seem to belong to this draft (or a DELETED file)? Ask about it before going on. The line of `project.godot` with the old film is left out by the script.
2. **Test:** `bash $F test` (3 to 4 minutes, in the background; edit no files meanwhile).
   - FAIL: stop. No commit, no push. Show the table of `/quick-test` and offer "save anyway".
   - Only if the designer then says "save anyway": `bash $F commit "UNFINISHED DRAFT 36: short title"`, step 6, and the end. No app.
3. **Log:** does `DEVELOPMENT_LOG.md` have an entry for this draft, in the present style? Add what is missing (files, functions, `[section] key`s, checked, not checked, "if something looks wrong", phone knobs). New legal questions go into `LEGAL_CHECKS_BEFORE_RELEASE.md`.
4. **Safety:** `bash $F look` again, last part. `SECRET?`: stop and look at the place; a false alarm is for the designer to decide. `BIG`: ask; only on a yes put `BIG_OK=1 ` before the command of step 5 (secrets still stop it). GitHub refuses anything over 100 MB, whatever we say.
5. **Commit:** `bash $F commit "DRAFT 36: short title"`. It refuses when game files changed after the test: then test again.
6. **Push:** `bash $F push`.
   - It ends with `SAME`: good.
   - `SIGN-IN NEEDED` (exit 5): Claude Code is not signed in to GitHub on this laptop. Ask the designer to open GitHub Desktop, choose `last-ride` and click **Push origin**, and to say when it is done. Then `bash $F compare` must say `SAME`. Never ask for a password or a token.
   - GitHub has something the laptop does not: stop and explain. Never force, never merge without a yes.
7. **App** (not with `no-app`): `bash $F build "Draft 36"`, in the background, some minutes. It builds beside the last good APK, checks signature, number, `draft4.cfg` and contents, and only then changes places. When it fails, the old app and the old number stay.
8. **Size:** the build prints the difference to the one before, and over 10 MB the five biggest causes. Say them in simple words.
9. **Second commit** (not with `no-app`): add the **Build** line to the log entry (number, size, the one before, what was not checked), then `bash $F commit "Build 281 (Draft 36)"` and step 6 again.
10. **Old apps:** `bash $F old-apks`. More than three: say how much room they take and ask once whether to delete all but the newest three. Delete only on a yes, only the files it lists (and their `.idsig`).
11. **Report** as a short table: tests, commit, GitHub, APK number, size and change, what was not checked. Then tell what can be turned down for phones in this draft (phone knobs), and bring the memory about the drafts up to date.
    Last line: To try it on your phone: `/phone-test`
