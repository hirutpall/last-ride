#!/usr/bin/env bash
# The mechanical steps of /phone-test (SKILL.md says when to use which). Only the app com.lastride.road is looked at.
# It never uninstalls, never clears data, changes no setting of the phone and takes no pictures or files from it.
#   phone.sh find      is there one phone, ready to use? exit 0 yes, 10 none, 11 not allowed yet, 12 several, 13 offline
#   phone.sh look      model, room, battery, the number of the app on it, the saves (names and sizes)
#   phone.sh install   the newest APK over the old one, and whether the saves are still the same
#   phone.sh start     starts the app; how long until its first picture
#   phone.sh watch     (in the background) errors, memory and temperature until the app is closed or "stop"; at most 60 minutes
#   phone.sh stop      ends the watching and sums it up
# Several phones: PHONE=<the number that "find" shows> before the command.
cd "$(dirname "$0")/../../.." || exit 9
export MSYS_NO_PATHCONV=1
ADB="${ADB:-/d/androidsdk/platform-tools/adb.exe}"
AAPT=/d/androidsdk/build-tools/36.1.0/aapt.exe
APP=com.lastride.road; APK=build/last_ride_road_phone.apk; WORK=.godot/phone_test; mkdir -p "$WORK"
[ -x "$ADB" ] || { echo "STOP: adb was not found: $ADB"; exit 9; }
"$ADB" start-server </dev/null >/dev/null 2>&1     # by itself first: the server would keep our output open
stop() { echo "STOP: $*"; exit 1; }
a() { "$ADB" -s "$PHONE" "$@" </dev/null | tr -d '\r'; }
sh_() { a shell "$1" 2>/dev/null; }
pick() {   # sets PHONE
	list=$("$ADB" devices -l </dev/null | tr -d '\r' | sed 1d | grep -v '^$\|^emulator-')
	[ -n "$PHONE" ] && { [ "$("$ADB" -s "$PHONE" get-state </dev/null 2>/dev/null | tr -d '\r')" = device ] || stop "the phone $PHONE is not there"; return 0; }
	[ -z "$list" ] && { echo "NONE: no phone is connected"; return 10; }
	[ "$(echo "$list" | wc -l)" -gt 1 ] && { echo "SEVERAL:"; echo "$list"; return 12; }
	case "$list" in *unauthorized*) echo "NOT ALLOWED YET: the phone waits for a tap on Allow"; return 11;;
		*" device "*) PHONE=${list%% *}; return 0;; esac
	echo "OFFLINE: $list"; return 13
}
code_on_phone() { sh_ "dumpsys package $APP" | sed -n 's/.*versionCode=\([0-9]*\).*/\1/p' | head -1; }
saves() { sh_ "run-as $APP sh -c 'cd files && md5sum *.cfg'"; }     # (a test build lets us look into its own folder only)
temp() { sh_ "dumpsys battery" | awk '/^ *temperature:/{printf "%.1f", $2/10}'; }
memory() { sh_ "dumpsys meminfo $APP" | awk '/TOTAL PSS:/{print int($3/1024); exit} /^ *TOTAL /{print int($2/1024); exit}'; }
exits() { sh_ "dumpsys activity exit-info $APP" | grep -E 'timestamp=|reason=' | sed 's/^ *//'; }

pick; r=$?
[ "$1" = find ] && { [ $r = 0 ] && echo "READY: $PHONE $(sh_ 'getprop ro.product.manufacturer') $(sh_ 'getprop ro.product.model')"; exit $r; }
[ $r = 0 ] || exit $r

case "$1" in
look)
	echo "phone: $(sh_ 'getprop ro.product.manufacturer') $(sh_ 'getprop ro.product.model'), Android $(sh_ 'getprop ro.build.version.release'), kind $(sh_ 'getprop ro.product.cpu.abilist')"
	free=$(sh_ 'df -k /data' | awk 'NR==2{printf "%d", $4/1024}'); echo "free room: $free MB"; [ "${free:-0}" -ge 2048 ] || echo "TOO LITTLE ROOM (2048 MB needed)"
	full=$(sh_ 'dumpsys battery' | awk '/^ *level:/{print $2}'); echo "battery: $full %, $(temp) degrees"; [ "${full:-0}" -ge 30 ] || echo "BATTERY TOO LOW (30 % needed)"
	echo "game on the phone: number $(code_on_phone)"; echo "newest APK: number $("$AAPT" dump badging $APK 2>/dev/null | sed -n "s/.*versionCode='\([0-9]*\)'.*/\1/p")"
	echo "saves on the phone:"; saves | awk '{print "  " $2}' ;;
install)
	[ -f $APK ] || stop "there is no $APK"
	before=$(saves); had=$(code_on_phone); first=$(sh_ "dumpsys package $APP" | grep -m1 firstInstallTime)
	new=$("$AAPT" dump badging $APK 2>/dev/null | sed -n "s/.*versionCode='\([0-9]*\)'.*/\1/p")
	[ -n "$had" ] && [ "$had" -gt "$new" ] && stop "the phone has a higher number ($had) than this APK ($new). Nothing was changed."
	out=$(timeout 600 "$ADB" -s "$PHONE" install -r $APK </dev/null 2>&1 | tr -d '\r')
	case "$out" in *Success*) ;; 
		*SIGNATURES*|*UPDATE_INCOMPATIBLE*) stop "the game on the phone has another signature. Installing would need an uninstall, and that deletes the save. Nothing was changed.";;
		*DOWNGRADE*) stop "the phone has a higher number. Nothing was changed.";;
		*STORAGE*) stop "too little room on the phone";;
		*USER_RESTRICTED*|*CANCELED*) stop "the phone refused. Is there a question on its screen? ($(echo "$out" | grep -o 'INSTALL[A-Z_]*' | head -1))";;
		*) stop "the phone refused: $(echo "$out" | tail -2)";; esac
	echo "installed: number $(code_on_phone) (before: ${had:-none})"
	if [ -z "$had" ]; then echo "it was not on the phone before, so there is no save yet"
	elif [ "$(saves)" = "$before" ] && [ "$(sh_ "dumpsys package $APP" | grep -m1 firstInstallTime)" = "$first" ]; then echo "SAVE STILL THERE: $(echo "$before" | grep -c cfg) files, the same as before"
	else echo "SAVE CHANGED: before / after"; echo "$before"; saves; exit 1; fi ;;
start)
	act=$(sh_ "cmd package resolve-activity --brief $APP" | tail -1); [ -n "$act" ] || stop "the game is not on the phone"
	[ -n "$(sh_ "pidof $APP")" ] && echo "note: the game was running already, so the time says nothing"
	exits > "$WORK/exits_before.txt"; "$ADB" -s "$PHONE" shell 'date +%s' </dev/null | tr -d '\r' > "$WORK/began.txt"; rm -f "$WORK/stop"
	sh_ "am start -W -n $act" | grep -E "Status|TotalTime|Error"; sleep 3
	[ -n "$(sh_ "pidof $APP")" ] && echo "it runs" || stop "it closed again at once" ;;
watch)
	rm -f "$WORK/stop"; : > "$WORK/log.txt"; echo "minute,memory MB,temperature" > "$WORK/numbers.csv"; pid=""; lp=""; s=$(date +%s); next=0
	trap '[ -n "$lp" ] && kill $lp 2>/dev/null' EXIT
	while [ ! -f "$WORK/stop" ] && [ $(( $(date +%s) - s )) -lt 3600 ]; do
		now=$(sh_ "pidof $APP"); now=${now%% *}
		if [ -z "$now" ]; then gone=$((${gone:-0}+1)); [ $gone -ge 6 ] && { echo "the game is closed"; break; }; sleep 5; continue; fi
		gone=0
		if [ "$now" != "$pid" ]; then     # (it was started again: a new number)
			[ -n "$lp" ] && kill $lp 2>/dev/null; pid=$now
			"$ADB" -s "$PHONE" logcat -v time --pid="$pid" </dev/null >> "$WORK/log.txt" 2>/dev/null & lp=$!
		fi
		if [ $(date +%s) -ge $next ]; then next=$(( $(date +%s) + 60 )); echo "$(( ($(date +%s)-s)/60 )),$(memory),$(temp)" | tee -a "$WORK/numbers.csv"; fi
		sleep 5
	done ;;
stop)
	touch "$WORK/stop"; sleep 6
	awk -F, 'NR==2{m=$2;t=$3} NR>1{if($2>hm)hm=$2; if($3>ht)ht=$3; n=$1} END{printf "memory: start %s MB, highest %s MB\ntemperature: start %s, highest %s degrees\nwatched: %s minutes\n",m,hm,t,ht,n}' "$WORK/numbers.csv"
	echo "how the game ended since the start (from Android, only this app):"; exits | diff "$WORK/exits_before.txt" - | sed -n 's/^> /  /p' | cut -c1-200
	echo "errors of the game:"; tr -d '\r' < "$WORK/log.txt" | grep -aE -A2 "SCRIPT ERROR|USER ERROR|SHADER ERROR|FATAL|Out of memory|E/godot.*ERROR" | sed 's/^[0-9: .-]* *//; s/([ 0-9]*)//' | awk '!seen[$0]++' | head -40
	d="$WORK/$(date +%Y-%m-%d_%H%M)"; mkdir -p "$d"; cp "$WORK/log.txt" "$WORK/numbers.csv" "$d/"; echo "kept in $d" ;;
*) sed -n '2,11p' "$0"; exit 9 ;;
esac
