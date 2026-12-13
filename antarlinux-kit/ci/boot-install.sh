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
	# The safe-graphics boot is the same harness image booted from the second menu
	# entry, so it carries the same runner mark and the harness recognises the entry
	# from its own kernel command line.
	[ "$MODE" = safe ] && MARKER="-smbios type=1,product=AntarCIWalk"
	# The installed boot needs a real NIC: proving that dhcpcd takes a lease, that a
	# name resolves and that the Alpine index is reachable is the point of that boot.
	# The other modes stay isolated.
	NIC="-nic none"
	[ "$MODE" = installed ] && NIC="-nic user,model=e1000"
	# The guest serial goes straight to a file. It used to go through a socket
	# and a reader process, and when that reader died the whole boot record went
	# with it: empty logs on a guest that had plainly booted.
	# The guest's architecture picks the emulator: qemu-system-i386's default CPU
	# has no long mode, so an x86_64 ISO started that way boots to a black screen
	# and an empty serial, with no error anywhere. ANTAR_ARCH says which guest it is.
	QEMU=${QEMU_BIN:-}
	if [ -z "$QEMU" ]; then
		case "${ANTAR_ARCH:-x86_64}" in
			x86|i386|i686) QEMU=qemu-system-i386 ;;
			*) QEMU=qemu-system-x86_64 ;;
		esac
	fi
	timeout "$LIMIT" "$QEMU" -machine accel=tcg -m 768 $MARKER $NIC \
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
	# The boot menu is on screen for the loader's ten second timeout only, so
	# the walk mode photographs it before anything else.
	if [ "$MODE" = walk ]; then
		sleep 5
		printf 'screendump evidence/screen-walk-00-boot-menu.ppm\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	fi
	# The safe-graphics entry is the second item in the loader's menu, and the menu
	# is only up for its ten second timeout. Photograph it, choose the second entry,
	# and let the guest say whether a display came up.
	if [ "$MODE" = safe ]; then
		# Type the label at the loader instead of pressing Down in a menu. The menu is
		# drawn by menu.c32 and this image has never shown one on the CI machine: the
		# frames at four seconds are already the kernel printing, so Down and Enter
		# arrived at a running kernel and the default entry booted every time. A prompt
		# accepts the label whether or not the menu draws, and the label is the thing
		# the recovery message names, so it is the right thing to type.
		sleep 2
		printf 'screendump evidence/screen-safe-00-boot-menu.ppm\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
		for k in a n t a r s a f e; do
			printf 'sendkey %s\n' "$k" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			sleep 1
		done
		printf 'screendump evidence/screen-safe-01-typed.ppm\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
		printf 'sendkey ret\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
		sleep 2
		printf 'screendump evidence/screen-safe-02-chosen.ppm\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	fi
	END=$(( $(date +%s) + LIMIT - 45 ))
	# A guest that has printed nothing on the serial port has not started, and
	# waiting the full limit to discover that costs a build every time it happens:
	# the safe-graphics step once held a runner for fifteen minutes to report a blank
	# serial and a screen that said "No bootable device". First output is a different
	# question from the marker, so it gets its own deadline.
	FIRST_DEADLINE=$(( $(date +%s) + ${FIRST_OUTPUT:-120} ))
	while [ "$(date +%s)" -lt "$END" ]; do
		if [ -n "$WAIT" ] && grep -q "$WAIT" "$SER" 2>/dev/null; then
			break
		fi
		if [ ! -s "$SER" ] && [ "$(date +%s)" -ge "$FIRST_DEADLINE" ]; then
			echo "run_vm $MODE: the guest printed nothing on the serial port in ${FIRST_OUTPUT:-120}s, so it never started; waiting for '$WAIT' would only spend the runner's budget" >&2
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
		if [ ! -e "/tmp/safeframe-$MODE" ] && grep -q 'ANTAR_CI_SAFE_FRAME' "$SER" 2>/dev/null; then
			printf 'screendump evidence/screen-%s-desktop.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/safeframe-$MODE"
		fi
		if [ ! -e "/tmp/frame-$MODE" ] && grep -q 'ANTAR_CI_FRAME_READY' "$SER" 2>/dev/null; then
			printf 'screendump evidence/screen-%s-frame.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
			: >"/tmp/frame-$MODE"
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
		for tag in STORE_READY STORE_CONFIRM STORE_INSTALLING STORE_DONE STORE_FAILED; do
			[ -e "/tmp/shot-$tag-$MODE" ] && continue
			grep -q "ANTAR_CI_${tag}" "$SER" 2>/dev/null || continue
			LOWER=$(printf '%s' "$tag" | tr 'A-Z_' 'a-z-')
			# The marker means the window exists, not that it has been drawn. On this
			# VM a GTK window can take seconds to paint, so the frame is taken a few
			# seconds later and shows what a person actually sees.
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
