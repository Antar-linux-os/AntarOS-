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
# The product name is the switch. The image's serial getty runs a wrapper that
# execs a probe when it recognises the name and otherwise falls through to an
# ordinary /sbin/getty. So the probe is one boot and the collector is another, from
# the same image: DMI=AntarCISession runs the probe, any other name gives a login
# the collector can use. The live image has no password on root.
DMI=${DMI:-AntarCISession}
echo "dmi_product=$DMI"
qemu-system-x86_64 \
	-machine accel=tcg -smp 4 -m 4096 \
	-smbios type=1,product="$DMI" \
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
if [ "$DMI" = AntarCISession ]; then
n=0
while [ "$n" -lt 600 ]; do
	sleep 15
	n=$((n + 15))
	frame_x "t$n"
	grep -q 'ANTAR_CI_SESSION_END' "$LOG" 2>/dev/null && break
done
frame_x final
sleep 2
fi

# The session's own screenshot, base64 over the serial line, decoded here.
if grep -q '=== PROOF_PNG_BEGIN ===' "$LOG" 2>/dev/null; then
	sed -n '/=== PROOF_PNG_BEGIN ===/,/=== PROOF_PNG_END ===/p' "$LOG" |
		sed '1d;$d' | tr -d '\r\n\t ' | base64 -d > "$EVID/session-proof.png" 2>/dev/null ||
		echo 'the screenshot did not decode'
	ls -l "$EVID/session-proof.png" 2>/dev/null
fi

# The probe has answered what it was written to answer. The getty then gives an
# ordinary login, and the live image has no password on root, so the collector
# can ask the running machine the questions that only it can answer. This is the
# half of the diagnosis that costs no image build: it works on an image made
# before any of these questions were written down.
collector() {
	wait_for 'login:' 90 || { echo 'no login prompt after the probe'; return 1; }
	# The live image is documented to have no root password and to be entered as the
	# desktop user, which the build creates with `adduser -D` and no password. Root is
	# locked in the base image. So the collector asks for the desktop user first and
	# only tries root second, and reports which one opened the door: the answer is a
	# fact about the image, not a detail of this script.
	send 'antar'
	send ''
	if wait_for '[#$] ' 30; then
		echo 'collector_login=antar'
	else
		send 'root'
		send ''
		if wait_for '[#$] ' 30; then
			echo 'collector_login=root'
		else
			echo 'collector_login=none'
			return 1
		fi
	fi
	sleep 2
	send 'echo COLLECTOR_BEGIN'
	send 'id'
	send 'cat /var/log/antar-session.log'
	send 'ls -ld /run/user /run/user/* /run/antar-xauth*'
	send 'cat /etc/antar-sakhr-commit; ls -l /usr/bin/sakhr-shell /usr/bin/sakhr-session /usr/bin/openbox /usr/bin/picom 2>&1'
	send 'echo PATH=$PATH; which apk; which sakhr-shell; which openbox; which picom'
	send 'DISPLAY=:0 xset -q >/dev/null 2>&1; echo antar_xset_noauth=$?'
	send 'DISPLAY=:0 XAUTHORITY=/run/antar-xauth xdpyinfo >/dev/null 2>&1; echo antar_can_open_display=$?'
	send 'DISPLAY=:0 XAUTHORITY=/run/antar-xauth.antar xdpyinfo >/dev/null 2>&1; echo antar_can_open_with_own_cookie=$?'
	send 'sudo -n /sbin/apk --version 2>&1 | head -2; echo sudo_apk=$?'
	send 'rm -f /tmp/collector-trace.log; setsid sh -c "DISPLAY=:0 XAUTHORITY=/run/antar-xauth.antar sh -x /usr/local/bin/antar-sakhr-x11" >/tmp/collector-trace.log 2>&1 &'
	sleep 25
	send 'tail -n 50 /tmp/collector-trace.log'
	# The menu and the quick settings are the two steps the walk could not confirm on
	# the release-candidate image. They are asked here directly, with the state the
	# shell reports before and after each click, and a frame at each step: a click
	# that lands on the wrong pixel and a menu that draws and closes look identical
	# in a marker.
	send 'echo STATE_BEFORE; sakhr-shell --state 2>&1 | head -20'
	send 'xdotool mousemove 1252 774 click 1'
	sleep 3
	frame_x 'menu-click'
	send 'echo STATE_AFTER_CLICK; sakhr-shell --state 2>&1 | head -20'
	send 'xdotool key super'
	sleep 3
	frame_x 'super'
	send 'echo STATE_AFTER_SUPER; sakhr-shell --state 2>&1 | head -20'
	send 'xdotool key Escape'
	sleep 1
	send 'xdotool mousemove 37 774 click 1'
	sleep 3
	frame_x 'quick-settings'
	send 'echo STATE_AFTER_QUICK; sakhr-shell --state 2>&1 | head -20'
	send 'pgrep -a openbox; pgrep -a sakhr-shell; echo COLLECTOR_END'
	wait_for 'COLLECTOR_END' 90 || echo 'the collector did not finish'
}
if [ "$DMI" != AntarCISession ] || grep -q 'ANTAR_CI_SESSION_END' "$LOG" 2>/dev/null; then
	collector
fi
printf 'info status\n' | socat - UNIX-CONNECT:"$MON" >"$EVID/monitor-home-session.log" 2>&1 || true
printf 'quit\n' | socat - UNIX-CONNECT:"$MON" >>"$EVID/monitor-home-session.log" 2>&1 || true
exec 3>&-
sleep 2
kill "$SPID" 2>/dev/null
[ -n "${HTTPPID:-}" ] && kill "$HTTPPID" 2>/dev/null
wait "$SPID" 2>/dev/null
kill "$QPID" 2>/dev/null
wait "$QPID" 2>/dev/null

if [ "$DMI" = AntarCISession ]; then
	grep -q 'ANTAR_CI_SESSION_END' "$LOG" 2>/dev/null
fi
