#!/usr/bin/env bash
# The mechanical steps of /finish-draft (SKILL.md says when to use which). Every step prints what it did; exit 0 = good.
#   finish.sh look                     what changed, what is not on GitHub, big files, possible secrets
#   finish.sh test [names]             the quick test; only a full pass opens the way for "commit"
#   finish.sh commit "DRAFT 36: ..."   refuses if the game files are not the ones that passed. A name with UNFINISHED goes without
#   finish.sh push                     to origin main, never by force; then compares
#   finish.sh compare                  are the laptop and GitHub on the same commit?
#   finish.sh build "Draft 36"         the phone app; the last good APK stays until the new one is checked
#   finish.sh size <old> <new>         the difference between two APKs, and what caused it
#   finish.sh old-apks                 how much room the old ones take (deletes nothing)
# BIG_OK=1 before "commit": the designer has said yes to a file over 50 MB.
# DRY=1 before it: a rehearsal, nothing is committed, pushed or built.
cd "$(dirname "$0")/../../.." || exit 9
TOOLS="${ANDROID_TOOLS:-/d/androidsdk/build-tools/36.1.0}"
export JAVA_HOME="C:/Program Files/Eclipse Adoptium/jdk-17.0.21.10002-hotspot"
G="/c/game DeV/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
PRESET="Android Road Phone"; APK=build/last_ride_road_phone
WORK=.godot/finish_draft; mkdir -p "$WORK" build
export GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never
say() { echo "$*"; }
stop() { echo "STOP: $*"; exit 1; }

# project.godot as it goes into a commit: without the movie_writer lines (and without [editor], if nothing else is in it)
clean_project() {
	awk '/^\[/{ if (head != "" && body ~ /[^\n]/ || head != "" && head != "[editor]") printf "%s\n%s", head, body; else if (head == "") printf "%s", body; head=$0; body=""; next }
		/^movie_writer\//{ next } { body = body $0 "\n" }
		END{ if (head != "[editor]" || body ~ /[^\n]/) printf "%s\n%s", head, body }' project.godot
}
stage_all() {   # into the index that GIT_INDEX_FILE names (or the real one)
	git add -A -- . ':!project.godot' 2>/dev/null
	git update-index --cacheinfo "100644,$(clean_project | git hash-object -w --stdin),project.godot"
}
# What a commit would hold, worked out in a second index: the real one is not touched.
trial_index() { cp "$(git rev-parse --git-path index)" "$WORK/index"; export GIT_INDEX_FILE="$PWD/$WORK/index"; stage_all; }
game_state() {   # one number for all files of the game (not the log, not the tests)
	(trial_index; git ls-files -s -- scripts scenes shaders data assets audio project.godot default_bus_layout.tres | sha1sum | cut -d' ' -f1)
}

safety() {      # secrets and big files among what would be committed. Shows the place, never the secret itself
	(	trial_index; bad=0
		while IFS= read -r -d '' f; do
			case "${f,,}" in *.env|*/.env.*|.env.*|*.keystore|*.jks|*.p12|*.pfx|*.pem|*.key|*id_rsa*|*credentials*|*.apk|*.aab) say "SECRET? $f (this kind of file does not belong on GitHub)"; bad=1;; esac
			n=$(git cat-file -s ":$f" 2>/dev/null || echo 0)
			[ "$n" -gt 52428800 ] && [ -z "$BIG_OK" ] && { say "BIG $f: $((n/1048576)) MB (GitHub refuses 100 MB; over 50 MB the designer decides)"; bad=1; }
		done < <(git diff --cached --name-only --diff-filter=d -z)
		hits=$(git diff --cached -U0 --diff-filter=d | awk '/^\+\+\+ /{f=substr($0,7)} /^@@/{split($3,a,/[+,]/); n=a[2]-1} /^\+[^+]/{n++; print f ":" n ":" substr($0,2)}' |
			grep -aE -- '-----BEGIN [A-Z ]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{30}|github_pat_[A-Za-z0-9_]{30}|sk-(ant|proj)-[A-Za-z0-9_-]{20}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|xox[abprs]-[0-9A-Za-z-]{10}|([Pp]assword|[Ss]ecret|api_?[Kk]ey|[Tt]oken)[a-z_]*"? *[:=] *"[^" ]{6,}"' | cut -d: -f1,2)
		[ -n "$hits" ] && { say "SECRET? in these lines:"; say "$hits"; bad=1; }
		[ $bad = 0 ] && say "safe: no secrets, no file over 50 MB"
		exit $bad )
}

compare() {
	here=$(git rev-parse main); there=$(git rev-parse origin/main)
	say "laptop $(git log -1 --format='%h %s' main)"; say "GitHub $(git log -1 --format='%h %s' origin/main) (as last seen)"
	if [ "$here" = "$there" ]; then say "SAME"; return 0; fi
	say "DIFFERENT: $(git rev-list --count origin/main..main) commits only on the laptop, $(git rev-list --count main..origin/main) only on GitHub"; return 1
}

preset_line() { awk -v p="name=\"$PRESET\"" '$0==p{on=1} on && /^version\/code=/{print NR; exit}' export_presets.cfg; }
apk_code() { "$TOOLS/aapt" dump badging "$1" 2>/dev/null | sed -n "s/^package: name='com.lastride.road' versionCode='\([0-9]*\)'.*/\1/p"; }
apk_signer() { "$JAVA_HOME/bin/java" -jar "$TOOLS/lib/apksigner.jar" verify --print-certs "$1" 2>/dev/null | sed -n 's/.*certificate SHA-256 digest: //p'; }
mb() { echo $(( $(stat -c %s "$1") / 1000000 )); }

case "$1" in
look)
	say "== changed since the last commit ($(git log -1 --format='%h %s'))"
	(trial_index; git diff --cached --stat=110 --stat-count=60; git diff --cached --name-status | cut -c1 | sort | uniq -c | sed 's/ A$/ new/;s/ M$/ changed/;s/ D$/ DELETED/;s/ R$/ renamed/'; git diff --cached --name-only --diff-filter=D | sed 's/^/DELETED /' | head -20)
	say "== branch: $(git branch --show-current)"; compare
	say "== safety"; safety ;;
test)
	shift; rm -f "$WORK/passed"; before=$(game_state)
	bash tests/run.sh "$@" > "$WORK/test.txt" 2>&1; r=$?
	grep "|" "$WORK/test.txt"
	[ $r = 0 ] || stop "the quick test did not pass. Nothing was committed."
	[ $# = 0 ] || { say "only a part was tested: this does not open the way for a commit"; exit 0; }
	[ "$(game_state)" = "$before" ] || stop "game files changed while the test ran. Test again."
	echo "$before" > "$WORK/passed"; say "all passed" ;;
commit)
	[ -n "$2" ] || stop "the commit has no name"
	[ "$(git branch --show-current)" = main ] || [ -n "$ANY_BRANCH" ] || stop "this is not the branch main"
	case "$2" in UNFINISHED*) ;; *) [ "$(cat "$WORK/passed" 2>/dev/null)" = "$(game_state)" ] || stop "these game files have not passed the quick test. Nothing was committed.";; esac
	safety || stop "look at the lines above first. Nothing was committed."
	(trial_index; git diff --cached --quiet) && { say "nothing to commit"; exit 0; }
	[ -n "$DRY" ] && { say "REHEARSAL: would commit $(trial_index; git diff --cached --name-only | wc -l) files as: $2"; exit 0; }
	stage_all; printf '%s\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\n' "$2" | git commit -q -F - || stop "git could not commit"
	say "committed: $(git log -1 --format='%h %s')"; git status --short ;;
push)
	[ -n "$DRY" ] && { say "REHEARSAL: would push $(git rev-list --count origin/main..main) commits to GitHub"; compare; exit 0; }
	out=$(timeout 600 git push origin main 2>&1 </dev/null); r=$?
	if [ $r != 0 ]; then
		say "$out" | tail -5
		case "$out" in
			*rejected*|*"fetch first"*|*non-fast-forward*) stop "GitHub has something that the laptop does not. Nothing was pushed or overwritten.";;
			*"could not read Username"*|*uthentication*|*credential*) say "SIGN-IN NEEDED"; exit 5;;
		esac
		stop "the push did not work"
	fi
	compare ;;
compare) compare ;;
build)
	name="$2"; [ -n "$name" ] || stop "the app has no name, for example \"Draft 36\""
	line=$(preset_line); old=$(sed -n "${line}s/version\/code=//p" export_presets.cfg); new=$((old+1))
	[ "$old" -gt 0 ] 2>/dev/null || stop "the number of the app was not found in export_presets.cfg"
	was=$(apk_code $APK.apk); keep="${APK}_$was.apk"
	[ -f $APK.apk ] && [ -z "$was" ] && stop "the APK in build has no readable number"
	[ -n "$was" ] && [ -e "$keep" ] && stop "$keep exists already"
	[ "$(df -Pk build | awk 'NR==2{print int($4/1048576)}')" -ge 3 ] || stop "less than 3 GB of room on the disk"
	[ -n "$DRY" ] && { say "REHEARSAL: would build number $new \"$name\" and keep the present one as $keep"; exit 0; }
	cp export_presets.cfg "$WORK/export_presets.before"; try=build/new_not_checked.apk; rm -f "$try" "$try.idsig"
	fail() { cp "$WORK/export_presets.before" export_presets.cfg; rm -f "$try" "$try.idsig"; stop "$* The last good app (number $was) is still there and the number was set back."; }
	sed -i "${line}s/=.*/=$new/;$((line+1))s/^version\/name=.*/version\/name=\"$name\"/" export_presets.cfg
	[ "$(git diff --numstat -- export_presets.cfg | cut -f1)" = 2 ] || say "note: export_presets.cfg has other changes too"
	timeout 1500 "$G" --headless --path . --export-debug "$PRESET" "$try" </dev/null > "$WORK/build.txt" 2>&1; r=$?
	[ $r = 0 ] && [ -s "$try" ] || { grep -a "ERROR" "$WORK/build.txt" | head -5; fail "Godot could not build the app."; }
	sig=$(apk_signer "$try"); [ -n "$sig" ] || fail "The signature is not good."
	[ -z "$was" ] || [ "$sig" = "$(apk_signer $APK.apk)" ] || fail "The signature is another one: the phone would refuse the app."
	[ "$(apk_code "$try")" = "$new" ] || fail "The number inside is $(apk_code "$try"), not $new."
	rm -rf "$WORK/x"; mkdir -p "$WORK/x"; (cd "$WORK/x" && "$JAVA_HOME/bin/jar.exe" xf ../../../"$try" assets/data/draft4.cfg)
	cmp -s "$WORK/x/assets/data/draft4.cfg" data/draft4.cfg || fail "data/draft4.cfg inside is not the same."
	"$TOOLS/aapt" list "$try" > "$WORK/names.txt" 2>/dev/null; [ "$(wc -l < "$WORK/names.txt")" -gt 1000 ] || fail "The app is nearly empty."
	grep -qE '^assets/(tests|docs|\.claude|\.godot/quick_test)/' "$WORK/names.txt" && fail "Tests or documents got into the app."
	[ -n "$was" ] && { mv $APK.apk "$keep"; [ -f $APK.apk.idsig ] && mv $APK.apk.idsig "$keep.idsig"; }
	mv "$try" $APK.apk; [ -f "$try.idsig" ] && mv "$try.idsig" $APK.apk.idsig
	say "built: number $new \"$name\", $(mb $APK.apk) MB; signature, number, draft4.cfg and contents are good"
	[ -n "$was" ] && { say "the one before: number $was, $(mb "$keep") MB"; bash "$0" size "$keep" $APK.apk; } ;;
size)    # size <old.apk> <new.apk>: the difference, and if it is over 10 MB (or ALL=1) the five biggest causes
	d=$(( ($(stat -c %s "$3") - $(stat -c %s "$2")) )); say "difference: $(awk "BEGIN{printf \"%+.1f\", $d/1000000}") MB"
	[ $d -gt 10000000 ] || [ -n "$ALL" ] || exit 0
	list() { "$TOOLS/aapt" list -v "$1" 2>/dev/null | awk '$2=="Deflate"||$2=="Stored"{n=$9; for(i=10;i<=NF;i++) n=n " " $i; print $3 "\t" n}'; }
	say "the five biggest causes:"
	# grouped by folder; Godot's converted files (.godot/imported) by their kind (sample = sound, ctex = picture, scn/mesh = model)
	awk -F'\t' 'function key(n){ if (n ~ /\.godot\/imported\//) { sub(/.*\./, "", n); return "converted files ." n } sub(/\/[^\/]*$/, "/", n); sub(/^assets\//, "", n); return n }
		NR==FNR{a[$2]=$1; g[key($2)]-=$1; next} {k=key($2); g[k]+=$1; if (!($2 in a)) fresh[k]++; if ($1-a[$2] > top[k]) {top[k]=$1-a[$2]; t=$2; sub(/.*\//, "", t); sub(/-[0-9a-f]+\.[a-z0-9.]+$/, "", t); who[k]=t}}
		END{for (k in g) printf "%d\t%s (%d new files; the biggest: %s %+.1f MB)\n", g[k], k, fresh[k], who[k], top[k]/1000000}' <(list "$2") <(list "$3") |
		sort -rn | head -5 | awk -F'\t' '$1>0{printf "  %+.1f MB  %s\n", $1/1000000, $2}' ;;
old-apks)
	ls -v ${APK}_[0-9]*.apk 2>/dev/null > "$WORK/old.txt"; n=$(wc -l < "$WORK/old.txt")
	all=$(xargs -d '\n' -r stat -c %s < "$WORK/old.txt" | awk '{s+=$1} END{print int(s/1000000)}')
	say "$n old apps, $all MB"
	[ "$n" -gt 3 ] && { head -n -3 "$WORK/old.txt" > "$WORK/could_go.txt"; say "all but the newest three: $(xargs -d '\n' stat -c %s < "$WORK/could_go.txt" | awk '{s+=$1} END{print int(s/1000000)}') MB:"; cat "$WORK/could_go.txt"; }; exit 0 ;;
*) sed -n "2,14p" "$0"; exit 9 ;;
esac
