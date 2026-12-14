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
# The walk the guest runs is the instrument, so it comes from this checkout and not
# from the image: the ci directory is attached as a small disk and the getty is told
# its device through the DMI serial field. Editing a check then costs a dispatch, not
# a rebuild of the thing being measured.
CI_MEDIA=${CI_MEDIA:-$(cd "$(dirname "$0")" && pwd)}
test -f "$CI_MEDIA/antar-ci-sakhr" || { echo "no walk in $CI_MEDIA" >&2; exit 1; }
MON=/tmp/mon-sakhr.sock
SER=/tmp/ser-sakhr.sock
FIFO=/tmp/serial-sakhr.in
mkdir -p "$EVID"
rm -f "$MON" "$SER" "$FIFO"
LOG="$EVID/serial-sakhr.log"
: >"$LOG"

echo "iso=$ISO bytes=$(stat -c %s "$ISO") display=${DISPLAY:-none}"
echo "ci_media=$CI_MEDIA as /dev/sda (vvfat, mounted read-only in the guest), walk source decided in the guest"
echo "qemu RAM: 4096 MiB, 4 emulated cores, accel=tcg (no KVM on a hosted runner), one sound card with no audio backend"

# QEMU's SDL window is created at its 640x480 default and centred, then resized to
# the guest's 1280x800: on a 1280x800 Xvfb screen the window ends up at +320+160,
# so a grab from 0,0 recorded the guest's top-left 960x640 with the panel and the
# right-hand column cut off. SDL_VIDEO_WINDOW_POS does not help, because QEMU asks
# for a centred window by name, so the display is taken full screen: the guest is
# then the whole screen and the grab has nothing to miss.
# The walk arrives on a second CD-ROM, as an ISO9660 built from this checkout at boot
# time. The first attempt exposed the directory to QEMU as a FAT disk (vvfat), and QEMU
# refused it twice - "Block node is read-only" with a read-only node and again with a
# writable one - so the transport, not the guest, was the thing that failed. ISO9660 is
# the one filesystem here that is already proven inside the guest: the machine boots
# from a disc, so the driver is loaded before anything of ours runs.
#
# A boot that cannot start is not a finding about the image, and it must not become a
# finding about the image either: if QEMU is gone a few seconds after launch, the walk
# stops here and says why. Booting on without the disk would run the copy of the walk
# baked into the image, and a result labelled as a walk of this checkout while measuring
# the previous one is the failure this whole mechanism exists to end. A missing
# instrument is a reason not to measure, not a reason to measure with the wrong one.
start_qemu() {
SDL_VIDEO_WINDOW_POS=0,0 SDL_VIDEO_CENTERED=0 \
SDL_VIDEODRIVER=x11 timeout 2400 qemu-system-x86_64 \
	-full-screen \
	-machine accel=tcg -smp 4 -m 4096 \
	$SMBIOS_ARGS \
	$DELIVER_ARGS \
	-nic none -cdrom "$ISO" -boot d -display sdl \
	-no-reboot -no-shutdown -vga std \
	-audiodev driver=none,id=snd0 -device intel-hda -device hda-duplex,audiodev=snd0 \
	-monitor unix:"$MON",server,nowait -serial unix:"$SER",server,nowait \
	>"$EVID/qemu-sakhr.stderr.log" 2>&1 &
QPID=$!
}

CI_ISO=${CI_ISO:-/tmp/antar-ci-$(basename "$CI_MEDIA")-$$.iso}
genisoimage -quiet -R -J -V SAKHRCI -o "$CI_ISO" "$CI_MEDIA" || {
	echo "could not build the walk's disc from $CI_MEDIA" >&2
	exit 1
}
echo "ci_media=$CI_MEDIA as $CI_ISO ($(stat -c %s "$CI_ISO") bytes) on /dev/sr1"
# Which /dev/sr* this disc becomes is decided by the controller index, and the boot
# ISO takes one of them: `-cdrom` is index=2 on the default IDE bus, so the walk's disc
# at index=1 is the first CD the kernel finds, /dev/sr0, and the Alpine disc is sr1.
# The first attempt named sr1 and mounted the boot disc instead, found no walk in it,
# and fell back to the image's copy without saying so - which is why the log still read
# `ci_program_source=image`.
# The serial carries a list of names to try, and qemu splits its own options on commas:
# a comma inside the value ends it, and everything after it is read as more qemu options.
# On 12 December that is what happened - the machine never started, and the walk aborted
# saying the walk disk was not attached, which was true but not the reason. The list is
# joined with a semicolon, which qemu does not treat as a separator, and a comma anywhere
# in it stops the walk here with the reason instead of one boot later.
CI_SERIAL_SEP=';'
CI_DELIVERY_SERIAL="ci-deliver:/dev/disk/by-label/SAKHRCI${CI_SERIAL_SEP}/dev/sr0${CI_SERIAL_SEP}/dev/sr1"
case "$CI_DELIVERY_SERIAL" in
*','*)
	echo 'the DMI serial must not contain a comma: qemu reads it as an option separator' >&2
	exit 1
	;;
esac
if [ "${#CI_DELIVERY_SERIAL}" -gt 64 ]; then
	echo "the DMI serial is ${#CI_DELIVERY_SERIAL} characters; SMBIOS type 1 truncates at 64" >&2
	exit 1
fi
echo "ci_delivery_serial=$CI_DELIVERY_SERIAL (${#CI_DELIVERY_SERIAL} characters)"
SMBIOS_ARGS="-smbios type=1,product=AntarCISakhr,serial=$CI_DELIVERY_SERIAL"
DELIVER_ARGS="-drive file=$CI_ISO,media=cdrom,index=1,readonly=on"
start_qemu
sleep 8
if ! kill -0 "$QPID" 2>/dev/null; then
	echo "qemu stopped with the delivery disk attached:" >&2
	head -n 3 "$EVID/qemu-sakhr.stderr.log" >&2
	cp "$EVID/qemu-sakhr.stderr.log" "$EVID/qemu-delivery-rejected.log"
	echo 'walk_source=aborted (the machine did not start with the walk disk attached; nothing was measured)' \
		| tee "$EVID/sakhr-verdict.txt"
	wait "$QPID" 2>/dev/null
	exit 1
fi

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
RECORDED=
DUMPED=' '
# The walk grew: three chrome frames, the per-terminal survey and the catalogue
# check pushed it past the fifteen minutes this loop used to allow, and the run at
# 00:25 was cut after TERM_LXTERMINAL with its end marker never printed. The
# budget is twenty-five minutes, inside the forty the QEMU process itself gets.
WALK_WAIT=1500
n=0
while [ "$n" -lt "$WALK_WAIT" ]; do
	# The guest's serial getty starts its probe again once the first one ends,
	# and a second VIDEO_START would start a second recording over the first one.
	# The first END is the end of the walk.
	# The Qt application frames name themselves: the walk prints ANTAR_CI_QT_<APP> while
	# the window is up, and every distinct name gets its own frame. A static list cannot
	# know which of them is installed in the image being walked.
	for tag in $(grep -o 'ANTAR_CI_QT_[A-Za-z0-9_]*' "$LOG" 2>/dev/null | sort -u); do
		case "$DUMPED" in *" $tag "*) continue ;; esac
		frame "$tag"
		DUMPED="$DUMPED$tag "
		echo "frame $tag"
	done
	grep -q 'ANTAR_CI_SAKHR_END' "$LOG" 2>/dev/null && break
	if [ -z "$RECORDED" ] && [ -z "$REC" ] && grep -q 'ANTAR_CI_SAKHR_VIDEO_START' "$LOG" 2>/dev/null; then
		RECORDED=1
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
	# Every step gets a frame, including the ones that failed: the list used to hold
	# only the success markers, so the steps that went wrong were exactly the steps
	# with no picture, and a marker was the only evidence of them. A failure has to
	# be lookable, or the walk reports a conclusion instead of a fact.
	for tag in SESSION_UP MENU_OPENED MENU_NOT_OPENED ALL_APPS_OPENED ALL_APPS_EMPTY \
		PINNED_OPENED PINNED_OPEN_FAILED \
		APP_LAUNCHED APP_NOT_LAUNCHED WINDOW_OPENED WINDOW_NOT_OPENED \
		STORE_OPENED STORE_IS_THE_OLD_LIST STORE_TITLE_OK STORE_TITLE_MISSING \
		STORE_GEOMETRY_OK STORE_GEOMETRY_WRONG STORE_LIST_OK STORE_LIST_BAD \
		QUICK_OPENED QUICK_NOT_OPENED SLIDER_MOVED EFFECTS_TOGGLED \
		DESKTOP_RESTORED DESKTOP_LEFT_SHOWING \
		SUDO_NARROW STORE_CAN_INSTALL VLC_OPENED PLAYER_OPENED PLAYER_FAILED \
		NETWORK_MARK_OPENED FILES_OPENED THEME_RED TRASH_WATCHED TRASH_EMPTY \
		KDE_DARK_CHROME KONSOLE_AR_OK KONSOLE_AR_BAD KONSOLE_AR_UNCHECKED \
		LAUNCH_NOTICE LAUNCH_NOTICE_MISSING \
		TERM_SURVEY TERM_KONSOLE TERM_QTERMINAL TERM_LXTERMINAL \
		TERM_XTERM WALK_END; do
		case "$DUMPED" in *" $tag "*) continue ;; esac
		# The guest prints SESSION_UP and WALK_END under ANTAR_CI_SAKHR_ and the
		# rest under ANTAR_CI_ alone, so a frame was only ever kept for two of
		# the steps: the store and the quick settings had no picture at all.
		if grep -q -e "ANTAR_CI_SAKHR_$tag" -e "ANTAR_CI_$tag" "$LOG" 2>/dev/null; then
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

# Whether the walk ended by itself or was cut is written down where the verdict can
# read it: a walk stopped by this budget has steps that never ran, and that must not
# be indistinguishable from a walk that finished.
if grep -q 'ANTAR_CI_SAKHR_END' "$LOG" 2>/dev/null; then
	echo "walk_end=reported"
else
	echo "walk_end=cut (no ANTAR_CI_SAKHR_END after ${WALK_WAIT}s; the steps after the last frame above never ran)"
fi | tee -a "$EVID/walk-end.txt"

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
	ANTAR_CI_PINNED_OPENED \
	ANTAR_CI_APP_LAUNCHED ANTAR_CI_WINDOW_OPENED ANTAR_CI_QUICK_OPENED \
	ANTAR_CI_SLIDER_MOVED ANTAR_CI_EFFECTS_TOGGLED ANTAR_CI_SAKHR_WALK_END; do
	grep -q "$marker" "$LOG" || MISSING="$MISSING $marker"
done
# The pinned tile is a thing a person clicks in the first minute. It used to be
# reported as a failure inside the guest and the run still finished green, so the
# only record was a line in a serial log: a step that says it failed has to fail
# the run, or it is not a check.
grep -q 'ANTAR_CI_PINNED_OPEN_FAILED' "$LOG" && MISSING="$MISSING pinned_tile_no_window"
# The terminal's Arabic is a claim about the first application a person opens.
# A run where the compiled catalogue was not read, or was read and still carries
# the machine strings, has not proven it, so it fails like a missing step.
grep -q 'ANTAR_CI_KONSOLE_AR_OK' "$LOG" || MISSING="$MISSING konsole_arabic"
# The launcher's failure notice is a claim about what a person sees when a program
# will not start, and it is only true if it was seen: a launch that fails quietly
# looks exactly like a launch that worked.
grep -q 'ANTAR_CI_LAUNCH_NOTICE' "$LOG" || MISSING="$MISSING launch_notice"
grep -q '^PSS_sakhr-shell_KB=' "$LOG" || MISSING="$MISSING PSS"
{
	echo "markers_dumped:$DUMPED"
	echo "video_bytes=$(stat -c %s "$EVID/sakhr-session.mp4" 2>/dev/null || echo 0)"
	# Which copy of the walk ran: the one in this checkout, or the one baked into the
	# image. Without this line a delivery that silently failed looks like a walk that
	# quietly tested the old script again.
	echo "walk_source=$(grep -m1 '^ci_program_source=' "$LOG" 2>/dev/null || echo 'not reported')"
	grep -q 'ANTAR_CI_APP_LAUNCHED' "$LOG" || echo 'app_launched_from_menu=no (the menu row was clicked and no new window appeared; see shot-allapps.png and shot-app.png)'
	grep -q 'ANTAR_CI_WINDOW_OPENED' "$LOG" || echo 'window_opened=no'
	if [ -n "$MISSING" ]; then
		echo "FAIL: missing:$MISSING"
	else
		echo 'PASS: every step of the walk reported itself'
	fi
} | tee "$EVID/sakhr-verdict.txt"

[ -z "$MISSING" ]
