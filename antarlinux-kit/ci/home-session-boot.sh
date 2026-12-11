#!/bin/sh
# CI only: one boot of the staged Home image to read why its Sakhr session ends.
#
# The image's own serial getty runs the Sakhr walk first (the DMI product name is
# the marker), and the walk reports that the session never came up. The getty then
# respawns as an ordinary login, so this script logs in as root on the same line
# and reads the four places the reason can be: sddm's log, the user's session
# errors, the session entry the image ships, and the kernel log.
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
	-smbios type=1,product=AntarCISakhr \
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

# Frames while the session comes and goes: the screen is the only witness to
# whether the greeter came back.
sleep 60; frame t60
sleep 15; frame t80
sleep 30; frame t110

# The walk reports its own end; after that the getty gives a login prompt.
wait_for 'ANTAR_CI_SAKHR_END' 420 || echo 'the walk did not finish; going on to the login prompt'
wait_for 'login:' 120 || echo 'no login prompt'
sleep 2
send 'root'
sleep 6

for cmd in \
	'echo "=== SDDM LOG ==="; tail -n 120 /var/log/sddm.log' \
	'echo "=== SESSION ERRORS ==="; ls -l /home/antar/.xsession-errors; tail -n 60 /home/antar/.xsession-errors' \
	'echo "=== SESSION ENTRY ==="; cat /usr/share/xsessions/sakhr-x11.desktop; ls -l /usr/local/share/xsessions 2>/dev/null; cat /etc/sddm.conf.d/*.conf 2>/dev/null; cat /etc/sddm.conf 2>/dev/null' \
	'echo "=== WRAPPER ==="; cat /usr/local/bin/antar-sakhr-x11; ls -l /usr/bin/sakhr-shell /usr/bin/sakhr-session /usr/bin/openbox /usr/bin/picom /usr/bin/labwc 2>&1' \
	'echo "=== SOCKETS ==="; ls -l /tmp/sakhr-shell /run/user/1000/sakhr-shell 2>&1; ls -ld /run/user/1000 /tmp' \
	'echo "=== PROCESSES ==="; ps -eo pid,user,comm 2>/dev/null | grep -Ei "xorg|sddm|sakhr|openbox|picom|elogind|dbus" ' \
	'echo "=== KERNEL ==="; dmesg | tail -n 40' \
	'echo "=== X LOG ==="; tail -n 40 /var/log/Xorg.0.log 2>/dev/null' \
	'echo "=== DONE ==="'
do
	send "$cmd"
	sleep 8
done

frame final
wait_for '=== DONE ===' 60 || true
sleep 3
printf 'info status\n' | socat - UNIX-CONNECT:"$MON" >"$EVID/monitor-home-session.log" 2>&1 || true
printf 'quit\n' | socat - UNIX-CONNECT:"$MON" >>"$EVID/monitor-home-session.log" 2>&1 || true
exec 3>&-
sleep 2
kill "$SPID" 2>/dev/null
kill "$HTTPPID" 2>/dev/null
wait "$SPID" 2>/dev/null
kill "$QPID" 2>/dev/null
wait "$QPID" 2>/dev/null

grep -q '=== DONE ===' "$LOG"
