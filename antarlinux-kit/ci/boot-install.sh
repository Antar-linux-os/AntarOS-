#!/bin/sh
# CI only: prove the install path from the same ISO.
#   run_vm <mode> <limit_seconds> <wait_pattern> [qemu args...]
# mode install   live boot with a blank virtio disk: the guest installer runs
# mode installed the installed disk boots; the probe must run (runner marker)
# mode plain     the same installed disk without the marker: nothing may run
run_vm() {
	MODE=$1; LIMIT=$2; WAIT=$3; shift 3
	MON="/tmp/mon-$MODE.sock"; SER="/tmp/ser-$MODE.sock"
	rm -f "$MON" "$SER" "/tmp/serial-$MODE.in"
	MARKER="-smbios type=1,product=AntarCI"
	[ "$MODE" = plain ] && MARKER=""
	timeout "$LIMIT" qemu-system-i386 -machine accel=tcg -m 768 $MARKER -nic none \
		-display none -no-reboot -no-shutdown -vga std "$@" \
		-monitor unix:"$MON",server,nowait -serial unix:"$SER",server,nowait \
		>"evidence/qemu-$MODE.stderr.log" 2>&1 &
	QPID=$!
	for n in $(seq 1 60); do [ -S "$SER" ] && break; sleep 1; done
	if [ ! -S "$SER" ]; then
		echo "serial socket unavailable for $MODE" >>"evidence/boot-$MODE.txt"
		kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null
		return 1
	fi
	socat - UNIX-CONNECT:"$SER" >"evidence/serial-$MODE.log" 2>&1 &
	SPID=$!
	END=$(( $(date +%s) + LIMIT - 45 ))
	while [ "$(date +%s)" -lt "$END" ]; do
		if [ -n "$WAIT" ] && grep -q "$WAIT" "evidence/serial-$MODE.log" 2>/dev/null; then
			break
		fi
		sleep 5
	done
	printf 'screendump evidence/screen-%s.ppm\n' "$MODE" | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	printf 'info status\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	printf 'quit\n' | socat - UNIX-CONNECT:"$MON" >>"evidence/monitor-$MODE.log" 2>&1
	sleep 2
	kill "$SPID" 2>/dev/null; wait "$SPID" 2>/dev/null
	kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null
}
