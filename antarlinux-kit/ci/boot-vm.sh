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
	# The program that drives the guest comes from this checkout and not from the
	# image, so a check can be corrected without rebuilding the thing it measures: the
	# ci directory is attached as a small read-only disk and the getty is told its
	# device through the DMI serial field. CI_DELIVER=1 asks for it; without it the
	# boot is exactly what it was, because an image that predates the getty change
	# would ignore the field and the disk either way.
	DELIVER_ARGS=
	if [ "${CI_DELIVER:-0}" = 1 ] && [ -f "${CI_MEDIA:-$PWD/antarlinux-kit/ci}/antar-ci-guest-probe" ]; then
		MARKER="-smbios type=1,product=AntarCI,serial=ci-deliver:/dev/sda"
		# Read-write, spelled out: QEMU's vvfat driver opens the directory read-only
		# unless the "rw:" prefix is given, and a read-only node behind a writable IDE
		# device is refused outright - "Block node is read-only" - so the machine never
		# starts. That is what happened on 13 December: the capture step reported a
		# captured desktop while QEMU had never run. The guest mounts the disk read-only,
		# so nothing writes to the checkout either way.
		DELIVER_ARGS="-drive file=fat:rw:${CI_MEDIA:-$PWD/antarlinux-kit/ci},format=raw,if=ide"
	fi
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
	# The home desktop does not need a network to prove itself, and a guest with a
	# default route cannot answer the question the store test asks: whether the
	# disc alone can install a bundled program. QEMU adds a user-mode NIC by
	# default, so this turns it off rather than leaving it to a default.
	NET="-nic none"
	# -no-reboot stops a guest that resets from taking the run with it, but the
	# restart control is exactly a guest reset that has to happen: with it in
	# place the machine would exit instead of coming back and the second half of
	# the power test could not run.
	NR="-no-reboot"
	[ "${POWER_TEST:-0}" = 1 ] || [ "${EDITION_NAME:-}" != home ] || [ "${MODE:-}" != bios ] || NR=""
	timeout 2700 ${QEMU_BIN:-qemu-system-i386} -machine accel=tcg -smp 4 -m "${ANTAR_RAM_MB:-768}" $MARKER $DELIVER_ARGS $INPUT_ARGS $NET "$@" -cdrom "$ISO" -boot d \
		-display none $NR -no-shutdown -vga "${VGA:-std}" \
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
		# The last four are the strings a person reads: the trash count, the empty
		# trash, the plural permanent-delete question and the shutdown question. Each
		# is raised by the guest right after it puts the window on screen.
		for tag in FRAME DESKTOP_LATE MENU SHORTCUT BROWSER STORE SETTINGS ARABIC WALLPAPER WALLPAPER_LIGHT LOGO_TALL TRASH_ONE TRASH_EMPTY DELETE_THREE POWER_QUESTION; do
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
                    # The six pins are not the whole computer, and a beginner
                    # cannot reach VLC by typing a name he has never seen. The
                    # menu's own "all applications" entry is clicked here, and the
                    # frame shows whether the list it opens really lists the
                    # programs that are installed.
                    printf 'sendkey alt-f4\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
                    sleep 8
                    python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-$LOWER.ppm" 530 769 1
                    sleep 12
                    python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-menu.ppm" 390 528 1
                    sleep 10
                    printf 'screendump evidence/screen-%s-apps.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-apps.log" 2>&1 || true
                    # GParted is a core program now, so the same route a beginner
                    # takes is walked: close the list, reopen the menu, type its
                    # name, photograph the result and press Return. Opening the
                    # program changes nothing on disk until an operation is applied,
                    # and no operation is applied here.
                    printf 'sendkey alt-f4\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
                    sleep 6
                    python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-$LOWER.ppm" 530 769 1
                    sleep 10
                    for k in g p a r t e d; do printf 'sendkey %s\n' "$k" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1; sleep 1; done
                    sleep 6
                    printf 'screendump evidence/screen-%s-gparted-search.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-gparted.log" 2>&1 || true
                    printf 'sendkey ret\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
                    sleep 20
                    printf 'screendump evidence/screen-%s-gparted-open.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >"evidence/monitor-$MODE-gparted.log" 2>&1 || true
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
	# The menu draws three session controls. Drawing them is not the same as their
	# working, so this clicks each one and writes down what the machine did:
	# lock has to raise a lock screen and give the desktop back when the password
	# is typed, restart has to bring the machine up again on its own, shutdown has
	# to power it off. Frames sit beside the answers in power-proof.txt.
	if [ "${EDITION_NAME:-}" = home ] && [ "$MODE" = bios ] && [ "${POWER_TEST:-0}" = 1 ]; then
		PWR="evidence/power-proof.txt"
		: >"$PWR"
		menu_open() {
			# The frame argument only tells the clicker the guest's resolution; the
			# desktop frame is the one that certainly exists at this point, since
			# the final screen-$MODE.ppm is written after this block runs.
			python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-desktop_late.ppm" 530 769 1 >/dev/null 2>&1
			sleep 15
			printf 'screendump evidence/screen-%s-power-menu.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE-power.log" 2>&1 || true
		}
		menu_open
		# اقفل, the lock button of the power row.
		python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-power-menu.ppm" 691 706 1 >/dev/null 2>&1
		sleep 20
		printf 'screendump evidence/screen-%s-lock.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE-power.log" 2>&1 || true
		# Plasma's lock screen shows only the clock until it is touched, and the
		# first keystroke that reveals the password field is swallowed: build 75
		# typed five letters and the field showed three dots, so the password was
		# wrong and the screen stayed locked. Click it first, then type.
		python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-lock.ppm" 640 500 1 >/dev/null 2>&1
		sleep 5
		printf 'screendump evidence/screen-%s-lock-field.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE-power.log" 2>&1 || true
		for k in a n t a r; do
			printf 'sendkey %s\n' "$k" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
			sleep 2
		done
		sleep 3
		printf 'screendump evidence/screen-%s-lock-typed.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE-power.log" 2>&1 || true
		printf 'sendkey ret\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1
		sleep 25
		printf 'screendump evidence/screen-%s-unlock.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE-power.log" 2>&1 || true
		# أعد التشغيل, the restart button. The probe's desktop marker appears once
		# per boot, so a second one is the machine having come back by itself.
		menu_open
		python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-power-menu.ppm" 530 706 1 >/dev/null 2>&1
		# The probe is started again by the serial getty after it exits, so its
		# desktop marker appears several times in one boot: build 75 read that as a
		# restart and passed a control nothing had exercised. The kernel prints its
		# version once per boot, so a second one is the machine having come back.
		BOOTS_BEFORE=$(grep -c 'Linux version' "evidence/serial-$MODE.log" 2>/dev/null)
		LATE_BEFORE=$(grep -c 'ANTAR_CI_DESKTOP_LATE_READY' "evidence/serial-$MODE.log" 2>/dev/null)
		RESTART=FAIL
		p=0
		while [ "$p" -lt 600 ]; do
			[ "$(grep -c 'Linux version' "evidence/serial-$MODE.log" 2>/dev/null)" -gt "$BOOTS_BEFORE" ] && { RESTART=PASS; break; }
			sleep 5
			p=$((p + 5))
		done
		echo "boots_before_restart=$BOOTS_BEFORE" >>"$PWR"
		printf 'screendump evidence/screen-%s-restart.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE-power.log" 2>&1 || true
		echo "restart_control=$RESTART" >>"$PWR"
		# The second boot has to reach a desktop before the power-off control can
		# be reached: the button lives in the panel.
		p=0
		while [ "$p" -lt 600 ]; do
			[ "$(grep -c 'ANTAR_CI_DESKTOP_LATE_READY' "evidence/serial-$MODE.log" 2>/dev/null)" -gt "$LATE_BEFORE" ] && break
			sleep 5
			p=$((p + 5))
		done
		sleep 20
		printf 'screendump evidence/screen-%s-second-boot.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE-power.log" 2>&1 || true
		# أطفئ, the power-off button of the second boot.
		menu_open
		python3 antarlinux-kit/ci/qmp-click.py "$QMP" "evidence/screen-$MODE-power-menu.ppm" 387 706 1 >/dev/null 2>&1
		POWEROFF=FAIL
		p=0
		while [ "$p" -lt 240 ]; do
			if printf 'info status\n' | socat - UNIX-CONNECT:"$MON" 2>/dev/null | grep -qi 'shutdown'; then
				POWEROFF=PASS
				break
			fi
			sleep 5
			p=$((p + 5))
		done
		printf 'screendump evidence/screen-%s-poweroff.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE-power.log" 2>&1 || true
		echo "shutdown_control=$POWEROFF" >>"$PWR"
		echo '--- serial tail after the shutdown control ---' >>"$PWR"
		tail -n 15 "evidence/serial-$MODE.log" >>"$PWR" 2>/dev/null || true
	fi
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
