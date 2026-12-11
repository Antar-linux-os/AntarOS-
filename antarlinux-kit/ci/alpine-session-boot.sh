#!/bin/sh
# CI only: boots a bare Alpine 3.25 live system, installs the Sakhr package in it
# and starts the session there, so the session is the only thing under test.
#
# The ISO's own boot menu is on the serial line (SERIAL 0 115200 in its
# syslinux.cfg), so the kernel is started with console=ttyS0 and the guest hands
# back a login prompt on the same line. The scripts the guest runs are served
# from this machine over QEMU's user-mode network, at 10.0.2.2.
#
#   ISO=/path/alpine-virt.iso APK=/path/sakhr-shell-*.apk sh ci/alpine-session-boot.sh
set -u

ISO=${ISO:?set ISO to the Alpine virt image}
APK=${APK:?set APK to the built sakhr-shell package}
EVID=$(mkdir -p "${EVID:-evidence}" && cd "${EVID:-evidence}" && pwd)
MON=/tmp/mon-alp.sock
SER=/tmp/ser-alp.sock
FIFO=/tmp/serial-alp.in
HTTP=/tmp/http
mkdir -p "$EVID" "$HTTP"
rm -f "$MON" "$SER" "$FIFO"
LOG="$EVID/serial-alpine.log"
: >"$LOG"

cp "$APK" "$HTTP/sakhr-shell.apk"
cp "$(dirname "$0")/sakhr-alpine-probe.sh" "$HTTP/probe.sh"
cp "$(dirname "$0")/desktop-compare-probe.sh" "$HTTP/compare.sh"
cp "$(dirname "$0")/sakhr-sddm-probe.sh" "$HTTP/sddm.sh"
printf '%s\n' "${PROBE:-probe.sh}" > "$HTTP/which"
# The two files the Home image adds on top of the package, so phase B and C can
# use exactly the wrapper and the session entry the image ships.
cp "$(dirname "$0")/../overlay-home/usr/local/bin/antar-sakhr-x11" "$HTTP/antar-sakhr-x11"
cp "$(dirname "$0")/../overlay-home/usr/share/xsessions/sakhr-x11.desktop" "$HTTP/sakhr-x11.desktop"
cp "$(dirname "$0")/alpine-session-bootstrap.sh" "$HTTP/bootstrap.sh"
( cd "$HTTP" && exec python3 -m http.server 8000 ) >"$EVID/http.log" 2>&1 &
HTTPPID=$!
sleep 1

echo "iso=$ISO apk=$APK ram=2048 cores=2 accel=tcg"

qemu-system-x86_64 \
	-machine accel=tcg -smp 2 -m "${RAM:-2048}" \
	-cdrom "$ISO" -boot d -display none -vga std \
	-nic user,model=virtio-net-pci \
	-no-reboot -no-shutdown \
	-monitor unix:"$MON",server,nowait -serial unix:"$SER",server,nowait \
	>"$EVID/qemu-alpine.stderr.log" 2>&1 &
QPID=$!

n=0
while [ "$n" -lt 60 ]; do
	[ -S "$MON" ] && [ -S "$SER" ] && break
	sleep 1
	n=$((n + 1))
done
if [ ! -S "$SER" ]; then
	echo 'FAIL: no serial socket'
	kill "$QPID" 2>/dev/null
	exit 1
fi

mkfifo "$FIFO"
socat - UNIX-CONNECT:"$SER" <"$FIFO" >"$LOG" 2>&1 &
SPID=$!
exec 3>"$FIFO"

frame() {
	printf 'screendump %s/screen-alpine-%s.ppm\n' "$EVID" "$1" | socat - UNIX-CONNECT:"$MON" >/dev/null 2>&1 || true
}

# The screen changes under the same marker: sddm switches the console to its own
# VT, so a frame taken again later is a black screen, not a later moment of the
# same one. Each frame is taken once, when its marker first appears.
frame_once() {
	[ -e "$EVID/.taken-$1" ] && return 0
	: >"$EVID/.taken-$1"
	frame "$1"
}

wait_for() {  # $1 = pattern, $2 = seconds
	n=0
	while [ "$n" -lt "$2" ]; do
		grep -q "$1" "$LOG" 2>/dev/null && return 0
		sleep 1
		n=$((n + 1))
	done
	return 1
}

# The boot menu is on the serial line and waits for input. Starting the entry by
# name adds the console setting the live system needs to keep talking here.
if wait_for 'boot:' 90; then
	echo 'boot menu reached'
	# virtio_net has to be in the module list: the live initramfs loads only what
	# this line names, and without the NIC the guest cannot fetch anything from
	# 10.0.2.2.
	printf 'virt console=ttyS0,115200 modules=loop,squashfs,sd-mod,usb-storage,virtio_net,virtio_pci\n' >&3
else
	echo 'FAIL: the boot menu never appeared on the serial line'
fi

if wait_for 'login:' 180; then
	echo 'login prompt reached'
	printf 'root\n' >&3
	sleep 4
	echo 'running the bootstrap in the guest'
	# One line, because the network has to come up before anything can be fetched.
	printf 'modprobe virtio_net 2>/dev/null; ip link set eth0 up; udhcpc -i eth0 -q -n -t 8 >/dev/null 2>&1; ip -o -4 addr show eth0; wget -qO- http://10.0.2.2:8000/bootstrap.sh | sh\n' >&3
else
	echo 'FAIL: no login prompt'
fi

# The comparison installs and settles three desktops and needs more than the
# probe's fifteen minutes; the job itself allows an hour.
case "${PROBE:-probe.sh}" in
compare.sh) CAP=2400 ;;
*) CAP=900 ;;
esac
n=0
while [ "$n" -lt "$CAP" ]; do
	# A guest that cannot reach this machine will never print a marker; stop
	# waiting for it and say so instead of spending the whole cap.
	if grep -q 'Network unreachable' "$LOG" 2>/dev/null; then
		echo 'FAIL: the guest has no network to 10.0.2.2'
		break
	fi
	if grep -q 'ANTAR_CI_PANEL_UP' "$LOG" 2>/dev/null; then frame_once panel; fi
	if grep -q 'ANTAR_CI_MENU_A' "$LOG" 2>/dev/null; then frame_once menu-a; fi
	if grep -q 'ANTAR_CI_MENU_B' "$LOG" 2>/dev/null; then frame_once menu-b; fi
	if grep -q 'ANTAR_CI_MENU_OPENED' "$LOG" 2>/dev/null; then frame_once menu; fi
	if grep -q 'PHASE_C' "$LOG" 2>/dev/null; then frame_once phase-c; fi
	for t in sakhr lxqt xfce; do
		grep -q "ANTAR_CI_CMP_$t" "$LOG" 2>/dev/null && frame_once "cmp-$t"
	done
	grep -q -e 'ALPINE_SAKHR_PROBE_END' -e 'DESKTOP_COMPARE_END' -e 'SDDM_PROBE_END' "$LOG" 2>/dev/null && break
	sleep 2
	n=$((n + 2))
done

frame final
printf 'info status\n' | socat - UNIX-CONNECT:"$MON" >"$EVID/monitor-alpine.log" 2>&1 || true
printf 'quit\n' | socat - UNIX-CONNECT:"$MON" >>"$EVID/monitor-alpine.log" 2>&1 || true
exec 3>&-
sleep 2
kill "$SPID" 2>/dev/null
kill "$HTTPPID" 2>/dev/null
wait "$SPID" 2>/dev/null
kill "$QPID" 2>/dev/null
wait "$QPID" 2>/dev/null

{
	echo "x_up=$(grep -c 'X_UP=yes' "$LOG")"
	echo "panel=$(sed -n 's/^PANEL=//p' "$LOG" | head -n 1)"
	echo "session_alive=$(sed -n 's/^SESSION_ALIVE=//p' "$LOG" | head -n 1)"
	echo "finished=$(grep -c -e 'ALPINE_SAKHR_PROBE_END' -e 'DESKTOP_COMPARE_END' -e 'SDDM_PROBE_END' "$LOG")"
} | tee "$EVID/alpine-verdict.txt"

grep -q -e 'ALPINE_SAKHR_PROBE_END' -e 'DESKTOP_COMPARE_END' -e 'SDDM_PROBE_END' "$LOG"
