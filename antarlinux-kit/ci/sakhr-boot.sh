#!/bin/sh
# CI only: one QEMU boot of the home ISO whose desktop is the Sakhr session.
#
# The guest drives itself (ci/antar-ci-sakhr, started by the serial getty when the
# runner marks itself with DMI product name AntarCISakhr) and prints a marker for
# each thing it did. This script boots the machine, keeps a frame at every
# marker, records the guest's screen while the walk runs, and writes down what it
# saw. Run it under xvfb-run so QEMU's SDL window has a display to record.
#
#   ISO=/path/to.iso xvfb-run -a -s "-screen 0 1280x800x24" sh ci/sakhr-boot.sh
set -u

ISO=${ISO:?set ISO to the image to boot}
EVID=${EVID:-evidence}
MON=/tmp/mon-sakhr.sock
SER=/tmp/ser-sakhr.sock
FIFO=/tmp/serial-sakhr.in
mkdir -p "$EVID"
rm -f "$MON" "$SER" "$FIFO"
LOG="$EVID/serial-sakhr.log"
: >"$LOG"

echo "iso=$ISO bytes=$(stat -c %s "$ISO") display=${DISPLAY:-none}"
echo "qemu RAM: 4096 MiB, 4 emulated cores, accel=tcg (no KVM on a hosted runner)"

# QEMU's SDL window is created at its 640x480 default and centred, then resized to
# the guest's 1280x800: on a 1280x800 Xvfb screen the window ends up at +320+160,
# so a grab from 0,0 recorded the guest's top-left 960x640 with the panel and the
# right-hand column cut off. Pin the window to the corner of the screen.
SDL_VIDEO_WINDOW_POS=0,0 SDL_VIDEO_CENTERED=0 \
SDL_VIDEODRIVER=x11 timeout 2400 qemu-system-x86_64 \
	-machine accel=tcg -smp 4 -m 4096 \
	-smbios type=1,product=AntarCISakhr \
	-nic none -cdrom "$ISO" -boot d -display sdl \
	-no-reboot -no-shutdown -vga std \
	-monitor unix:"$MON",server,nowait -serial unix:"$SER",server,nowait \
	>"$EVID/qemu-sakhr.stderr.log" 2>&1 &
QPID=$!

n=0
while [ "$n" -lt 120 ]; do
	[ -S "$MON" ] && [ -S "$SER" ] && break
	sleep 1
	n=$((n + 1))
done
if [ ! -S "$SER" ] || [ ! -S "$MON" ]; then
	echo 'FAIL: qemu monitor or serial socket never appeared'
	kill "$QPID" 2>/dev/null
	exit 1
fi

mkfifo "$FIFO"
socat - UNIX-CONNECT:"$SER" <"$FIFO" >"$LOG" 2>&1 &
SPID=$!
exec 3>"$FIFO"

frame() { # $1 = tag
	printf 'screendump %s/screen-sakhr-%s.ppm\n' "$EVID" "$1" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1 || true
}

REC=
DUMPED=' '
n=0
while [ "$n" -lt 900 ]; do
	if [ -z "$REC" ] && grep -q 'ANTAR_CI_SAKHR_VIDEO_START' "$LOG" 2>/dev/null; then
		# Belt and braces: if the host has xdotool, put the guest's window on the
		# corner of the screen so the grab sees the whole screen, panel included.
		{ xwininfo -root -tree 2>/dev/null || echo 'no xwininfo on the host'; } \
			>"$EVID/host-x-tree.txt"
		if command -v xdotool >/dev/null 2>&1; then
			qwin=$(xdotool search --name QEMU 2>/dev/null | head -n 1)
			echo "qemu window: ${qwin:-not found}" >>"$EVID/host-x-tree.txt"
			if [ -n "$qwin" ]; then
				xdotool windowmove "$qwin" 0 0 2>/dev/null
				xdotool windowsize "$qwin" 1280 800 2>/dev/null
				sleep 1
			fi
		fi
		ffmpeg -nostdin -y -loglevel error -f x11grab -framerate 25 \
			-video_size 1280x800 -i "${DISPLAY:-:99}+0,0" -t 120 \
			-c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p \
			"$EVID/sakhr-session.mp4" >"$EVID/ffmpeg.log" 2>&1 &
		REC=$!
		echo "recording started (pid $REC)"
	fi
	if [ -n "$REC" ] && grep -q 'ANTAR_CI_SAKHR_VIDEO_END' "$LOG" 2>/dev/null; then
		sleep 3
		kill -INT "$REC" 2>/dev/null
		wait "$REC" 2>/dev/null
		REC=
		echo "recording stopped"
	fi
	for tag in SESSION_UP MENU_OPENED ALL_APPS_OPENED QUICK_OPENED SLIDER_MOVED EFFECTS_TOGGLED WALK_END; do
		case "$DUMPED" in *" $tag "*) continue ;; esac
		if grep -q "ANTAR_CI_SAKHR_$tag" "$LOG" 2>/dev/null; then
			frame "$tag"
			DUMPED="$DUMPED$tag "
			echo "frame $tag"
		fi
	done
	grep -q 'ANTAR_CI_SAKHR_END' "$LOG" 2>/dev/null && break
	sleep 1
	n=$((n + 1))
done

[ -n "$REC" ] && { kill -INT "$REC" 2>/dev/null; wait "$REC" 2>/dev/null; }

# One question the walk cannot answer about itself: whether the keypress opened
# the menu at all, as opposed to opening it and drawing nothing. Once the guest's
# own script has ended its console is free again, so these lines run in the shell
# that started it, and the shell's own state string says whether the menu is up.
if grep -q 'ANTAR_CI_SAKHR_END' "$LOG" 2>/dev/null; then
	{
		echo 'export DISPLAY=:0 XAUTHORITY=/run/antar-xauth'
		echo 'xdotool key --clearmodifiers super'
		echo 'sleep 2'
		echo 'echo "POSTWALK_STATE=$(sakhr-shell --state 2>&1)"'
		echo 'scrot -o /tmp/postwalk-menu.png >/dev/null 2>&1'
		echo 'echo POSTWALK_SHOT_BEGIN'
		echo 'base64 /tmp/postwalk-menu.png 2>/dev/null'
		echo 'echo POSTWALK_SHOT_END'
		echo 'echo POSTWALK_DONE'
	} >&3
	n=0
	while [ "$n" -lt 20 ]; do
		grep -q 'POSTWALK_DONE' "$LOG" 2>/dev/null && break
		sleep 1
		n=$((n + 1))
	done
fi

printf 'screendump %s/screen-sakhr-final.ppm\n' "$EVID" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1 || true
printf 'info status\n' | socat - UNIX-CONNECT:"$MON" >"$EVID/monitor-sakhr.log" 2>&1 || true
printf 'quit\n' | socat - UNIX-CONNECT:"$MON" >>"$EVID/monitor-sakhr.log" 2>&1 || true
exec 3>&-
sleep 2
kill "$SPID" 2>/dev/null
wait "$SPID" 2>/dev/null
kill "$QPID" 2>/dev/null
wait "$QPID" 2>/dev/null

# What the run has to have produced. Each line is a thing a person would see.
MISSING=
for marker in ANTAR_CI_SAKHR_SESSION_UP ANTAR_CI_MENU_OPENED ANTAR_CI_ALL_APPS_OPENED \
	ANTAR_CI_APP_LAUNCHED ANTAR_CI_WINDOW_OPENED ANTAR_CI_QUICK_OPENED \
	ANTAR_CI_SLIDER_MOVED ANTAR_CI_EFFECTS_TOGGLED ANTAR_CI_SAKHR_WALK_END; do
	grep -q "$marker" "$LOG" || MISSING="$MISSING $marker"
done
grep -q '^PSS_sakhr-shell_KB=' "$LOG" || MISSING="$MISSING PSS"
{
	echo "markers_dumped:$DUMPED"
	echo "video_bytes=$(stat -c %s "$EVID/sakhr-session.mp4" 2>/dev/null || echo 0)"
	grep -q 'ANTAR_CI_APP_LAUNCHED' "$LOG" || echo 'app_launched_from_menu=no (the menu row was clicked and no new window appeared; see shot-allapps.png and shot-app.png)'
	grep -q 'ANTAR_CI_WINDOW_OPENED' "$LOG" || echo 'window_opened=no'
	if [ -n "$MISSING" ]; then
		echo "FAIL: missing:$MISSING"
	else
		echo 'PASS: every step of the walk reported itself'
	fi
} | tee "$EVID/sakhr-verdict.txt"

[ -z "$MISSING" ]
