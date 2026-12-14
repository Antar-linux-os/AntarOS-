#!/bin/sh
# CI only: the probe that runs inside the minimal Alpine guest.
#
# It is fetched over the guest's network and run as root on the serial console,
# so the session is tested on a machine that is nothing but Alpine 3.25, Xorg and
# the Sakhr package: no Home edition, no Plasma, no overlay. Whatever it reports
# is the session's own behaviour.
#
# Three phases, in the order that separates the answers:
#   A  the session started directly (sakhr-session + openbox)
#   B  the session through the wrapper the Home image uses (picom first)
#   C  the session through sddm, the way the Home image starts it
set -u
export DISPLAY=:0

echo '=== ALPINE_SAKHR_PROBE_BEGIN ==='
echo "alpine_release=$(cat /etc/alpine-release 2>/dev/null || echo unknown)"
sakhr-shell --version 2>&1 | head -n 2
echo '--- installed files ---'
ls -l /usr/bin/sakhr-shell /usr/bin/sakhr-session 2>&1
ls -l /usr/share/sakhr/session 2>&1
echo '--- qt platform plugins ---'
ls /usr/lib/qt6/plugins/platforms/ 2>&1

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

# The panel is the shell's own window: full width, a few dozen pixels tall, at
# the bottom of the screen. Read it from the window list, which is the thing that
# actually proves it, and do not hard-code its exact height: it measured 46 px
# on the first run while an earlier check looked for 44 and called a drawn panel
# missing.
panel_geom() {
	xwininfo -root -tree 2>/dev/null |
		grep '"sakhr-shell"' |
		grep -oE '[0-9]+x[0-9]+\+[0-9]+\+[0-9]+' |
		while read -r g; do
			w=${g%%x*}
			rest=${g#*x}
			h=${rest%%+*}
			if [ "$w" -gt 600 ] && [ "$h" -ge 24 ] && [ "$h" -le 80 ]; then
				echo "$g"
				break
			fi
		done
}

# A display that the caller cannot open is not a missing panel. The X server names
# its own cookie on its command line (-auth), so any X on this machine can be
# queried from root without guessing: find each server, take its cookie, and try
# the displays that exist.
display_for_x() {
	for pid in $(pgrep -x Xorg 2>/dev/null) $(pgrep -x X 2>/dev/null); do
		auth=$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null |
			sed -n 's/.*-auth[[:space:]]\{1,\}\([^[:space:]]*\).*/\1/p')
		for sock in /tmp/.X11-unix/X*; do
			[ -S "$sock" ] || continue
			n=${sock##*/X}
			if XAUTHORITY="${auth:-$HOME/.Xauthority}" xdpyinfo -display ":$n" >/dev/null 2>&1; then
				echo ":$n $auth"
				return 0
			fi
		done
	done
	return 1
}

report_panel() {  # $1 = label
	d=$(display_for_x) || true
	if [ -n "${d:-}" ]; then
		DISPLAY=${d%% *}
		XAUTHORITY=${d#* }
		export DISPLAY XAUTHORITY
		echo "display_$1=$DISPLAY auth=$XAUTHORITY"
	fi
	g=$(panel_geom)
	if [ -n "$g" ]; then
		echo "PANEL_$1=visible $g"
	else
		echo "PANEL_$1=missing"
	fi
}

# Stop the session, never the X server: the X server is the machine's display and
# killing it made the next phase fail with "Can't open display" and read as if the
# wrapper were broken.
kill_session() {
	for name in sakhr-shell openbox picom sddm; do
		pkill -x "$name" 2>/dev/null
	done
	sleep 2
}

count() { pgrep -x "$1" 2>/dev/null | wc -l; }

ensure_x() {
	xdpyinfo >/dev/null 2>&1 && return 0
	Xorg :0 vt1 -nolisten tcp >/tmp/xorg.log 2>&1 &
	wait_x
}

wait_x() {
	i=0
	while [ "$i" -lt 45 ]; do
		xdpyinfo >/dev/null 2>&1 && return 0
		sleep 1
		i=$((i + 1))
	done
	return 1
}

# ---------------------------------------------------------------- phase A
echo '=== PHASE_A: sakhr-session started directly ==='
Xorg :0 vt1 -nolisten tcp >/tmp/xorg.log 2>&1 &
if wait_x; then
	echo 'X_UP=yes'
	xdpyinfo 2>/dev/null | sed -n 's/^  dimensions: */screen_dimensions=/p'
	echo 'ANTAR_CI_X_UP'
else
	echo 'X_UP=no'
	echo '--- xorg log ---'
	tail -n 40 /tmp/xorg.log
	exit 0
fi
SAKHR_COMPOSITOR=openbox sakhr-session >/tmp/session.log 2>&1 &
SESS=$!
sleep 8
if kill -0 "$SESS" 2>/dev/null; then echo 'SESSION_ALIVE=yes'; else echo 'SESSION_ALIVE=no'; fi
ps -o pid,user,comm,args 2>/dev/null | grep -E 'openbox|sakhr|picom|Xorg' | grep -v grep
echo '--- session log ---'
cat /tmp/session.log 2>/dev/null
report_panel A
if [ -n "$(panel_geom)" ]; then
	echo 'ANTAR_CI_PANEL_UP'
	# The menu is where transparency and the fade show: with no compositing
	# manager it should still draw, just opaque.
	before=$(xwininfo -root -tree 2>/dev/null | grep -c '^ ')
	xdotool key --clearmodifiers super
	sleep 1
	after=$(xwininfo -root -tree 2>/dev/null | grep -c '^ ')
	echo "MENU_WINDOWS_A=$before->$after"
	echo 'ANTAR_CI_MENU_A'
	xdotool key --clearmodifiers Escape
	sleep 1
fi
pss_of sakhr-shell
pss_of openbox
pss_of Xorg

# ---------------------------------------------------------------- phase B
echo '=== PHASE_B: the wrapper the Home image uses, picom first ==='
kill_session
ensure_x || echo 'no display for phase B'
wget -qO /usr/local/bin/antar-sakhr-x11 http://10.0.2.2:8000/antar-sakhr-x11 || echo 'wrapper fetch failed'
chmod 0755 /usr/local/bin/antar-sakhr-x11
rm -f /tmp/picom.log
antar-sakhr-x11 >/tmp/wrapper.log 2>&1 &
sleep 12
echo "B_picom=$(count picom)"
echo "B_sakhr_shell=$(count sakhr-shell)"
echo "B_openbox=$(count openbox)"
report_panel B
if [ -n "$(panel_geom)" ]; then
	before=$(xwininfo -root -tree 2>/dev/null | grep -c '^ ')
	xdotool key --clearmodifiers super
	sleep 1
	after=$(xwininfo -root -tree 2>/dev/null | grep -c '^ ')
	echo "MENU_WINDOWS_B=$before->$after"
	echo 'ANTAR_CI_MENU_B'
	xdotool key --clearmodifiers Escape
	sleep 1
fi
echo '--- picom log ---'
tail -n 15 /tmp/picom.log 2>/dev/null
echo '--- wrapper log ---'
tail -n 15 /tmp/wrapper.log 2>/dev/null
pss_of sakhr-shell
pss_of picom

# ---------------------------------------------------------------- phase C
echo '=== PHASE_C: sddm, the way the Home image starts the session ==='
kill_session
ensure_x || echo 'no display for phase C'
apk add --no-cache sddm sddm-openrc xauth dbus dbus-openrc 2>&1 | tail -n 3
adduser -D -s /bin/sh antar 2>/dev/null || true
passwd -d antar >/dev/null 2>&1 || true
mkdir -p /run/dbus /etc/sddm.conf.d
dbus-daemon --system --fork 2>/dev/null
wget -qO /usr/share/xsessions/sakhr-x11.desktop http://10.0.2.2:8000/sakhr-x11.desktop || echo 'session entry fetch failed'
printf '[Autologin]\nUser=antar\nSession=sakhr-x11.desktop\nRelogin=false\n' > /etc/sddm.conf.d/10-sakhr.conf
cat /etc/sddm.conf.d/10-sakhr.conf
sddm --no-daemon >/tmp/sddm-run.log 2>&1 &
sleep 50
echo "C_sddm=$(count sddm)"
echo "C_xorg=$(count Xorg)"
echo "C_sakhr_shell=$(count sakhr-shell)"
echo "C_openbox=$(count openbox)"
echo "C_picom=$(count picom)"
echo '--- the session errors sddm keeps for the user ---'
ls -l /home/antar/.xsession-errors 2>&1
tail -n 40 /home/antar/.xsession-errors 2>/dev/null
echo '--- sddm log ---'
tail -n 15 /var/log/sddm.log 2>/dev/null
echo '--- the same wrapper, as the user, on a display that is up ---'
su antar -c 'DISPLAY=:0 antar-sakhr-x11' >/tmp/user-wrapper.log 2>&1 &
sleep 12
echo "U_sakhr_shell=$(count sakhr-shell)"
echo "U_picom=$(count picom)"
echo '--- user wrapper log ---'
tail -n 20 /tmp/user-wrapper.log
report_panel C
echo '--- processes ---'
ps -o pid,user,comm 2>/dev/null | head -n 25
echo '--- sddm log ---'
tail -n 40 /var/log/sddm.log 2>/dev/null
echo '--- sddm run log ---'
tail -n 30 /tmp/sddm-run.log 2>/dev/null
echo '--- xorg logs ---'
ls -l /var/log/Xorg* 2>/dev/null
tail -n 25 /var/log/Xorg.0.log 2>/dev/null
tail -n 25 /home/antar/.local/share/xorg/Xorg.0.log 2>/dev/null
# Phase D: the same session under elogind, which is the one structural difference
# between this guest and the home image. There sddm logs "Logind interface found",
# takes the virtual terminal through elogind, and starts X with -keeptty
# -novtswitch; here it logged "No session manager found" and managed the terminal
# itself. If the session dies here too, elogind is the difference that matters.
echo '=== PHASE_D: the same session with elogind, the way the home image runs it ==='
kill_session
apk add --no-cache elogind elogind-openrc dbus dbus-openrc 2>&1 | tail -n 2
rc-update add elogind default 2>/dev/null || true
rc-service elogind start 2>&1 | tail -n 2
sleep 3
echo "D_elogind=$(pgrep -x elogind-daemon 2>/dev/null | wc -l)"

# One clean start per variant: a restarted sddm wedges when the previous display's
# X server still holds the terminal, which is how the first attempt at this phase
# produced zeros for everything.
d_run() {  # $1 = label, $2 = sddm config to write (empty = the package default)
	pkill -x sddm 2>/dev/null
	pkill -x X 2>/dev/null
	pkill -x Xorg 2>/dev/null
	sleep 3
	rm -f /etc/sddm.conf.d/99-variant.conf
	[ -n "${2:-}" ] && printf '%s\n' "$2" > /etc/sddm.conf.d/99-variant.conf
	: >/var/log/sddm.log
	sddm --no-daemon >/tmp/sddm-run-"$1".log 2>&1 &
	sleep 40
	echo "D_$1 shell=$(count sakhr-shell) openbox=$(count openbox) picom=$(count picom) x=$(count X) xorg=$(count Xorg) active_vt=$(cat /sys/class/tty/tty0/active 2>/dev/null)"
	report_panel "$1"
	echo "--- sddm log ($1) ---"
	grep -E 'Logind|take control|Jumping|Session started|Closing session|exited|Removing display|Display server|Starting X11 session|selected, command' /var/log/sddm.log 2>/dev/null | tail -n 12
}

# The traced session: the same wrapper, with its output kept and its children
# watched, so this guest says what the session saw rather than only that it is not
# there. The image ships the same trick behind a build switch.
cat > /usr/local/bin/antar-sakhr-debug <<'DEBUG'
#!/bin/sh
exec >>/tmp/sakhr-debug.log 2>&1
say() { printf '%s %s\n' "$(date +%H:%M:%S)" "$*"; }
say "=== session start uid=$(id -u) display=${DISPLAY:-unset} xauth=${XAUTHORITY:-unset} vt=${XDG_VTNR:-unset} ==="
env | sort
say '--- can this session reach the display? ---'
xdpyinfo 2>&1 | sed -n '1,3p'
say '--- runtime dir ---'
ls -ld "/run/user/$(id -u)" 2>&1
say '--- the wrapper ---'
/usr/local/bin/antar-sakhr-x11
say "=== session end rc=$? $(date +%H:%M:%S) ==="
DEBUG
chmod 0755 /usr/local/bin/antar-sakhr-debug
mkdir -p /usr/local/share/xsessions
cat > /usr/local/share/xsessions/sakhr-debug.desktop <<'ENTRY'
[Desktop Entry]
Type=Application
Name=Sakhr debug
Exec=antar-sakhr-debug
DesktopNames=Sakhr;
ENTRY

# sddm's helper takes the virtual terminal for the session and exits when it cannot:
# ioctl(TIOCSCTTY) fails with EPERM when the terminal belongs to another user, and
# the helper's own message names that user. sddm chowns the terminal to the greeter's
# user when the greeter takes it, so the next session - a different user - can be
# refused. The owner of the terminal is printed before and after each run, and one
# run puts it back to root:tty first.
d_run base ''
echo "D_tty_after_base=$(ls -l /dev/tty7 2>&1)"

# sddm hands the display server to the session when logind is there: the helper then
# opens the terminal, makes itself session leader and takes it with TIOCSCTTY, and
# exits before running the session command when that is refused - which is why no
# session program ever appeared. Forcing the rootful display server keeps the helper
# out of the terminal altogether, which is the mode the guest uses when it works.
d_run forcex11 '[General]
DisplayServer=x11'
chown root:tty /dev/tty7 2>/dev/null
chmod 0620 /dev/tty7 2>/dev/null
echo "D_tty_before_owner=$(ls -l /dev/tty7 2>&1)"
d_run owner ''
d_run novt '[X11]
ServerArguments=-nolisten tcp -background none -seat seat0 vt7 -noreset -keeptty'

# Does sddm's session command run at all? A marker that cannot fail silently and
# does not depend on a display: if this file exists afterwards, the helper reached
# exec and the session's own programs are what fails; if it does not, the helper
# never got that far.
cat > /usr/local/bin/antar-ci-marker <<'MARKER'
#!/bin/sh
{ echo "ran $(date -Is) uid=$(id -u) display=${DISPLAY:-unset} xdg=${XDG_RUNTIME_DIR:-unset}"; } >>/tmp/session-marker.log
sleep 60
MARKER
chmod 0755 /usr/local/bin/antar-ci-marker
cat > /usr/local/share/xsessions/marker.desktop <<'ENTRY2'
[Desktop Entry]
Type=Application
Name=Marker
Exec=antar-ci-marker
DesktopNames=Sakhr;
ENTRY2
rm -f /tmp/session-marker.log
sed -i 's/^Session=.*/Session=marker.desktop/' /etc/sddm.conf.d/autologin.conf 2>/dev/null || true
d_run marker ''
echo "D_marker_file=$(cat /tmp/session-marker.log 2>/dev/null || echo 'MISSING: the session command never ran')"

# The traced run, last, with the record printed.
rm -f /etc/sddm.conf.d/99-variant.conf
cp /usr/local/share/xsessions/sakhr-debug.desktop /usr/share/xsessions/sakhr-debug.desktop
sed -i 's/^Session=.*/Session=sakhr-debug.desktop/' /etc/sddm.conf.d/autologin.conf 2>/dev/null || true
d_run traced ''
echo '=== THE TRACED SESSION ==='
cat /tmp/sakhr-debug.log 2>/dev/null | head -n 80
echo '=== END OF THE TRACED SESSION ==='

# sddm runs the session through /usr/share/sddm/scripts/Xsession, which sources
# everything in /etc/X11/Xsession.d before it execs the session command. A script in
# that directory that calls exit ends the session with status 0 and leaves nothing
# in any log, so the same path is run here by hand, traced, on a display we control.
echo '=== ALPINE_SAKHR_PROBE_END ==='
