#!/bin/sh
# Audacity launcher for the MPC Live III (MPC 3.11+, Launchers enhancement on).
# Stops the MPC software, runs Audacity full screen, and restarts the MPC software when Audacity
# closes (File > Exit, hold STOP for 1 s, or hold three fingers on the screen for 2 s; keep holding
# 5 s longer to force-quit without saving).
#
# Works from any drive: everything is read from and written to the drive this folder is on.
#   <drive>/Launchers/Audacity/system.tar.gz   Audacity and the small Linux system it runs in
#   <drive>/Launchers/Audacity/user/           settings, unsaved projects
#   <drive>/Launchers/Audacity/logs/           logs (LOGS=1)
#   <drive>/Audacity4/Projects/                default project folder (created by Audacity)
# Inside Audacity the drive is called /Drive.

# ---- settings -----------------------------------------------------------------------------------
SCALE=1.25          # size of everything on screen (1 = smallest, 1.5 = large)
ROTATION=rotate-90  # if the picture is upside down, use rotate-270
RENDERER=auto       # auto, gl (graphics chip) or software (slow, for troubleshooting)
LONG_PRESS_MS=600   # hold a finger still this long for a right click (0 = off)
INPUT_GAIN_DB=0     # makes recordings louder, e.g. 12 or 20; too much distorts loud sounds
EXIT_NOTE=0x51      # STOP button
EXIT_HOLD_MS=1000
LOGS=1              # 1 = write logs (on for the v0.x test versions); 0 = no logs, spares the card
# -------------------------------------------------------------------------------------------------

D="${AZ0X_SCRIPT_SRCDIR:-$(cd "$(dirname "$0")" && pwd)}"
DRIVE="$(dirname "$(dirname "$D")")"         # .../Launchers/Audacity -> top of the drive
T=/tmp/audacity-mpc                          # in RAM
R="$T/root"
LOCK=/tmp/audacity-mpc.lock

if [ "$LOGS" = 1 ]; then
	mkdir -p "$D/logs"
	for f in launch session weston audacity sound; do
		[ -f "$D/logs/$f.txt" ] && mv -f "$D/logs/$f.txt" "$D/logs/$f-previous.txt"
	done
	LOG="$D/logs/launch.txt"
else
	LOG=/dev/null
fi
exec >> "$LOG" 2>&1
echo "Audacity launch $(date), drive: $DRIVE"

# one instance only
if ! mkdir "$LOCK" 2>/dev/null; then
	echo "already running"; exit 0
fi

# Takes the system down again. The drive is mounted inside $R, so $T may only ever be deleted when
# /proc/mounts shows that nothing is mounted below it any more: otherwise the delete would reach the
# files on the drive.
cleanup() {
	sync
	for m in Drive run/udev dev/shm dev sys proc; do
		n=0
		while grep -q " $R/$m " /proc/mounts && [ $n -lt 5 ]; do
			umount "$R/$m" 2>/dev/null || { sleep 1; umount "$R/$m" 2>/dev/null || umount -l "$R/$m"; }
			n=$((n + 1))
		done
	done
	if grep -q " $T" /proc/mounts; then
		echo "still mounted, leaving $T alone:"; grep " $T" /proc/mounts
		return 1
	fi
	rm -rf "$T"
}

finish() {
	trap - EXIT
	cleanup
	rmdir "$LOCK"
	echo "restarting MPC software"
	systemctl start acvs
}
trap finish EXIT
trap 'exit 1' HUP INT TERM

sync
systemctl stop acvs
cleanup || exit 1                            # left over from a run that was cut off

# The drive is mounted noexec, so the system runs from RAM.
mkdir -p "$R" "$D/user/config" "$D/user/data"
gzip -dc "$D/system.tar.gz" | tar -x -C "$R" -f - || { echo "unpacking failed"; exit 1; }
[ -x "$R/opt/mpc/session" ] || { echo "unpacking failed: no session script"; exit 1; }
echo "unpacked to RAM: $(du -sh "$R" | cut -f1)"

mkdir -p "$R/Drive" "$R/proc" "$R/sys" "$R/dev" "$R/run/udev" "$R/tmp"
mount -o bind /proc "$R/proc" && mount -o bind /sys "$R/sys" && mount -o bind /dev "$R/dev" \
	&& mount -o bind /dev/shm "$R/dev/shm" && mount -o bind "$DRIVE" "$R/Drive" \
	|| { echo "mount failed"; exit 1; }
[ -d /run/udev ] && mount -o bind /run/udev "$R/run/udev"

# where this folder is, as seen from inside
export MPC_APP_DIR="/Drive/Launchers/$(basename "$D")"
export MPC_SCALE="$SCALE" MPC_ROTATION="$ROTATION" MPC_RENDERER="$RENDERER" MPC_LOGS="$LOGS"
export MPC_LONG_PRESS_MS="$LONG_PRESS_MS"
export MPC_INPUT_GAIN_DB="$INPUT_GAIN_DB"
export MPC_EXIT_NOTE="$EXIT_NOTE" MPC_EXIT_HOLD_MS="$EXIT_HOLD_MS"
unset LD_LIBRARY_PATH LD_PRELOAD
chroot "$R" /opt/mpc/session
echo "session ended with status $?"
