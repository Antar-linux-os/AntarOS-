#!/bin/sh
# CI only: one QEMU boot of the ISO, the guest serial probe captured, one
# screendump. Sourced by the build workflow steps.
#   usage: boot_vm <mode> <vga> [extra qemu arguments...]
# The QEMU process is capped by timeout, so a boot that never hands back its
# serial socket cannot hold the job.
boot_vm() {
	MODE="$1"; VGA="$2"; shift 2
	MON="/tmp/mon-$MODE.sock"; SER="/tmp/ser-$MODE.sock"; QMP="/tmp/qmp-$MODE.sock"
	rm -f "$MON" "$SER" "$QMP" "/tmp/serial-$MODE.in"
	# The runner marks itself so the guest probe runs; without the marker the
	# guest starts nothing. Set ANTAR_NO_MARKER=1 for the control boot.
	MARKER="-smbios type=1,product=AntarCI"
	[ "${ANTAR_NO_MARKER:-0}" = 1 ] && MARKER=""
	# The guest probe walks the desktop: it opens the start menu, the browser, the
	# settings, an Arabic window and then the store, holding each state long enough
	# for a frame, and a software-rendered guest is slow. At 1500 s the run was
	# killed while the store was still installing and every frame after it was
	# lost, so the cap now sits well above a full walk.
	# Four emulated cores: a Plasma session draws with the CPU, and on one core
	# the shell could not paint a frame before the cap. thread=multi is not a
	# machine property in this QEMU (it failed with "Property ...thread not
	# found"), and multi-threaded TCG is the default for x86 guests, so -smp
	# alone is what is needed.
	INPUT_ARGS=
	[ "${EDITION_NAME:-}" != home ] || INPUT_ARGS="-device qemu-xhci -device usb-tablet -qmp unix:$QMP,server,nowait"
	timeout 2700 ${QEMU_BIN:-qemu-system-i386} -machine accel=tcg -smp 4 -m "${ANTAR_RAM_MB:-768}" $MARKER $INPUT_ARGS "$@" -cdrom "$ISO" -boot d \
		-display none -no-reboot -no-shutdown -vga "${VGA:-std}" \
		-monitor unix:"$MON",server,nowait -serial unix:"$SER",server,nowait \
		>"evidence/qemu-$MODE.stderr.log" 2>&1 &
	QPID=$!
	for n in $(seq 1 120); do [ -S "$MON" ] && break; sleep 1; done
	for n in $(seq 1 120); do [ -S "$SER" ] && break; sleep 1; done
	if [ ! -S "$SER" ]; then
		echo "serial socket unavailable for $MODE" | tee "evidence/boot-$MODE.txt"
		kill "$QPID" 2>/dev/null || true
		wait "$QPID" || true
		return 0
	fi
	mkfifo "/tmp/serial-$MODE.in"
	socat - UNIX-CONNECT:"$SER" <"/tmp/serial-$MODE.in" >"evidence/serial-$MODE.log" 2>&1 &
	SPID=$!
	exec 3>"/tmp/serial-$MODE.in"
	n=0
	# One frame per marker the guest raises, each saved on its own so a
	# picture of the menu, the browser and the store can be checked apart.
	DUMPED=' '
	while [ "$n" -lt 700 ]; do
		grep -q 'ANTAR_CI_GUEST_PROBE_END' "evidence/serial-$MODE.log" 2>/dev/null && break
		for tag in FRAME DESKTOP_LATE MENU SHORTCUT BROWSER STORE SETTINGS ARABIC; do
			case "$DUMPED" in *" $tag "*) continue ;; esac
			if grep -q "ANTAR_CI_${tag}_" "evidence/serial-$MODE.log" 2>/dev/null; then
				# Six to eight seconds after the marker: a menu or a window that
				# was asked for at that instant has finished drawing by then, so
				# the frame shows what a person actually sees, not a half-painted
				# rectangle.
				sleep 7
				LOWER=$(printf '%s' "$tag" | tr 'A-Z' 'a-z')
				printf 'screendump evidence/screen-%s-%s.ppm\n' "$MODE" "$LOWER" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-$LOWER.log" 2>&1 || true
                if [ "$tag" = DESKTOP_LATE ] && [ "${EDITION_NAME:-}" = home ]; then
                    python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-$LOWER.ppm" 530 769 1
                    sleep 20
                    printf 'screendump evidence/screen-%s-menu.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-menu.log" 2>&1 || true
                    # The search field takes focus when the menu opens, so real
                    # keystrokes go straight into it while it is still the front
                    # window: the frame after typing shows the results list, and
                    # Return launches the first result.
                    for k in k a t e; do printf 'sendkey %s\n' "$k" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1; sleep 1; done
                    sleep 6
                    printf 'screendump evidence/screen-%s-search.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-search.log" 2>&1 || true
                    printf 'sendkey ret\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
                    sleep 20
                    printf 'screendump evidence/screen-%s-launch.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-launch.log" 2>&1 || true
                    # Close what the search opened, then prove the two other ways
                    # into an app separately, so no frame can be read as another
                    # proof: a click on a pinned tile, then the desktop shortcut.
                    printf 'sendkey alt-f4\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
                    sleep 8
                    python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-$LOWER.ppm" 530 769 1
                    sleep 15
                    # Kate, the first tile of the second row in the menu frame.
                    python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-$LOWER.ppm" 398 635 1
                    sleep 25
                    printf 'screendump evidence/screen-%s-tile.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-tile.log" 2>&1 || true
                    printf 'sendkey alt-f4\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
                    sleep 8
                    python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-$LOWER.ppm" 291 40 2
                    sleep 25
                    printf 'screendump evidence/screen-%s-shortcut.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-shortcut.log" 2>&1 || true
                fi
				DUMPED="$DUMPED$tag "
			fi
		done
		sleep 2
		n=$((n + 1))
	done
	if grep -q 'ANTAR_CI_GUEST_PROBE_BEGIN' "evidence/serial-$MODE.log"; then
		echo 'Guest diagnostics captured on serial output' >>"evidence/boot-$MODE.txt"
	else
		echo 'Guest diagnostic getty output missing' >>"evidence/boot-$MODE.txt"
	fi
	if grep -q '^=== HOME_SESSION ===' "evidence/serial-$MODE.log"; then
		echo 'Native Wayland path: judge the actual screenshot and HOME_SESSION evidence' >>"evidence/boot-$MODE.txt"
	elif grep -q 'ANTAR_X_VERDICT healthy' "evidence/serial-$MODE.log"; then
		echo 'X health confirmed before screenshot' >>"evidence/boot-$MODE.txt"
	else
		echo 'X health not confirmed before screenshot' >>"evidence/boot-$MODE.txt"
	fi
	grep 'ANTAR_X_VERDICT' "evidence/serial-$MODE.log" | tail -n 1 >>"evidence/boot-$MODE.txt" 2>/dev/null || true
	printf 'screendump evidence/screen-%s.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE.log" 2>&1 || true
	printf 'info status\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1 || true
	printf 'quit\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1 || true
	exec 3>&-
	sleep 2
	kill "$SPID" 2>/dev/null || true
	wait "$SPID" || true
	kill "$QPID" 2>/dev/null || true
	wait "$QPID" || true
}
