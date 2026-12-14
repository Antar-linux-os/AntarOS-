#!/bin/sh
# CI only: why does the session die when sddm starts it, and not when the probe
# starts it by hand?
#
# The same session, the same guest, four handovers. Each one changes a single
# thing, so whichever one survives names the cause:
#   env     what sddm actually hands a session: the user, XDG_RUNTIME_DIR, the
#           session bus, PATH, HOME, and whether /run/utmpx is writable
#   plain   the session entry the image ships, unchanged: the failure, reproduced
#   xdg     the same entry with XDG_RUNTIME_DIR set and owned by the user
#   dbus    the same entry under dbus-run-session with XDG_RUNTIME_DIR, which is
#           how a desktop session normally gets a bus
set -u
export DISPLAY=:0

count() { pgrep -x "$1" 2>/dev/null | wc -l; }

echo '=== SDDM_PROBE_BEGIN ==='
echo "alpine_release=$(cat /etc/alpine-release 2>/dev/null || echo unknown)"

U=antar
adduser -D -s /bin/sh "$U" 2>/dev/null || true
UID_=$(id -u "$U")
mkdir -p /run/user/"$UID_"
chown "$UID_":"$UID_" /run/user/"$UID_"
echo "user=$U uid=$UID_ home=$(getent passwd "$U" | cut -d: -f6)"

apk add --no-cache sddm sddm-openrc xauth dbus dbus-openrc 2>&1 | tail -n 3
wget -qO /usr/local/bin/antar-sakhr-x11 http://10.0.2.2:8000/antar-sakhr-x11 || echo 'wrapper fetch failed'
chmod 0755 /usr/local/bin/antar-sakhr-x11

# What a session sees when sddm starts it. Written by the session itself, so it
# is the real environment and not the one we think sddm gives.
cat > /usr/local/bin/sddm-envdump <<'INNER'
#!/bin/sh
{
	echo "whoami=$(id)"
	echo "XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR-<unset>}"
	echo "DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS-<unset>}"
	echo "HOME=${HOME-<unset>} USER=${USER-<unset>} SHELL=${SHELL-<unset>}"
	echo "PATH=$PATH"
	echo "DISPLAY=${DISPLAY-<unset>} XAUTHORITY=${XAUTHORITY-<unset>}"
	echo "--- runtime dir ---"
	ls -ld /run/user/"$(id -u)" 2>&1
	echo "--- utmp ---"
	ls -l /run/utmpx /var/run/utmpx 2>&1
	echo "--- environment ---"
	env | sort
} > /tmp/sddm-env.out 2>&1
sleep 8
INNER
chmod 0755 /usr/local/bin/sddm-envdump

mkdir -p /usr/local/share/xsessions /etc/sddm.conf.d
entry() {  # $1 = file name, $2 = Exec line, $3 = Name
	cat > "/usr/local/share/xsessions/$1" <<EOF
[Desktop Entry]
Type=Application
Name=$3
Exec=$2
DesktopNames=Sakhr;
EOF
}
entry sddm-env.desktop sddm-envdump 'Sakhr env'
entry sddm-plain.desktop antar-sakhr-x11 'Sakhr plain'
entry sddm-xdg.desktop "env XDG_RUNTIME_DIR=/run/user/$UID_ antar-sakhr-x11" 'Sakhr xdg'
entry sddm-dbus.desktop "env XDG_RUNTIME_DIR=/run/user/$UID_ dbus-run-session -- antar-sakhr-x11" 'Sakhr dbus'

run_sddm() {  # $1 = session desktop, $2 = seconds to let it run
	pkill -x sddm 2>/dev/null
	sleep 2
	for p in $(pgrep -x X 2>/dev/null); do kill "$p" 2>/dev/null; done
	sleep 3
	cat > /etc/sddm.conf.d/autologin.conf <<EOF
[Autologin]
User=$U
Session=$1
Relogin=false
EOF
	: >/tmp/sddm-run.log
	sddm --no-daemon >/tmp/sddm-run.log 2>&1 &
	sleep "$2"
}

report() {  # $1 = label
	echo "=== SDDM_HANDOVER_$1 ==="
	echo "sakhr_shell=$(count sakhr-shell) picom=$(count picom) openbox=$(count openbox) sddm=$(count sddm)"
	if xwininfo -root -tree 2>/dev/null | grep -q '"sakhr-shell"'; then
		echo 'PANEL=visible'
	else
		echo 'PANEL=missing'
	fi
	echo "--- sddm log ---"
	grep -E 'Session|error|Error|fail|Fail|warn|Warn' /var/log/sddm.log 2>/dev/null | tail -n 12
	echo "--- session errors ---"
	cat "/home/$U/.xsession-errors" 2>/dev/null | tail -n 25
	echo "--- session run log ---"
	tail -n 8 /tmp/sddm-run.log 2>/dev/null
}

run_sddm sddm-env.desktop 25
echo '=== SDDM_HANDOVER_env ==='
cat /tmp/sddm-env.out 2>/dev/null || echo 'the env session wrote nothing'

run_sddm sddm-plain.desktop 25
report plain

run_sddm sddm-xdg.desktop 25
report xdg

run_sddm sddm-dbus.desktop 30
report dbus

pkill -x sddm 2>/dev/null
echo '=== SDDM_PROBE_END ==='
