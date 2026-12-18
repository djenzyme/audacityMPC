#!/bin/bash
# test.sh <output folder of build.sh> <results folder>: runs the finished launcher as the MPC would,
# as root on an ARM64 Linux machine: installed on an exFAT drive mounted noexec with a space in its
# name, started with busybox sh, "systemctl" replaced by a stub, and weston drawing to memory in the
# panel's portrait format.
set -uo pipefail
OUT="$(realpath "$1")"; RES="$(realpath -m "$2")"; HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$RES"; fail=0
check() {
	if eval "$2"; then echo "PASS $1" | tee -a "$RES/result.txt"
	else echo "FAIL $1" | tee -a "$RES/result.txt"; fail=1; fi
}

modprobe exfat 2>/dev/null || { apt-get install -y -q "linux-modules-extra-$(uname -r)" > /dev/null 2>&1; modprobe exfat; }
IMG=/tmp/card.img; CARD="/media/MPC TEST"; mkdir -p "$CARD"
truncate -s 3G $IMG
if grep -q exfat /proc/filesystems; then
	mkfs.exfat $IMG > /dev/null && mount -o loop,noexec,nosuid,nodev $IMG "$CARD"; echo "card: exFAT" | tee -a "$RES/result.txt"
else
	mkfs.ext4 -q $IMG && mount -o loop,noexec,nosuid,nodev $IMG "$CARD"; echo "card: ext4 (no exFAT on this runner)" | tee -a "$RES/result.txt"
fi
cp -r "$OUT/Launchers" "$CARD/"
sed -i "s/^LOGS=0/LOGS=1/" "$CARD/Launchers/Audacity/run.sh"   # the checks below read the logs
mkdir -p "$CARD/Samples"
python3 - "$CARD/Samples/test tone.wav" <<'P'
import math, struct, sys, wave
w = wave.open(sys.argv[1], "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100)
w.writeframes(b"".join(struct.pack("<hh", int(20000*math.sin(i*.05)*abs(math.sin(i/20000))), int(12000*math.sin(i*.03))) for i in range(44100*8)))
P
precious="$(sha256sum "$CARD/Samples/test tone.wav" | cut -d' ' -f1)"
APPDIR="$CARD/Launchers/Audacity"

# skip the first-run questions, as after the first real start
mkdir -p "$APPDIR/user/config/Audacity"
cat > "$APPDIR/user/config/Audacity/Audacity4.ini" <<'I'
[application]
hasCompletedFirstLaunchSetup=true
welcomeDialogShowOnStartup=false
checkForUpdate=false
I

mkdir -p /tmp/stub; printf '#!/bin/sh\necho "$@" >> /tmp/stub/calls\n' > /tmp/stub/systemctl; chmod +x /tmp/stub/systemctl
cat > "$CARD/hook.sh" <<'H'
#!/bin/bash
export WAYLAND_DISPLAY=wayland-mpc
for t in 25 15; do
	sleep $t
	mkdir -p /tmp/shot; cd /tmp/shot; rm -f *.png; weston-screenshooter; cp *.png /Drive/shot-$t.png
done
kill -TERM $1
H
sed -i 's|^\(SCALE\)=.*|\1='"${TEST_SCALE:-1.25}"'|' "$APPDIR/run.sh"
# the card is noexec; /dev/shm is shared with the inside
cp "$CARD/hook.sh" /dev/shm/hook.sh && chmod 755 /dev/shm/hook.sh && mount -o remount,exec /dev/shm
PATH="/tmp/stub:$PATH" MPC_BACKEND=headless MPC_TEST_OPEN="/Drive/Samples/test tone.wav" MPC_TEST_HOOK=/dev/shm/hook.sh \
	timeout 240 busybox sh "$APPDIR/run.sh"

cp "$APPDIR"/logs/*.txt "$RES/" 2>/dev/null; cp "$CARD"/shot-*.png "$RES/" 2>/dev/null
(cd "$CARD" && find . -type f | grep -v system.tar.gz | sort) > "$RES/card-files.txt"
check "MPC software stopped, then restarted" '[ "$(tr "\n" " " < /tmp/stub/calls)" = "stop acvs start acvs " ]'
check "drive writable from inside"           'grep -q "drive: read/write OK" "$RES/session.txt"'
check "display server started"               '! grep -q "no display" "$RES/session.txt" && grep -q "Audacity pid" "$RES/session.txt"'
check "still running when told to quit"      'grep -qE "ended by signal 15|exited with status 0" "$RES/session.txt"'
check "screenshots taken"                    'ls "$RES"/shot-*.png > /dev/null 2>&1'
check "project data written on the drive"    'grep -qE "aup4" "$RES/card-files.txt"'
check "nothing left mounted"                 '! grep -q /tmp/audacity-mpc /proc/mounts'
check "RAM copy and lock removed"            '[ ! -e /tmp/audacity-mpc ] && [ ! -e /tmp/audacity-mpc.lock ]'
check "files on the drive untouched"         '[ "$(sha256sum "$CARD/Samples/test tone.wav" | cut -d" " -f1)" = "$precious" ]'
if ls "$RES"/shot-*.png > /dev/null 2>&1; then
	# the panel is portrait; turn the pictures the way the MPC is held
	for f in "$RES"/shot-*.png; do convert "$f" -rotate 90 "${f%.png}-as-seen.png"; done
fi

# ---- second run: first start of a new user, on a virtual screen, operated by simulated finger taps ----
modprobe vkms 2>/dev/null; modprobe uinput 2>/dev/null
vk=$(ls -d /sys/devices/*/vkms*/drm/card* /sys/devices/vkms*/drm/card* 2>/dev/null | head -1)
if [ -n "$vk" ] && [ -e /dev/uinput ]; then
	rm -rf "$APPDIR/user" "$APPDIR/logs" "$CARD"/shot-*.png; : > /tmp/stub/calls
	rm -f /dev/shm/go /dev/shm/touch.log
	con=$(basename "$(ls -d "$vk"/card*-* | grep -v Writeback | head -1)")
	cat > /dev/shm/hook.sh <<'H'
#!/bin/bash
export WAYLAND_DISPLAY=wayland-mpc
shot() { mkdir -p /tmp/shot; cd /tmp/shot; rm -f *.png; weston-screenshooter; cp *.png "/Drive/$1.png"; }
sleep 25; shot touch-0-start; n=1
while read -r name x y; do
	case $name in @*) /opt/mpc/mpc-exit-button --send "${name#@}"; sleep 1; continue;; esac
	echo "$x $y" > /dev/shm/tap.tmp; mv /dev/shm/tap.tmp /dev/shm/tap
	while [ -e /dev/shm/tap ]; do sleep 0.1; done
	sleep 3; shot "touch-$n-$name"; n=$((n + 1))
done < /dev/shm/taps
kill -TERM $1
H
	chmod 755 /dev/shm/hook.sh; cp "$HERE/taps.txt" /dev/shm/taps
	python3 "$HERE/fake-touch.py" > "$RES/fake-touch.txt" 2>&1 & TP=$!
	sleep 2
	dev=$(basename "$(dirname "$(dirname "$(grep -l "Fake ILI210x" /sys/class/input/event*/device/name)")")")
	PATH="/tmp/stub:$PATH" MPC_TOUCH="/dev/input/$dev" MPC_DRM="$(basename "$vk")" MPC_OUTPUT="${con#*-}" MPC_TEST_MODE="73.0 800 840 860 900 1280 1300 1310 1350 -hsync -vsync" \
		MPC_TEST_HOOK=/dev/shm/hook.sh timeout 300 busybox sh "$APPDIR/run.sh"
	kill $TP
	for f in session weston audacity; do cp "$APPDIR/logs/$f.txt" "$RES/touch-$f.txt"; done
	for f in "$CARD"/touch-*.png; do convert "$f" -rotate 90 "$RES/$(basename "$f")"; done
	check "touch run: drawn the one safe way"    '[ "$(ls "$RES"/touch-*.png | wc -l)" -gt 3 ] && ! grep -q "no display" "$RES/touch-session.txt"'
	check "touch run: every tap changed the picture" 'ok=1; p=; for f in $(ls "$RES"/touch-*.png | sort -V); do [ -n "$p" ] && cmp -s "$p" "$f" && ok=0; p=$f; done; [ $ok = 1 ]'
	(cd "$CARD" && find . -name "*.aup4*") > "$RES/touch-projects.txt"
	check "touch run: project saved under the typed name" 'ls "$CARD"/Audacity4/Projects/mpc.aup4'
	# the part of the screen a menu covers: must differ between "menu open" and "menus closed"
	area() { convert "$RES"/touch-*-"$1".png -crop 150x80+190+100 +repage rgb:- | sha256sum; }
	check "touch run: menu stays open when switched to with one tap" '[ "$(area select-menu)" != "$(area close-menu)" ]'
	check "touch run: MPC buttons reach Audacity" '(for a in playback/toggle-play-pause playback/rewind-start record/start; do grep -q "try call action: action://$a" "$RES/touch-audacity.txt" || exit 1; done)'
	check "touch run: PLAY START goes to the beginning, then plays" 'sed "s/\x1b\[[0-9;]*m//g" "$RES/touch-audacity.txt" | grep -A12 "MPC button: play-start" | grep -o "playback/stop\|rewind-start\|toggle-play-pause" | head -3 | tr "\n" " " | grep -q "playback/stop rewind-start toggle-play-pause"'
	check "touch run: nothing left mounted"      '! grep -q /tmp/audacity-mpc /proc/mounts'
else
	echo "SKIP touch run: no virtual screen or touch on this machine ($(uname -r), vkms: ${vk:-no})" | tee -a "$RES/result.txt"
fi
# ---- third run: as delivered, without logs ----
rm -rf "$APPDIR/logs" "$APPDIR/user/data/Audacity/Audacity4/logs"; sed -i "s/^LOGS=1/LOGS=0/" "$APPDIR/run.sh"
printf '#!/bin/bash\nsleep 15; kill -TERM $1\n' > /dev/shm/hook.sh
PATH="/tmp/stub:$PATH" MPC_BACKEND=headless MPC_TEST_HOOK=/dev/shm/hook.sh timeout 120 busybox sh "$APPDIR/run.sh"
check "no log files written with LOGS=0" '[ -z "$(find "$CARD" -path "*/logs/*.txt" -o -path "*/logs/*.log")" ]'
check "third run: nothing left mounted" '! grep -q /tmp/audacity-mpc /proc/mounts'
umount "$CARD"
exit $fail
