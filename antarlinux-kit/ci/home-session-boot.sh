#!/bin/sh
# CI only: one boot of the staged Home image to read why its Sakhr session ends.
#
# The DMI product name is the marker that selects the guest probe: with
# AntarCISession the serial getty runs ci/antar-ci-session, which watches the
# session from outside and reads every log that can name the reason it ends.
#
# Frames are taken every ten seconds from forty seconds on, and the console is
# switched to the X server's own virtual terminal before each one: X on vt7 does
# not become the visible screen by itself on this machine, so a frame without that
# switch is the boot log, not the desktop.
set -u

ISO=${ISO:?set ISO to the image to boot}
EVID=${EVID:-evidence}
MON=/tmp/mon-hs.sock
SER=/tmp/ser-hs.sock
FIFO=/tmp/serial-hs.in
mkdir -p "$EVID"
rm -f "$MON" "$SER" "$FIFO"
LOG="$EVID/serial-home-session.log"
: >"$LOG"

echo "iso=$ISO bytes=$(stat -c %s "$ISO")"
qemu-system-x86_64 \
	-machine accel=tcg -smp 4 -m 4096 \
	-smbios type=1,product=AntarCISession \
	-nic none -cdrom "$ISO" -boot d -display none -vga std \
	-no-reboot -no-shutdown \
	-monitor unix:"$MON",server,nowait -serial unix:"$SER",server,nowait \
	>"$EVID/qemu-home-session.stderr.log" 2>&1 &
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

frame() {
	printf 'screendump %s/screen-home-%s.ppm\n' "$EVID" "$1" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1 || true
}

# Ctrl+Alt+F7 is the kernel's own VT switch, so the frame shows the X server even
# when the guest never switched by itself.
frame_x() {
	printf 'sendkey ctrl-alt-f7\n' | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1 || true
	sleep 2
	frame "$1"
}

wait_for() {  # $1 = pattern, $2 = seconds
	n=0
	while [ "$n" -lt "$2" ]; do
		grep -q "$1" "$LOG" 2>/dev/null && return 0
		sleep 2
		n=$((n + 2))
	done
	return 1
}

send() { printf '%s\n' "$1" >&3; }

# A frame every fifteen seconds until the probe finishes, so one lands inside
# whichever run of the five comes up.
n=0
while [ "$n" -lt 600 ]; do
	sleep 15
	n=$((n + 15))
	frame_x "t$n"
	grep -q 'ANTAR_CI_SESSION_END' "$LOG" 2>/dev/null && break
done
frame_x final
sleep 2

# The session's own screenshot, base64 over the serial line, decoded here.
if grep -q '=== PROOF_PNG_BEGIN ===' "$LOG" 2>/dev/null; then
	sed -n '/=== PROOF_PNG_BEGIN ===/,/=== PROOF_PNG_END ===/p' "$LOG" |
		sed '1d;$d' | tr -d '\r\n\t ' | base64 -d > "$EVID/session-proof.png" 2>/dev/null ||
		echo 'the screenshot did not decode'
	ls -l "$EVID/session-proof.png" 2>/dev/null
fi
printf 'info status\n' | socat - UNIX-CONNECT:"$MON" >"$EVID/monitor-home-session.log" 2>&1 || true
printf 'quit\n' | socat - UNIX-CONNECT:"$MON" >>"$EVID/monitor-home-session.log" 2>&1 || true
exec 3>&-
sleep 2
kill "$SPID" 2>/dev/null
kill "$HTTPPID" 2>/dev/null
wait "$SPID" 2>/dev/null
kill "$QPID" 2>/dev/null
wait "$QPID" 2>/dev/null

grep -q 'ANTAR_CI_SESSION_END' "$LOG"
