#!/usr/bin/env bash
set -euo pipefail
iso=$(realpath "$1")
proof=$(realpath "$(dirname "$0")")
mkdir -p evidence
work=$(mktemp -d)
cleanup() { if mountpoint -q "$work/media"; then sudo umount "$work/media" || return; fi; rm -rf "$work"; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
cd "$(dirname "$proof")"

qboot() (
    mode=$1; limit=$2; shift 2
    out="evidence/serial-$mode.log"
    sock="$work/$mode.sock"
    qemu-system-x86_64 -machine accel=tcg -m 4096 -vga virtio -display none \
        -monitor "unix:$sock,server,nowait" -serial "file:$out" "$@" \
        >"evidence/qemu-$mode.log" 2>&1 &
    qpid=$!
    trap 'kill "$qpid" 2>/dev/null || true; wait "$qpid" 2>/dev/null || true' EXIT
    deadline=$((SECONDS+limit))
    declare -A shot=()
    while kill -0 "$qpid" 2>/dev/null && ((SECONDS < deadline)); do
        case "$mode" in
            install) grep -q '^=== ANTAR_CI_INSTALL_END ' "$out" 2>/dev/null && break ;;
            plain) grep -q 'login:' "$out" 2>/dev/null && break ;;
            installed)
                if [[ -S "$sock" ]]; then
                    # The menu question is open for a few seconds before it is
                    # answered; a frame taken then shows what the key did.
                    for which in super ipc; do
                        [[ -z "${shot[MENU_$which]:-}" ]] || continue
                        grep -q "^HOME_MENU_OPEN_TRY $which " "$out" 2>/dev/null || continue
                        shot[MENU_$which]=1
                        printf 'screendump evidence/installed-menu_%s.ppm\n' "$which" |
                            timeout 5 socat - "UNIX-CONNECT:$sock" >>"evidence/monitor-$mode.log" 2>&1 || true
                    done
                    for tag in GREETER DESKTOP_READY MENU_READY STORE_READY; do
                        [[ -z "${shot[$tag]:-}" ]] || continue
                        grep -q "^HOME_$tag=PASS " "$out" 2>/dev/null || continue
                        [[ "$tag" == GREETER ]] || grep -q '^ANTAR_CI_SAKHR_SESSION_UP .*greeter=gone' "$out" || continue
                        capture="evidence/installed-${tag,,}.ppm"
                        if [[ "$tag" == GREETER ]]; then
                            # The window exists before it paints: take a few frames
                            # and keep the one that has a picture in it.
                            for i in 1 2 3 4 5 6 7 8; do
                                sleep 3
                                printf 'screendump evidence/greeter-%s.ppm\n' "$i" |
                                    timeout 5 socat - "UNIX-CONNECT:$sock" >>"evidence/monitor-$mode.log" 2>&1 || true
                            done
                            python3 "$proof/pick-frame.py" "$capture" evidence/greeter-*.ppm || true
                            rm -f evidence/greeter-*.ppm
                            shot[$tag]=1
                            continue
                        fi
                        if printf 'screendump %s\n' "$capture" | timeout 5 socat - "UNIX-CONNECT:$sock" >>"evidence/monitor-$mode.log" 2>&1 && [[ -s "$capture" ]]; then
                            shot[$tag]=1
                        fi
                    done
                fi
                if grep -q '^=== ANTAR_CI_GUEST_PROBE_END ===' "$out" 2>/dev/null; then
                    # Keep a raw framebuffer whatever the probe managed to measure.
                    if [[ -S "$sock" ]]; then
                        printf 'screendump evidence/installed-final.ppm\n' |
                            timeout 5 socat - "UNIX-CONNECT:$sock" >>"evidence/monitor-$mode.log" 2>&1 || true
                    fi
                    break
                fi
                ;;
        esac
        sleep 2
    done
    if ((SECONDS >= deadline)); then echo "$mode=UNMEASURED VM reached ${limit}s timeout" >> evidence/host-verdicts.txt; fi
    if [[ "$mode" == install ]]; then
        # Do not stop the guest on the success line while it is still syncing.
        for _ in $(seq 1 30); do kill -0 "$qpid" 2>/dev/null || break; sleep 2; done
        if kill -0 "$qpid" 2>/dev/null; then
            echo 'install=UNMEASURED guest did not shut down after install result' >> evidence/host-verdicts.txt
            return 1
        fi
    fi
    return 0
)

# Read the build's source pin from the actual SquashFS, independently of how
# much of that payload setup-disk copied. Live and installed pins are separate.
mkdir -p "$work/media"
sudo mount -o loop,ro "$iso" "$work/media"
unsquashfs -cat "$work/media/antar-rootfs.squashfs" etc/antar-sakhr-commit | tee evidence/live-sakhr-sha.txt
sudo umount "$work/media"

qemu-img create -f qcow2 "$work/target.qcow2" 10G
install_rc=0
qboot install 3300 -smbios type=1,product=AntarCI -nic none -boot d -cdrom "$iso" \
    -drive "file=$work/target.qcow2,if=virtio,format=qcow2" || install_rc=$?
if [[ "$install_rc" = 0 ]] && grep -q '^=== ANTAR_CI_INSTALL_END rc=0 ===' evidence/serial-install.log; then
    echo 'install_run=PASS guest installer returned rc=0 and shut down' | tee -a evidence/host-verdicts.txt
else
    if grep -q '^=== ANTAR_CI_INSTALL_END rc=[1-9][0-9]* ===' evidence/serial-install.log; then
        echo 'install_run=FAIL installer returned a nonzero result' | tee -a evidence/host-verdicts.txt
    else
        echo 'install_run=UNMEASURED no complete installer result and shutdown' | tee -a evidence/host-verdicts.txt
    fi
    python3 "$proof/report.py"
    exit 1
fi

qboot plain 180 -nic none -snapshot -boot c -drive "file=$work/target.qcow2,if=virtio,format=qcow2"

# The original disk is the installed product. The only change to the overlay is
# a replacement of the existing DMI-gated CI observer, not a product file.
qemu-img create -f qcow2 -F qcow2 -b "$work/target.qcow2" "$work/observed.qcow2"
export LIBGUESTFS_BACKEND=direct
parts=$(sudo --preserve-env=LIBGUESTFS_BACKEND virt-filesystems -a "$work/observed.qcow2" --filesystems --no-title)
root=$(while read -r fs; do
    [[ -n "$fs" ]] || continue
    if sudo --preserve-env=LIBGUESTFS_BACKEND guestfish --ro -a "$work/observed.qcow2" -m "$fs" is-file /usr/local/bin/antar-ci-guest-probe | grep -qx true; then printf '%s\n' "$fs"; break; fi
 done <<< "$parts")
if [[ -z "$root" ]]; then
    echo 'observer=UNMEASURED could not locate the installed CI probe' | tee -a evidence/host-verdicts.txt
    python3 "$proof/report.py"
    exit 1
fi
# Read the untouched backing disk, before the observer boots. One appliance
# session for all checks; a missing file stays false rather than being inferred.
sudo --preserve-env=LIBGUESTFS_BACKEND guestfish --ro -a "$work/target.qcow2" -m "$root" <<'AUDIT' | tee evidence/installed-target-files.txt
echo checking original installed target disk
echo is-file /etc/antar-sakhr-commit
is-file /etc/antar-sakhr-commit
echo is-file /usr/bin/sakhr-shell
is-file /usr/bin/sakhr-shell
echo is-file /usr/bin/sakhr-session
is-file /usr/bin/sakhr-session
echo is-file /usr/bin/sakhr-store
is-file /usr/bin/sakhr-store
echo is-file /usr/local/bin/antar-sakhr-x11
is-file /usr/local/bin/antar-sakhr-x11
echo is-file /usr/share/xsessions/sakhr-x11.desktop
is-file /usr/share/xsessions/sakhr-x11.desktop
echo is-file /usr/share/sakhr/session/openbox-rc.xml
is-file /usr/share/sakhr/session/openbox-rc.xml
echo is-file /usr/share/sakhr/wallpaper.jpg
is-file /usr/share/sakhr/wallpaper.jpg
echo is-file /usr/share/backgrounds/antar/00-arabic-green.jpg
is-file /usr/share/backgrounds/antar/00-arabic-green.jpg
echo is-file /usr/share/backgrounds/antar/default.png
is-file /usr/share/backgrounds/antar/default.png
AUDIT
if ! sudo --preserve-env=LIBGUESTFS_BACKEND guestfish --ro -a "$work/target.qcow2" -m "$root" cat /etc/antar-sakhr-commit | tee evidence/installed-sakhr-sha.txt; then
    echo 'installed_sakhr_sha=UNMEASURED no recorded Sakhr commit on the installed disk' | tee -a evidence/host-verdicts.txt
fi
sudo --preserve-env=LIBGUESTFS_BACKEND guestfish -a "$work/observed.qcow2" -m "$root" <<GUEST
upload $proof/guest.sh /usr/local/bin/antar-ci-guest-probe
chmod 0755 /usr/local/bin/antar-ci-guest-probe
GUEST
qboot installed 720 -smbios type=1,product=AntarCI -nic user,model=e1000 -boot c \
    -drive "file=$work/observed.qcow2,if=virtio,format=qcow2"
python3 "$proof/report.py"
