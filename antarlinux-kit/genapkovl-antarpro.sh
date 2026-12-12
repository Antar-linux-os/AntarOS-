#!/bin/sh -e
# Pro live-system overlay for mkimage.
HOSTNAME=${1:-antarpro}
KIT=${ANTAR_KIT:?ANTAR_KIT not set}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
out=$(pwd)
cp -a "$KIT/overlay-pro/." "$tmp/"
chown -R 0:0 "$tmp"
chmod 0755 "$tmp/etc/init.d/antarpro-setup" "$tmp/usr/local/bin/antarpro-installer" "$tmp/usr/local/bin/antarpro-branding"
chmod 0640 "$tmp/etc/doas.conf"
# Installed packages match the Pro live image and are also available from the boot repository.
mkdir -p "$tmp/etc/apk/keys"
if [ -n "${PACKAGER_PRIVKEY:-}" ] && [ -f "$PACKAGER_PRIVKEY.pub" ]; then
    cp "$PACKAGER_PRIVKEY.pub" "$tmp/etc/apk/keys/"
fi
cp "$KIT/overlay-pro/etc/apk/repositories" "$tmp/etc/apk/repositories"
for f in live apps extra; do
    sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$KIT/packages-pro/$f.list"
done | sort -u > "$tmp/etc/apk/world"
mkdir -p "$tmp/etc/runlevels/boot" "$tmp/etc/runlevels/default" "$tmp/home/antar/.config"
for s in loopback cgroups; do ln -sf "/etc/init.d/$s" "$tmp/etc/runlevels/boot/$s"; done
for s in antarpro-setup dbus elogind networkmanager dnsmasq sddm; do ln -sf "/etc/init.d/$s" "$tmp/etc/runlevels/default/$s"; done
mkdir -p "$tmp/home/antar/.config/systemd/user" "$tmp/home/antar/.config/pipewire/pipewire.conf.d"
chown -R 1000:1000 "$tmp/home/antar"
. "$KIT/antar-filter.sh"
antar_install_filter "$tmp"
printf '%s\n' "$HOSTNAME" > "$tmp/etc/hostname"
( cd "$tmp" && tar --numeric-owner -czf "$out/$HOSTNAME.apkovl.tar.gz" . )
