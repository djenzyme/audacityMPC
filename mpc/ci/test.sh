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
umount "$CARD"
exit $fail
