#!/usr/bin/env bash
set -euo pipefail
iso=$(realpath "$1")
proof=$(realpath "$(dirname "$0")")
mkdir -p evidence
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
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
                    for tag in GREETER DESKTOP_READY MENU_READY STORE_READY; do
                        [[ -z "${shot[$tag]:-}" ]] || continue
                        grep -q "^HOME_$tag=PASS " "$out" 2>/dev/null || continue
                        [[ "$tag" == GREETER ]] || grep -q '^ANTAR_CI_SAKHR_SESSION_UP .*greeter=gone' "$out" || continue
                        capture="evidence/installed-${tag,,}.ppm"
                        if printf 'screendump %s\n' "$capture" | timeout 5 socat - "UNIX-CONNECT:$sock" >>"evidence/monitor-$mode.log" 2>&1 && [[ -s "$capture" ]]; then
                            shot[$tag]=1
                        fi
                    done
                fi
                grep -q '^=== ANTAR_CI_GUEST_PROBE_END ===' "$out" 2>/dev/null && break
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
sudo --preserve-env=LIBGUESTFS_BACKEND guestfish --ro -a "$work/observed.qcow2" -m "$root" cat /etc/antar-sakhr-commit | tee evidence/installed-sakhr-sha.txt
sudo --preserve-env=LIBGUESTFS_BACKEND guestfish -a "$work/observed.qcow2" -m "$root" <<GUEST
upload $proof/guest.sh /usr/local/bin/antar-ci-guest-probe
chmod 0755 /usr/local/bin/antar-ci-guest-probe
GUEST
qboot installed 720 -smbios type=1,product=AntarCI -nic user,model=e1000 -boot c \
    -drive "file=$work/observed.qcow2,if=virtio,format=qcow2"
qboot plain 180 -nic none -snapshot -boot c -drive "file=$work/target.qcow2,if=virtio,format=qcow2"
python3 "$proof/report.py"
