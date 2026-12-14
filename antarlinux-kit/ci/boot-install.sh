#!/bin/sh
# CI only: prove the install path from the same ISO.
#   run_vm <mode> <limit_seconds> <wait_pattern> [qemu args...]
# mode install   live boot with a blank virtio disk: the guest installer runs
# mode installed the installed disk boots; the probe must run (runner marker)
# mode plain     the same installed disk without the marker: nothing may run
run_vm() {
	MODE=$1; LIMIT=$2; WAIT=$3; shift 3
	MON="/tmp/mon-$MODE.sock"; SER="evidence/serial-$MODE.log"
	rm -f "$MON"
	: >"$SER"
	MARKER="-smbios type=1,product=AntarCI"
	[ "$MODE" = plain ] && MARKER=""
	# The installer walk needs its own runner mark: the getty starts the walk
	# script for that name and the probe for the ordinary one.
	[ "$MODE" = walk ] && MARKER="-smbios type=1,product=AntarCIWalk"
	# The installed boot needs a real NIC: proving that dhcpcd takes a lease, that a
	# name resolves and that the Alpine index is reachable is the point of that boot.
	# The other modes stay isolated.
	NIC="-nic none"
	[ "$MODE" = installed ] && NIC="-nic user,model=e1000"
	# The installed home desktop is a Wayland session, so nothing inside the guest
	# can click it: xdotool finds no windows there. The machine's own keyboard and
	# mouse drive it instead, through the monitor for keys and QMP for a click at a
	# pixel, which is how the live frames are taken in ci/boot-vm.sh.
	QMP="/tmp/qmp-$MODE.sock"
	INPUT_ARGS=
	if [ "${EDITION_NAME:-}" = home ] && [ "$MODE" = installed ]; then
		rm -f "$QMP"
		INPUT_ARGS="-device qemu-xhci -device usb-tablet -qmp unix:$QMP,server,nowait"
	fi
	# The guest serial goes straight to a file. It used to go through a socket
	# and a reader process, and when that reader died the whole boot record went
	# with it: empty logs on a guest that had plainly booted.
	timeout "$LIMIT" ${QEMU_BIN:-qemu-system-i386} -machine accel=tcg -m "${ANTAR_RAM_MB:-768}" $MARKER $NIC \
		$INPUT_ARGS \
		-display none -no-reboot -no-shutdown -vga std "$@" \
		-monitor unix:"$MON",server,nowait -serial "file:$SER" \
		>"evidence/qemu-$MODE.stderr.log" 2>&1 &
	QPID=$!
	for n in $(seq 1 120); do [ -S "$MON" ] && break; sleep 1; done
	if [ ! -S "$MON" ]; then
		echo "monitor socket unavailable for $MODE" >>"evidence/boot-$MODE.txt"
		cat "evidence/qemu-$MODE.stderr.log" >>"evidence/boot-$MODE.txt" 2>/dev/null || true
		kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null
		return 1
	fi
	# The boot menu is on screen only for the loader's timeout, and a frame
	# taken too late catches the kernel log instead. The walk mode photographs
	# the first six seconds one second at a time, so the menu is caught wherever
	# it is, and how long it stays up is measured rather than assumed.
	if [ "$MODE" = walk ]; then
		n=1
		while [ "$n" -le 6 ]; do
			sleep 1
			printf 'screendump evidence/screen-walk-00-boot-menu-%ss.ppm\n' "$n" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			n=$((n + 1))
		done
	fi
	# The safe-graphics entry is the second item in the loader's menu, and the menu
	# is only up for its ten second timeout. Photograph it, choose the second entry,
	# and let the guest say whether a display came up.
	if [ "$MODE" = safe ]; then
		# Choose the second entry the way the recovery message tells a person to: Down
		# once, then Enter, from the drawn menu. The ISO now carries menu.c32, which is
		# what draws it; if the menu ever stops drawing, these keys reach a loader with
		# no menu, the default entry boots, and the guest says "no /dev/vda attached",
		# which names the fault. Typing the label hid that fault instead of proving it.
		sleep 2
		printf 'screendump evidence/screen-safe-00-boot-menu.ppm\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
		printf 'sendkey down\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
		sleep 1
		printf 'screendump evidence/screen-safe-01-down.ppm\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
		printf 'sendkey ret\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
		sleep 2
		printf 'screendump evidence/screen-safe-02-chosen.ppm\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	fi
	END=$(( $(date +%s) + LIMIT - 45 ))
	while [ "$(date +%s)" -lt "$END" ]; do
		if [ -n "$WAIT" ] && grep -q "$WAIT" "$SER" 2>/dev/null; then
			break
		fi
		if [ -n "${EARLY:-}" ] && [ ! -e "/tmp/early-$MODE" ] && grep -q "$EARLY" "$SER" 2>/dev/null; then
			printf 'screendump evidence/screen-%s-desktop.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/early-$MODE"
		fi
		# The login screen is only on screen until the probe closes it, so it
		# needs its own frame: the release notes say the greeter is Arabic.
		if [ -n "${GREETER:-}" ] && [ ! -e "/tmp/greeter-$MODE" ] && grep -q "$GREETER" "$SER" 2>/dev/null; then
			printf 'screendump evidence/screen-%s-greeter.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/greeter-$MODE"
		fi
		# The installed system keeps its login screen and nothing types into it
		# from inside: the greeter is a Wayland client and the probe has no
		# keyboard there. These keystrokes go in on the emulated keyboard, which
		# is the same path a person's keyboard takes, so a session that appears
		# afterwards is the installed system signing a user in.
		if [ ! -e "/tmp/greeterhome-$MODE" ] && grep -q 'ANTAR_GREETER_READY' "$SER" 2>/dev/null; then
			sleep 15
			printf 'screendump evidence/screen-%s-greeter.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			# lxdm shows the user list first: the password field takes the keyboard only after a
			# Return on the chosen name, and typing before that goes nowhere. The 21:00 run typed
			# five letters and a Return into a list and the greeter was still on screen in the
			# frame - which looked like a broken login and was a keystroke in the wrong place.
			# lxdm's greeter lists the users and asks for the password only after one is chosen.
			# A Return expands the row's "more" panel instead of selecting, which is why two runs
			# typed five letters into a list and the frame afterwards still showed the greeter.
			# The click is at the user row in the frame taken just above, through QMP, because
			# that is the same pointer a person uses.
			if [ -n "${QMP:-}" ] && [ -S "$QMP" ]; then
				python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-greeter.ppm" 675 458 1 >>"evidence/monitor-$MODE.log" 2>&1 || true
				sleep 3
				printf 'screendump evidence/screen-%s-greeter-selected.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			fi
			sleep 1
			for k in a n t a r; do
				printf 'sendkey %s\n' "$k" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
				sleep 1
			done
			sleep 3
			printf 'screendump evidence/screen-%s-greeter-typed.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			printf 'sendkey ret\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
			echo 'typed the test password on the installed login screen' >>"evidence/boot-$MODE.txt"
			: >"/tmp/greeterhome-$MODE"
		fi
		if [ ! -e "/tmp/greeter2-$MODE" ] && grep -q 'GREETER_AFTER' "$SER" 2>/dev/null; then
			printf 'screendump evidence/screen-%s-greeter-after.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/greeter2-$MODE"
		fi
		if [ ! -e "/tmp/greeter3-$MODE" ] && grep -q 'GREETER_TYPED' "$SER" 2>/dev/null; then
			printf 'screendump evidence/screen-%s-greeter-typed.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/greeter3-$MODE"
		fi
		# A guest that powered off is done, whatever it did or did not finish.
		# Without this the step sits out its whole limit on a failed install.
		# The desktop frame, taken once the session has finished painting rather
		# than the moment the marker appeared.
		if [ ! -e "/tmp/frame-$MODE" ] && grep -q 'ANTAR_CI_FRAME_READY' "$SER" 2>/dev/null; then
			printf 'screendump evidence/screen-%s-frame.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/frame-$MODE"
		fi
		# The installed desktop is judged the way the live one is: at the machine's
		# own keyboard and mouse. A frame is taken once the session has settled, the
		# start button is clicked at its pixel in that same frame, the menu's search
		# field is typed into with real keystrokes, and Return launches the first
		# result. Then the menu is reopened and its "all applications" entry is
		# clicked, because the pins are not the whole computer. Each step keeps its
		# own frame so none can be read as another's proof.
		# A settled frame in every edition, not only where the pointer walk runs.
		# The walk needs an input device; a second photograph does not. This frame
		# used to be written only inside the walk's block, and the gate asked for it
		# in every edition, so the light image failed a step for a frame that its own
		# path never took: three runs died there on a tree that was fine.
		if [ ! -e "/tmp/late-$MODE" ] && grep -q 'ANTAR_CI_FRAME_READY' "$SER" 2>/dev/null; then
			sleep 20
			printf 'screendump evidence/screen-%s-desktop_late.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/late-$MODE"
		fi
		if [ ! -e "/tmp/ui-$MODE" ] && [ -n "$INPUT_ARGS" ] && grep -q 'ANTAR_CI_FRAME_READY' "$SER" 2>/dev/null; then
			: >"/tmp/ui-$MODE"
			sleep 20
			printf 'screendump evidence/screen-%s-desktop_late.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-desktop_late.ppm" 530 769 1 >>"evidence/monitor-$MODE.log" 2>&1 || true
			sleep 15
			printf 'screendump evidence/screen-%s-menu.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			for k in k a t e; do printf 'sendkey %s\n' "$k" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1; sleep 1; done
			sleep 6
			printf 'screendump evidence/screen-%s-search.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			printf 'sendkey ret\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
			sleep 20
			printf 'screendump evidence/screen-%s-launch.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			printf 'sendkey alt-f4\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
			sleep 8
			python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-desktop_late.ppm" 530 769 1 >>"evidence/monitor-$MODE.log" 2>&1 || true
			sleep 12
			python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-menu.ppm" 390 528 1 >>"evidence/monitor-$MODE.log" 2>&1 || true
			sleep 10
			printf 'screendump evidence/screen-%s-apps.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
		fi
		# The start menu is only on screen while the probe holds it open, so it
		# gets its own frame, taken while the menu is up.
		if [ ! -e "/tmp/menu-$MODE" ] && grep -q 'ANTAR_CI_MENU_OPEN' "$SER" 2>/dev/null; then
			printf 'screendump evidence/screen-%s-menu.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/menu-$MODE"
		fi
		# The store runs only on the installed boot, and each of its moments is
		# on screen for a few seconds: the package list, the confirm dialog, the
		# moment after the click and the result dialog each get their own frame.
		# The four MSA photographs are taken in the installed session, so their tags
		# belong in this loop and not only in the live boot's.
		for tag in STORE_READY STORE_CONFIRM STORE_INSTALLING STORE_DONE STORE_FAILED STORE_NATIVE DPMS_WAKE KSCREEN_DPMS TRASH_ONE TRASH_EMPTY DELETE_THREE POWER_QUESTION; do
			[ -e "/tmp/shot-$tag-$MODE" ] && continue
			grep -q "ANTAR_CI_${tag}" "$SER" 2>/dev/null || continue
			LOWER=$(printf '%s' "$tag" | tr 'A-Z_' 'a-z-')
			# The marker means the window exists, not that it has been drawn. On this
			# VM a GTK window can take seconds to paint, so the frame is taken a few
			# seconds later and shows what a person actually sees.
			# The installed session switches its output off when it has seen no input
			# for a while, so the store frame is preceded by one harmless keystroke:
			# without it the frame photographs a sleeping screen and the store looks
			# like it never opened.
			if [ "$tag" = STORE_NATIVE ]; then
				printf 'sendkey shift\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
				sleep 2
			fi
			sleep 6
			printf 'screendump evidence/screen-%s-%s.ppm\n' "$MODE" "$LOWER" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			# apk keeps the machine busy for the next half minute, so the install
			# moment gets a second frame later in that stretch as well as the first.
			if [ "$tag" = STORE_INSTALLING ]; then
				sleep 12
				printf 'screendump evidence/screen-%s-%s-late.ppm\n' "$MODE" "$LOWER" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			fi
			: >"/tmp/shot-$tag-$MODE"
		done
		# The installer walk holds each screen for about ten seconds so the frame
		# taken six seconds after its marker shows what a person actually sees.
		for tag in LIVE_DESKTOP MENU LANGUAGE KEYBOARD EXTRA_APPS ACCOUNT ACCOUNT_FILLED DISK PREFLIGHT CONFIRM PROGRESS RESULT; do
			[ -e "/tmp/walk-$tag-$MODE" ] && continue
			grep -q "ANTAR_CI_WALK_${tag}" "$SER" 2>/dev/null || continue
			LOWER=$(printf '%s' "$tag" | tr 'A-Z_' 'a-z-')
			sleep 6
			printf 'screendump evidence/screen-walk-%s.ppm\n' "$LOWER" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/walk-$tag-$MODE"
		done
		if grep -q 'reboot: Power down' "$SER" 2>/dev/null; then
			break
		fi
		sleep 5
	done
	printf 'screendump evidence/screen-%s.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	printf 'info status\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	printf 'quit\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	sleep 2
	kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null
}
