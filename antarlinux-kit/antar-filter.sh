# AntarLinuxOS: family DNS filter, shared by the live-image builders.
# Sourced by genapkovl-antar.sh and genapkovl-antarpro.sh. Do not run directly.
#
# What it installs under the overlay root:
#   - dnsmasq as a local resolver on 127.0.0.1, with a build-time adult-site blocklist
#   - family-filtered upstream resolvers (second layer) and forced safe search
#   - resolv.conf: 127.0.0.1 first, then two family resolvers as fallback, so a dead
#     dnsmasq never leaves the machine without DNS
#   - DHCP clients and NetworkManager told not to overwrite resolv.conf

ANTAR_BLOCKLIST_URL="https://raw.githubusercontent.com/StevenBlack/hosts/master/alternates/porn/hosts"
ANTAR_BLOCKLIST_MIN=50000

antar_install_filter() {
	root=$1
	[ -d "$root" ] || { echo "antar-filter: no overlay root" >&2; return 1; }
	mkdir -p "$root/etc/dnsmasq.d" "$root/etc/udhcpc" "$root/etc/NetworkManager/conf.d"

	# 1) main dnsmasq config. The blocklist lives in conf-dir with a glob, so a
	#    missing blocklist file never stops dnsmasq from starting.
	cat > "$root/etc/dnsmasq.conf" <<'CONF'
# AntarLinuxOS family DNS filter
listen-address=127.0.0.1
bind-interfaces
no-resolv
no-poll
cache-size=2000

# Upstream family-filtered resolvers (second layer behind the blocklist):
# Cloudflare for Families, then CleanBrowsing Family.
server=1.1.1.3
server=1.0.0.3
server=185.228.168.168
server=185.228.169.168

# Ask browsers not to use their own DNS-over-HTTPS, which would skip this filter.
local=/use-application-dns.net/

# Forced safe search
cname=www.google.com,forcesafesearch.google.com
cname=google.com,forcesafesearch.google.com
cname=www.youtube.com,restrict.youtube.com
cname=m.youtube.com,restrict.youtube.com
cname=youtubei.googleapis.com,restrict.youtube.com
cname=youtube.googleapis.com,restrict.youtube.com
cname=www.youtube-nocookie.com,restrict.youtube.com

# The adult-site blocklist is generated at build time into this directory.
conf-dir=/etc/dnsmasq.d,*.conf
CONF

	# 2) resolv.conf: local first, family resolvers as fallback
	printf '%s\n' 'nameserver 127.0.0.1' 'nameserver 1.1.1.3' 'nameserver 1.0.0.3' > "$root/etc/resolv.conf"

	# 3) keep DHCP clients and NetworkManager from rewriting resolv.conf
	printf '%s\n' '# AntarLinuxOS: resolv.conf is managed by the local DNS filter' 'RESOLV_CONF="no"' > "$root/etc/udhcpc/udhcpc.conf"
	cat > "$root/etc/dhcpcd.conf" <<'CONF'
# AntarLinuxOS: do not overwrite resolv.conf (managed by the local DNS filter)
hostname
clientid
persistent
option rapid_commit
option domain_name_servers, domain_name, domain_search, host_name
option classless_static_routes
option interface_mtu
require dhcp_server_identifier
slaac private
nohook resolv.conf
CONF
	printf '%s\n' '[main]' 'dns=none' 'rc-manager=unmanaged' > "$root/etc/NetworkManager/conf.d/10-antar-dns.conf"

	# 4) blocklist, generated now (not committed to the repository)
	raw=$(mktemp)
	curl -fsSL --retry 3 --max-time 180 "$ANTAR_BLOCKLIST_URL" -o "$raw" \
		|| { echo "antar-filter: could not download the blocklist" >&2; rm -f "$raw"; return 1; }
	# Keep only plain hostnames: drop comments, localhost-style names, anything
	# without a dot, anything not a valid hostname; lowercase; dedupe.
	awk '
		{ sub(/\r$/, "") }
		/^[[:space:]]*#/ { next }
		$1 != "0.0.0.0" && $1 != "127.0.0.1" { next }
		{
			h = tolower($2)
			if (h == "" || h ~ /^(localhost|local|broadcasthost|ip6-.*)$/) next
			if (h !~ /\./) next
			if (h !~ /^[a-z0-9]([a-z0-9._-]*[a-z0-9])?$/) next
			if (h ~ /\.\./) next
			if (h ~ /^[0-9.]+$/) next
			if (!(h in seen)) { seen[h] = 1; print h }
		}
	' "$raw" | sort -u > "$raw.domains"
	n=$(wc -l < "$raw.domains")
	if [ "$n" -lt "$ANTAR_BLOCKLIST_MIN" ]; then
		echo "antar-filter: blocklist has only $n domains, expected over $ANTAR_BLOCKLIST_MIN" >&2
		rm -f "$raw" "$raw.domains"; return 1
	fi
	sed 's#.*#address=/&/\##' "$raw.domains" > "$root/etc/dnsmasq.d/antar-blocklist.conf"
	echo "antar-filter: blocklist domains = $n"
	rm -f "$raw" "$raw.domains"

	# 5) let dnsmasq itself check the config, so a bad line never reaches a boot
	if command -v dnsmasq >/dev/null 2>&1; then
		testconf=$(mktemp)
		sed "s#/etc/dnsmasq.d#$root/etc/dnsmasq.d#" "$root/etc/dnsmasq.conf" > "$testconf"
		if dnsmasq --test --conf-file="$testconf"; then
			echo "antar-filter: dnsmasq --test passed"
		else
			echo "antar-filter: dnsmasq rejected the generated config" >&2
			rm -f "$testconf"; return 1
		fi
		rm -f "$testconf"
	else
		echo "antar-filter: dnsmasq not on the builder, config test skipped" >&2
	fi
}
