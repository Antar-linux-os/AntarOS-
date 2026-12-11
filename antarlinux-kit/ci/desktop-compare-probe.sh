#!/bin/sh
# CI only: the same memory measurement on three sessions, in the same guest, by
# the same method, so the numbers can be put in one table.
#
# The method, for every session:
#   - one X server (Xorg :0, vesa), one desktop, nothing else running;
#   - the session is started as the user antar under dbus-run-session;
#   - after 25 s idle: PSS summed over every process the user owns, plus the
#     PSS of Xorg (which runs as root and is therefore outside that sum);
#   - then Firefox opens about:blank, 35 s to settle, the same two numbers again.
#
# PSS, not RSS: shared pages are counted once, which is what "how much memory
# does this desktop cost" means when several processes share the same libraries.
set -u
export DISPLAY=:0
U=antar
adduser -D -s /bin/sh "$U" 2>/dev/null || true
UID_=$(id -u "$U")
mkdir -p /run/user/"$UID_"
chown "$UID_":"$UID_" /run/user/"$UID_"
export XDG_RUNTIME_DIR=/run/user/"$UID_"

echo '=== DESKTOP_COMPARE_BEGIN ==='
echo "alpine=$(cat /etc/alpine-release 2>/dev/null)"
echo "mem_total_kb=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)"
echo "cpus=$(grep -c ^processor /proc/cpuinfo 2>/dev/null || echo 1)"

pss_sum_user() {
	total=0
	count=0
	for d in /proc/[0-9]*; do
		pid=${d#/proc/}
		u=$(awk '/^Uid:/{print $2; exit}' "$d/status" 2>/dev/null)
		[ "$u" = "$UID_" ] || continue
		v=$(awk '/^Pss:/{s+=$2} END{print s+0}' "$d/smaps_rollup" 2>/dev/null)
		total=$((total + ${v:-0}))
		count=$((count + 1))
	done
	printf 'SESSION_PSS_KB=%s processes=%s\n' "$total" "$count"
}

pss_of() {
	total=0
	count=0
	for pid in $(pgrep -x "$1" 2>/dev/null); do
		v=$(awk '/^Pss:/{s+=$2} END{print s+0}' "/proc/$pid/smaps_rollup" 2>/dev/null)
		total=$((total + ${v:-0}))
		count=$((count + 1))
	done
	printf 'PSS_%s_KB=%s processes=%s\n' "$1" "$total" "$count"
}

kill_desktops() {
	for name in sakhr-shell openbox picom lxqt-session lxqt-panel pcmanfm-qt xfce4-session xfwm4 xfce4-panel thunar firefox; do
		pkill -x "$name" 2>/dev/null
	done
	sleep 3
}

start_session() {   # $1 = command, $2 = tag
	su "$U" -c "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR DISPLAY=:0 dbus-run-session -- sh -c '$1'" \
		>/tmp/session-"$2".log 2>&1 &
	sleep 25
	echo "--- processes ($2) ---"
	ps -o pid,user,comm 2>/dev/null | awk -v u="$U" '$2 == u {print $3}' | sort | uniq -c | tr '\n' ' '
	echo
	echo "--- session log tail ($2) ---"
	tail -n 10 /tmp/session-"$2".log 2>/dev/null
}

cpu_line() { awk '/^cpu /{tot=0; for(i=2;i<=NF;i++) tot+=$i; printf "%d %d\n", tot, $5+$6}' /proc/stat; }

# Busy CPU over a fixed window, read from /proc/stat inside the guest: the same
# ten seconds for every session, so the three numbers are comparable.
cpu_busy() {   # $1 = seconds
	l1=$(cpu_line)
	t1=${l1% *}; i1=${l1#* }
	sleep "$1"
	l2=$(cpu_line)
	t2=${l2% *}; i2=${l2#* }
	awk -v t1="$t1" -v i1="$i1" -v t2="$t2" -v i2="$i2" -v w="$1" 'BEGIN{
		dt = t2 - t1; di = i2 - i1
		if (dt <= 0) { print "cpu_busy_pct=0"; exit }
		printf "cpu_busy_pct=%.1f over_%ss\n", 100 * (dt - di) / dt, w }'
}

measure() {   # $1 = label
	echo "=== MEASURE_$1 ==="
	free -m | sed -n '2p'
	cpu_busy 10
	pss_sum_user
	pss_of Xorg
	pss_of sakhr-shell
	pss_of openbox
	pss_of picom
	pss_of lxqt-session
	pss_of lxqt-panel
	pss_of xfwm4
	pss_of xfce4-session
	pss_of xfce4-panel
	pss_of firefox
}

with_browser() {   # $1 = label
	su "$U" -c "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR DISPLAY=:0 firefox about:blank" >/tmp/firefox-"$1".log 2>&1 &
	i=0
	while [ "$i" -lt 40 ]; do
		pgrep -x firefox >/dev/null 2>&1 && break
		sleep 2
		i=$((i + 2))
	done
	sleep 35
	measure "$1"
}

# One X server for all three sessions.
pkill -x Xorg 2>/dev/null
sleep 2
Xorg :0 vt1 -nolisten tcp >/tmp/xorg.log 2>&1 &
i=0
while [ "$i" -lt 45 ]; do
	xdpyinfo >/dev/null 2>&1 && break
	sleep 1
	i=$((i + 1))
done
if ! xdpyinfo >/dev/null 2>&1; then
	echo 'X_UP=no'
	tail -n 40 /tmp/xorg.log
	echo '=== DESKTOP_COMPARE_END ==='
	exit 0
fi
echo 'X_UP=yes'
xdpyinfo | sed -n 's/^  dimensions: */screen_dimensions=/p'

# ---------------------------------------------------------------- Sakhr
echo '=== SESSION=sakhr ==='
apk add --no-cache firefox >/dev/null 2>&1 || echo 'firefox install failed'
kill_desktops
start_session 'SAKHR_COMPOSITOR=openbox sakhr-session' sakhr
measure sakhr-idle
with_browser sakhr-browser

# ---------------------------------------------------------------- LXQt
echo '=== SESSION=lxqt ==='
apk add --no-cache lxqt-session lxqt-panel lxqt-runner lxqt-config lxqt-qtplugin \
	lxqt-powermanagement lxqt-about lxqt-menu-data lxqt-notificationd lxqt-policykit \
	lxqt-sudo lxqt-archiver pcmanfm-qt lximage-qt qterminal obconf-qt openbox lxqt-themes \
	2>&1 | tail -n 3
kill_desktops
start_session 'startlxqt' lxqt
measure lxqt-idle
with_browser lxqt-browser

# ---------------------------------------------------------------- XFCE
echo '=== SESSION=xfce ==='
apk add --no-cache xfce4 xfce4-whiskermenu-plugin xfce4-notifyd xfce4-screenshooter \
	thunar thunar-volman xfce4-terminal 2>&1 | tail -n 3
kill_desktops
start_session 'startxfce4' xfce
measure xfce-idle
with_browser xfce-browser

echo '=== DESKTOP_COMPARE_END ==='
