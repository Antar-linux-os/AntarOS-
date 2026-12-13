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

	deadline=$(( $(date +%s) + 90 ))
	while :; do
		if pgrep -f '[/](sddm-greeter|sddm-greeter-qt6)([[:space:]]|$)' >/dev/null; then
			manager=SDDM
			class_pattern='^sddm-greeter(-qt6)?$'
			xpid=$(pgrep -x Xorg | head -n 1)
			if [ -n "$xpid" ]; then
				XAUTHORITY=$(tr '\0' '\n' <"/proc/$xpid/cmdline" | awk 'got {print;exit} $0=="-auth" {got=1}')
				export XAUTHORITY
			fi
		else
			manager=LXDM
			class_pattern='^lxdm-greeter-gtk$'
			export XAUTHORITY=/var/run/lxdm/lxdm-:0.auth
		fi
		pick_greeter && break
		if [ "$(date +%s)" -ge "$deadline" ]; then
			echo "HOME_GREETER=UNMEASURED manager_probe=$manager; no visible X11 greeter client at least half the screen in both dimensions"
			return
		fi
		sleep 2
	done
	class=$(hx xprop -id "$greeter" WM_CLASS | tr '\n' ' ')
	echo "HOME_GREETER=PASS manager=$manager window=$greeter geometry=${gw}x${gh}+${gx}+${gy} screen=${root_w}x${root_h} $class"
	sleep 7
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
	if greeter_gone && hx xdotool key --clearmodifiers super; then
		n=0; state=
		while [ "$n" -lt 12 ]; do
			state=$(as_desktop_user timeout 8 sakhr-shell --state 2>/tmp/antar-installed-shell-state.log) || state=
			if printf '%s\n' "$state" | grep -Eq '(^|[[:space:]])menu=1([[:space:]]|$)'; then break; fi
			n=$((n+1)); sleep 1
		done
		if [ "$n" -lt 12 ] && greeter_gone; then
			echo 'HOME_MENU_READY=PASS shell state menu=1; greeter gone'; sleep 14
		elif [ -n "$state" ] && greeter_gone; then
			echo 'HOME_MENU_READY=FAIL shell answered but did not report menu=1 after Super'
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
	if ip -4 route show default | grep -q '^default ' && timeout 20 nslookup dl-cdn.alpinelinux.org; then
		echo 'NET_INSTALLED=PASS default route and Alpine DNS lookup'
	else
		echo 'NET_INSTALLED=FAIL default route or Alpine DNS lookup missing'
	fi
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
