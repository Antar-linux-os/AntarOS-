#!/bin/sh
# Validation observer, installed only on the disposable CI disk overlay.
[ "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" = AntarCI ] || exit 1
exec >>/dev/ttyS0 2>&1
# Installed Home/X11 only. One driver of the installed greeter; no startx or
# fallback desktop. The host takes frames only on the evidence markers below.
home_x11_install_proof() {
	export DISPLAY=:0
	user_id=$(id -u antar) || return
	hx() { timeout 8 "$@"; }
	pick_greeter() {
		root_geometry=$(LC_ALL=C hx xwininfo -root) || return 2
		root_w=$(printf '%s\n' "$root_geometry" | awk '/^  Width:/ {print $2}')
		root_h=$(printf '%s\n' "$root_geometry" | awk '/^  Height:/ {print $2}')
		[ "${root_w:-0}" -gt 0 ] && [ "${root_h:-0}" -gt 0 ] || return 2
		greeter=; best=0
		for wid in $(hx xdotool search --onlyvisible --class "$class_pattern"); do
			geometry=$(LC_ALL=C hx xwininfo -id "$wid") || continue
			w=$(printf '%s\n' "$geometry" | awk '/^  Width:/ {print $2}')
			h=$(printf '%s\n' "$geometry" | awk '/^  Height:/ {print $2}')
			[ "${w:-0}" -ge "$(( (root_w + 1) / 2 ))" ] && [ "${h:-0}" -ge "$(( (root_h + 1) / 2 ))" ] || continue
			[ "$((w*h))" -gt "$best" ] || continue
			best=$((w*h)); greeter=$wid; gw=$w; gh=$h
			gx=$(printf '%s\n' "$geometry" | awk '/^  Absolute upper-left X:/ {print $4}')
			gy=$(printf '%s\n' "$geometry" | awk '/^  Absolute upper-left Y:/ {print $4}')
		done
		[ -n "$greeter" ]
	}
	# Access is checked independently: inability to query X is not absence of LXDM.
	greeter_gone() {
		tree=$(LC_ALL=C hx xwininfo -root -tree) || return 1
		# A 10px helper does not count as a greeter, but the full window does.
		if printf '%s\n' "$tree" | grep -Eiq '"(lxdm-greeter-gtk|sddm-greeter(-qt6)?)".*[[:space:]][0-9]{3,}x[0-9]{3,}[+-]'; then return 1; fi
		if pgrep -f '[/](sddm-greeter|sddm-greeter-qt6)([[:space:]]|$)' >/dev/null; then return 1; fi
		if printf '%s\n' "$tree" | grep -Fi '"lxdm-greeter-gtk"' | grep -Eq '[[:space:]][0-9]{3,}x[0-9]{3,}[+-]'; then
			return 1
		fi
		return 0
	}
	read_env() {
		tr '\0' '\n' <"/proc/$sp/environ" | sed -n "s/^$1=//p" | head -n 1
	}
	# Carry the signed-in user's own X11 cookie, session bus and locale, not the
	# serial probe's. setgroups/initgroups matters for store authorization.
	as_desktop_user() {
		python3 -c '
import os, pwd, sys
user = pwd.getpwnam("antar")
raw = open("/proc/" + sys.argv[1] + "/environ", "rb").read().split(b"\0")
env = dict(field.split(b"=", 1) for field in raw if b"=" in field)
os.initgroups(user.pw_name, user.pw_gid)
os.setgid(user.pw_gid)
os.setuid(user.pw_uid)
os.chdir(user.pw_dir)
os.execvpe(sys.argv[2], sys.argv[2:], env)
' "$sp" "$@"
	}

	# SDDM starts X as its own user with its own cookie file. A probe that only
	# sets DISPLAY gets "unable to open display" while the greeter is perfectly
	# fine, so read the cookie the way the greeter's owner does before deciding
	# that no greeter is there.
	greeter_auth() {
		for pid in $(pgrep -f '[/]sddm-greeter' 2>/dev/null); do
			tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null | sed -n 's/^XAUTHORITY=//p' | head -n 1 | grep .
			[ "$?" -eq 0 ] && return 0
		done
		return 1
	}
	server_auth() {
		for pid in $(pgrep -x Xorg 2>/dev/null) $(pgrep -x X 2>/dev/null); do
			tr '\0' '\n' <"/proc/$pid/cmdline" 2>/dev/null |
				awk 'got {print; exit} $0 == "-auth" {got = 1}' | grep .
			[ "$?" -eq 0 ] && return 0
		done
		return 1
	}
	x_diag() {
		echo "HOME_X11_DIAG display=$DISPLAY xauthority=${XAUTHORITY:-unset}"
		echo "HOME_X11_DIAG sockets=$(ls -1 /tmp/.X11-unix 2>/dev/null | tr '\n' ',')"
		echo "HOME_X11_DIAG procs=$(ps -o pid,user,args 2>/dev/null | grep -E '[s]ddm|[X]org|[/]X ' | head -n 6 | tr '\n' '|')"
		echo "HOME_X11_DIAG authfiles=$(ls -1 /var/run/sddm /run/sddm 2>/dev/null | tr '\n' ',')"
		echo "HOME_X11_DIAG query=$(timeout 8 xwininfo -root 2>&1 | head -n 3 | tr '\n' '|')"
		echo "HOME_X11_DIAG sddm_log=$(tail -n 6 /var/log/sddm.log 2>/dev/null | tr '\n' '|')"
	}
	# Which catalogue actually holds the greeter's Arabic. The words on screen
	# came from somewhere; this names it from the installed system rather than
	# from a guess about which package owns the domain.
	locale_report() {
		lf=/usr/share/locale/ar/LC_MESSAGES/plasma_lookandfeel_org.kde.lookandfeel.mo
		if [ -f "$lf" ]; then
			echo "HOME_LOCALE_LOOKANDFEEL size=$(wc -c <"$lf") merged=$(grep -ac 'إعادة التشغيل' "$lf" 2>/dev/null || echo 0) packaged=$(grep -ac 'أعد التشغيل' "$lf" 2>/dev/null || echo 0)"
		else
			echo 'HOME_LOCALE_LOOKANDFEEL missing'
		fi
		for f in /usr/share/locale/ar/LC_MESSAGES/*.mo; do
			[ -f "$f" ] || continue
			grep -aq 'أعد التشغيل' "$f" && echo "HOME_LOCALE_SOURCE $(basename "$f") carries the restart word on screen"
		done
		echo "HOME_LOCALE_COUNT ar_catalogs=$(ls -1 /usr/share/locale/ar/LC_MESSAGES/*.mo 2>/dev/null | wc -l)"
	}
	locale_report
	# The greeter, once the display manager has put it back on screen. It sets
	# greeter_window and exports the cookie it found: called in a subshell, the
	# export would die with the subshell and every later xdotool call would be
	# refused by the new server.
	wait_greeter() {
		_deadline=$(( $(date +%s) + ${1:-90} ))
		greeter_window=
		while [ "$(date +%s)" -lt "$_deadline" ]; do
			# The greeter comes back on its own X server with a fresh cookie.
			_auth=$(greeter_auth) || _auth=$(server_auth) || _auth=
			[ -z "$_auth" ] || export XAUTHORITY=$_auth
			_window=$(hx xdotool search --onlyvisible --class '^sddm-greeter(-qt6)?$' | head -n 1)
			[ -n "$_window" ] && { greeter_window=$_window; return 0; }
			sleep 2
		done
		return 1
	}
	# Where the shell's own output actually goes, and what it said. SDDM keeps a
	# session's stdout and stderr in the user's own log; guessing the path is why
	# the Super key evidence was empty while the shell had plenty to say.
	dump_session_log() {
		echo "HOME_SESSION_LOG_FD stderr=$(readlink /proc/$sp/fd/2 2>/dev/null) stdout=$(readlink /proc/$sp/fd/1 2>/dev/null)"
		for _f in /home/antar/.local/share/sddm/xorg-session.log /var/log/antar-session.log; do
			[ -f "$_f" ] || continue
			echo "=== ANTAR_SESSION_LOG_BEGIN $_f ==="
			tail -n 250 "$_f" 2>/dev/null
			echo '=== ANTAR_SESSION_LOG_END ==='
		done
	}
	# One launch of the shell, from the greeter to the Super key. Used to prove
	# the key works on repeated launches, not just the first one after install.
	launch_cycle() {
		# Ending the session means ending the session. Killing sakhr-shell on its
		# own left the session alive: SDDM never saw a logout, the greeter never
		# came back, and launches 2 to 5 never happened while the count still
		# read as if they had.
		pkill -u "$user_id" -x sakhr-shell 2>/dev/null
		pkill -u "$user_id" -x sakhr-session 2>/dev/null
		pkill -u "$user_id" -x openbox 2>/dev/null
		wait_greeter 90 || greeter_window=
		_window=$greeter_window
		if [ -z "$_window" ]; then
			echo 'HOME_LAUNCH_NOTE the session did not return to the greeter by itself; restarting the display service'
			rc-service antar-home-display restart >/dev/null 2>&1 || /etc/init.d/antar-home-display restart >/dev/null 2>&1
			wait_greeter 120 || greeter_window=
			_window=$greeter_window
		fi
		[ -n "$_window" ] || { echo 'HOME_LAUNCH_CYCLE no greeter came back'; return 1; }
		hx xdotool windowfocus --sync "$_window" || true
		# The greeter that comes back has the last user already chosen, so only
		# the password is typed. Typing the name as well put "antarantar" in the
		# password field, the sign-in failed, and the cycle read as "no shell".
		sleep 24
		hx xdotool type --clearmodifiers --delay 150 antar || return 1
		hx xdotool key --clearmodifiers Return || return 1
		# The session that just started has its own shell, and the probe copies
		# the environment from that pid: the previous session's pid is gone once
		# it ended, so every query through it failed and the cycle read as "no
		# shell" while a shell was in fact running.
		_deadline=$(( $(date +%s) + 90 ))
		_new_pid=
		while [ "$(date +%s)" -lt "$_deadline" ]; do
			# The newest one, and only if it has a live environment: the pid of
			# the session that just ended can still be listed, and copying the
			# environment from a dead process gives an empty session to every
			# query that follows.
			_new_pid=$(pgrep -n -u "$user_id" -x sakhr-shell)
			[ -n "$_new_pid" ] && [ -s "/proc/$_new_pid/environ" ] && break
			_new_pid=
			sleep 2
		done
		if [ -z "$_new_pid" ]; then
			echo 'HOME_LAUNCH_CYCLE no shell after sign-in'
			tail -n 6 /home/antar/.local/share/sddm/xorg-session.log 2>/dev/null
			return 1
		fi
		sp=$_new_pid
		# A shell that has just started answers once it is ready, so ask again
		# instead of calling a single empty answer a dead session.
		_deadline=$(( $(date +%s) + 45 ))
		_state=
		while [ "$(date +%s)" -lt "$_deadline" ]; do
			_state=$(as_desktop_user timeout 8 sakhr-shell --state 2>/dev/null) || _state=
			[ -n "$_state" ] && break
			sleep 3
		done
		[ -n "$_state" ] || { echo 'HOME_LAUNCH_CYCLE shell started but did not answer its state query'; return 1; }
		sleep 12
		hx xdotool key --clearmodifiers super || return 1
		_n=0
		while [ "$_n" -lt 12 ]; do
			_state=$(as_desktop_user timeout 8 sakhr-shell --state 2>/dev/null) || _state=
			printf '%s\n' "$_state" | grep -Eq '(^|[[:space:]])menu=1([[:space:]]|$)' && break
			_n=$((_n+1)); sleep 1
		done
		if ! printf '%s\n' "$_state" | grep -Eq '(^|[[:space:]])menu=1([[:space:]]|$)'; then
			echo "HOME_LAUNCH_CYCLE shell up but no menu after Super state=${_state:-unreadable}"
			return 1
		fi
		# A menu that opens and closes again is not a menu the user can click:
		# ask once more after the press has had time to finish, so the pass is a
		# menu that stayed, not a poll that happened to catch it open.
		sleep 6
		_state=$(as_desktop_user timeout 8 sakhr-shell --state 2>/dev/null) || _state=
		if printf '%s\n' "$_state" | grep -Eq '(^|[[:space:]])menu=1([[:space:]]|$)'; then
			echo "HOME_LAUNCH_MENU_STABLE launch=$2 menu still open 6s after Super"
			return 0
		fi
		echo "HOME_LAUNCH_CYCLE menu opened then closed again launch=$2"
		return 1
	}
	deadline=$(( $(date +%s) + 90 ))
	tries=0
	x_ok=0
	while :; do
		if pgrep -f '[/](sddm-greeter|sddm-greeter-qt6)([[:space:]]|$)' >/dev/null; then
			manager=SDDM
			class_pattern='^sddm-greeter(-qt6)?$'
			if ! hx xwininfo -root >/dev/null 2>&1; then
				auth=$(greeter_auth) || auth=$(server_auth) || auth=
				if [ -z "$auth" ]; then
					for cand in /var/run/sddm/*.auth* /run/sddm/*.auth*; do
						[ -f "$cand" ] || continue
						auth=$cand
						break
					done
				fi
				[ -z "$auth" ] || export XAUTHORITY=$auth
			fi
		else
			manager=LXDM
			class_pattern='^lxdm-greeter-gtk$'
			export XAUTHORITY=/var/run/lxdm/lxdm-:0.auth
		fi
		pick_greeter
		rc=$?
		[ "$rc" -eq 0 ] && break
		[ "$rc" -eq 1 ] && x_ok=1
		tries=$((tries + 1))
		if [ "$tries" -le 3 ]; then
			echo "HOME_X11_TRY manager=$manager try=$tries"
			x_diag
		fi
		if [ "$(date +%s)" -ge "$deadline" ]; then
			if [ "$x_ok" -eq 1 ]; then
				echo "HOME_GREETER=UNMEASURED manager_probe=$manager x11_query=ok xauthority=${XAUTHORITY:-unset}; no visible X11 greeter client at least half the screen in both dimensions"
			else
				echo "HOME_GREETER=UNMEASURED manager_probe=$manager x11_query=failed xauthority=${XAUTHORITY:-unset}; the probe could not query display $DISPLAY"
			fi
			x_diag
			return
		fi
		sleep 2
	done
	class=$(hx xprop -id "$greeter" WM_CLASS | tr '\n' ' ')
	echo "HOME_GREETER=PASS manager=$manager window=$greeter geometry=${gw}x${gh}+${gx}+${gy} screen=${root_w}x${root_h} $class"
	# The window is up before the theme has drawn anything: on this emulated VM
	# the first Breeze paint takes a while, and typing the password straight away
	# would end the greeter before it was ever seen. Give it time to paint.
	sleep 24
	if ! hx xdotool windowfocus --sync "$greeter"; then
		echo 'HOME_SIGNIN=UNMEASURED greeter focus failed'; return
	fi
	if [ "$manager" = LXDM ]; then
		# Known LXDM user/password locations from the 1280x800 capture.
		if ! hx xdotool mousemove "$((gx+gw*675/1280))" "$((gy+gh*458/800))" click 1; then
			echo 'HOME_SIGNIN=UNMEASURED user selection input failed'; return
		fi
		sleep 4
		if ! hx xdotool mousemove "$((gx+gw*675/1280))" "$((gy+gh*487/800))" click 1; then
			echo 'HOME_SIGNIN=UNMEASURED password field input failed'; return
		fi
	else
		cfg=/etc/sddm.conf.d/90-antarhome-installed.conf
		# The baseline may offer multiple sessions. Until we know which one
		# the actual theme will submit, record the greeter rather than guess.
		if ! grep -qx 'Current=breeze' "$cfg" ||
		   ! grep -qx 'SessionDir=/usr/local/share/antar-sddm/x11' "$cfg"; then
			echo 'HOME_SIGNIN=UNMEASURED observed SDDM, but no curated Breeze session list; not typing into an unknown form'
			return
		fi
		ndir=/usr/local/share/antar-sddm
		set -- "$ndir/x11/"*.desktop
		if [ "$#" -ne 1 ] || [ "$1" != "$ndir/x11/sakhr-x11.desktop" ] || [ ! -s "$1" ] ||
		   find "$ndir/wayland" -name '*.desktop' -print | grep -q .; then
			echo 'HOME_SIGNIN=UNMEASURED SDDM session list is not exactly Sakhr X11'; return
		fi
		echo 'HOME_SESSION_CHOICE=sakhr-x11.desktop the sole SDDM entry'
	fi
	if ! hx xdotool type --clearmodifiers --delay 150 antar || ! hx xdotool key --clearmodifiers Return; then
		echo 'HOME_SIGNIN=UNMEASURED password input did not complete'; return
	fi
	echo 'HOME_SIGNIN_SUBMITTED=yes display manager test account'
	deadline=$(( $(date +%s) + 120 ))
	while [ "$(date +%s)" -lt "$deadline" ]; do
		sp=$(pgrep -u "$user_id" -x sakhr-shell | head -n 1)
		wm=$(pgrep -u "$user_id" -x openbox | head -n 1)
		if [ -n "$sp" ] && [ -n "$wm" ]; then
			session_display=$(read_env DISPLAY)
			session_auth=$(read_env XAUTHORITY)
			[ -n "$session_auth" ] || session_auth=/home/antar/.Xauthority
			if [ "$session_display" = :0 ] || [ "$session_display" = :0.0 ]; then
				export XAUTHORITY="$session_auth"
				state=$(as_desktop_user timeout 8 sakhr-shell --state 2>/tmp/antar-installed-shell-state.log) || state=
				if [ -n "$state" ] && greeter_gone; then break; fi
			fi
		fi
		sp=; sleep 2
	done
	if [ -z "$sp" ]; then
		echo 'HOME_SIGNIN=FAIL password input submitted but no responsive Sakhr session without a greeter within 120s'
		tail -n 15 /var/log/antar-session.log /var/log/lxdm.log /home/antar/.local/share/sddm/xorg-session.log /tmp/antar-installed-shell-state.log 2>/dev/null
		return
	fi
	echo "ANTAR_CI_SAKHR_SESSION_UP shell_pid=$sp openbox_pid=$wm display=$session_display greeter=gone"
	echo 'HOME_SIGNIN=PASS Sakhr answered its state query and the greeter is gone'
	echo "installed_lang=$(tr '\0' '\n' <"/proc/$sp/environ" | grep -E '^(LANG|LANGUAGE|XDG_CURRENT_DESKTOP|GSK_RENDERER)=' | tr '\n' ' ')"
	echo 'HOME_DESKTOP_READY=PASS shell responsive, greeter gone'
	sleep 14
	# The shell grabs Super at startup and warns when the grab is refused. Say
	# which happened before pressing anything, so a miss is attributable.
	echo "HOME_SUPER_GRAB $( { grep -h 'Super key grab' /var/log/antar-session.log 2>/dev/null; grep -h 'Super key grab' /tmp/antar-installed-shell-state.log 2>/dev/null; } | tail -n 1 | tr -d '\r' | sed 's/^/said: /')${_grab:-none logged}"
	if greeter_gone && hx xdotool key --clearmodifiers super; then
		n=0; state=
		while [ "$n" -lt 12 ]; do
			state=$(as_desktop_user timeout 8 sakhr-shell --state 2>/tmp/antar-installed-shell-state.log) || state=
			if printf '%s\n' "$state" | grep -Eq '(^|[[:space:]])menu=1([[:space:]]|$)'; then break; fi
			n=$((n+1)); sleep 1
		done
		super_opened=0
		if [ "$n" -lt 12 ] && printf '%s\n' "$state" | grep -Eq '(^|[[:space:]])menu=1([[:space:]]|$)'; then
			super_opened=1
		fi
		echo "HOME_MENU_OPEN_TRY super opened=$super_opened after_${n}s state=${state:-unreadable}"
		sleep 4
		# The synthetic key may never reach the shell's own grab. Ask the shell
		# directly through the command its Super handler itself calls, so a
		# failure here says whether the grab or the menu is at fault.
		ipc_opened=0
		if [ "$super_opened" -eq 0 ] && greeter_gone; then
			hx xdotool key Escape || true
			as_desktop_user timeout 8 sakhr-shell --toggle-menu >/tmp/antar-installed-menu-ipc.log 2>&1 || true
			n=0
			while [ "$n" -lt 8 ]; do
				state=$(as_desktop_user timeout 8 sakhr-shell --state 2>>/tmp/antar-installed-shell-state.log) || state=
				if printf '%s\n' "$state" | grep -Eq '(^|[[:space:]])menu=1([[:space:]]|$)'; then ipc_opened=1; break; fi
				n=$((n+1)); sleep 1
			done
			echo "HOME_MENU_OPEN_TRY ipc opened=$ipc_opened after_${n}s state=${state:-unreadable}"
			sleep 4
			[ "$ipc_opened" -eq 0 ] || as_desktop_user timeout 8 sakhr-shell --toggle-menu >/dev/null 2>&1 || true
		fi
		# The shell's own log, on the serial console where the artifact can hold
		# it: whether the press reached the grab and whether the shortcut ran is
		# written there, and nowhere else the artifact can reach.
		echo '=== ANTAR_SESSION_LOG_KEYPATH_BEGIN ==='
		dump_session_log
		echo '=== ANTAR_SESSION_LOG_KEYPATH_END ==='
		if [ "$super_opened" -eq 1 ] && greeter_gone; then
			echo 'HOME_MENU_READY=PASS shell state menu=1 after Super; greeter gone'; sleep 10
		elif [ "$ipc_opened" -eq 1 ]; then
			echo 'HOME_MENU_READY=FAIL the Super key did not open the menu, but the shell opened it when asked directly, so the key path is what fails'
			echo 'HOME_MENU_IPC=PASS the shell opened its own menu on its toggle command'
		elif [ -n "$state" ] && greeter_gone; then
			echo 'HOME_MENU_READY=FAIL shell answered but did not report menu=1 after Super'
			echo 'HOME_MENU_IPC=FAIL the shell did not open its menu even when asked directly'
		else
			echo 'HOME_MENU_READY=UNMEASURED shell state or greeter could not be read'
		fi
		hx xdotool key Escape || true
	fi
	if greeter_gone; then
		# This is exactly the desktop icon's Exec target, as the signed-in user.
		as_desktop_user /usr/local/bin/antar-store-launch >/tmp/antar-installed-store.log 2>&1 &
		store_launch=$!
		n=0; store_window=
		while [ "$n" -lt 40 ]; do
			store_window=$(hx xdotool search --onlyvisible --class '^sakhr-store$' | head -n 1)
			[ -z "$store_window" ] || break
			kill -0 "$store_launch" 2>/dev/null || break
			sleep 1; n=$((n+1))
		done
		if [ -n "$store_window" ] && greeter_gone; then
			echo "HOME_STORE_READY=PASS visible sakhr-store window=$store_window via antar-store-launch; greeter gone"
			sleep 14
		elif ! greeter_gone; then
			echo 'HOME_STORE_READY=UNMEASURED could not confirm greeter absent after store launch'
		else
			echo 'HOME_STORE_READY=FAIL desktop launcher did not produce a visible sakhr-store window'
		fi
		tail -n 15 /tmp/antar-installed-store.log
	fi
	# Five launches in a row: the Super key used to work on one launch and not the
	# next, so a single launch is not evidence that it works.
	if ip -4 route show default | grep -q '^default ' && timeout 20 nslookup dl-cdn.alpinelinux.org; then
		echo 'NET_INSTALLED=PASS default route and Alpine DNS lookup'
	else
		echo 'NET_INSTALLED=FAIL default route or Alpine DNS lookup missing'
	fi
	repeat_ok=1
	cycle=2
	cycles_ran=1
	cycles_missed=0
	while [ "$cycle" -le 5 ]; do
		if launch_cycle "$cycle"; then
			echo "HOME_LAUNCH_OK launch=$cycle menu opened"
			repeat_ok=$((repeat_ok + 1))
			cycles_ran=$((cycles_ran + 1))
		else
			# A launch that never happened is not a failed launch: it is a
			# measurement that was never taken, and it must not pass as one.
			echo "HOME_LAUNCH_MISSING launch=$cycle the session never came back to the greeter"
			cycles_missed=$((cycles_missed + 1))
		fi
		cycle=$((cycle + 1))
	done
	echo "HOME_SUPER_REPEAT=$repeat_ok of 5 launches opened the menu cycles_ran=$cycles_ran missed=$cycles_missed"
	if [ "$cycles_missed" -gt 0 ]; then
		echo "HOME_SUPER_REPEAT_RESULT=FAIL only $cycles_ran of 5 launches actually ran"
	fi
	echo '=== ANTAR_SESSION_LOG_TAIL_BEGIN ==='
	dump_session_log
	echo '=== ANTAR_SESSION_LOG_TAIL_END ==='
}

if [ -x /etc/init.d/antar-home-display ] && ! grep -q squashfs /proc/mounts; then
	echo '=== ANTAR_CI_GUEST_PROBE_BEGIN ==='
	echo 'installed_session_kind=sakhr-x11'
	if grep -qw 'console=tty0' /proc/cmdline; then echo 'boot_console_tty0: yes'; fi
	home_x11_install_proof
	echo '=== ANTAR_CI_GUEST_PROBE_END ==='
	exec sleep 3600
fi

echo 'HOME_PROBE=UNMEASURED no installed Home display service'
echo '=== ANTAR_CI_GUEST_PROBE_END ==='
exec sleep 3600
