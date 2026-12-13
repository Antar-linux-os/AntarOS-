#!/bin/sh
# Gate: every picture that ships inside the image must be documented.
#
# Fails when a file in the backgrounds folder has no manifest entry, when its
# sha256 does not match the manifest, or when its licence is not one this
# project is allowed to distribute. A missing licence is a build failure, not a
# warning: the point is that nobody can drop a picture in and have it ship
# without saying where it came from.
#
# Usage: ci/check-backgrounds.sh [--warn] [manifest]
set -eu

# --warn: report the same failures but exit 0. For landing the gate before the
# pictures it objects to have been dealt with. Remove the flag to enforce.
WARN=0
[ "${1:-}" = "--warn" ] && { WARN=1; shift; }

KIT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MANIFEST=${1:-$KIT/assets/BACKGROUNDS.manifest}
DIRS="overlay/usr/share/backgrounds/antar overlay-home/usr/share/backgrounds/antar overlay-pro/usr/share/backgrounds/antar"

fail=0
files=0
bad() { printf 'FAIL  %s\n' "$*"; fail=$((fail+1)); }
ok()  { printf 'ok    %s\n' "$*"; }

allowed() {
	case "$1" in
		CC0-1.0|PUBLIC-DOMAIN|OWN-WORK|MIT|OFL-1.1|APACHE-2.0|\
		GPL-2.0-or-later|GPL-3.0-only|LGPL-2.1-or-later|BSD-2-Clause|BSD-3-Clause)
			return 0 ;;
	esac
	return 1
}

if [ ! -f "$MANIFEST" ]; then
	printf 'FAIL  manifest missing: %s\n' "${MANIFEST#$KIT/}"
	printf '      every picture in the image needs a manifest entry\n'
	exit 1
fi

for d in $DIRS; do
	[ -d "$KIT/$d" ] || continue
	for f in "$KIT/$d"/*; do
		[ -f "$f" ] || continue
		files=$((files+1))
		name=$(basename "$f")
		rel=${f#$KIT/}
		# A copy that differs from its twin in the other overlay gets its own
		# line keyed by path; otherwise one line covers every copy by filename.
		line=$(awk -F'\t' -v p="$rel" -v n="$name" '$1==p {print; exit}' "$MANIFEST")
		[ -n "$line" ] || line=$(awk -F'\t' -v n="$name" '$1==n {print; exit}' "$MANIFEST")
		if [ -z "$line" ]; then
			bad "$rel: no entry in assets/BACKGROUNDS.manifest"
			continue
		fi
		msha=$(printf '%s\n' "$line" | cut -f2)
		msize=$(printf '%s\n' "$line" | cut -f3)
		mlic=$(printf '%s\n' "$line" | cut -f4)
		msrc=$(printf '%s\n' "$line" | cut -f5)
		sha=$(sha256sum "$f" | cut -d' ' -f1)
		size=$(wc -c < "$f" | tr -d ' ')
		problems=0
		if [ "$sha" != "$msha" ]; then
			bad "$rel: sha256 differs from the manifest"
			printf '        file     %s\n        manifest %s\n' "$sha" "$msha"
			problems=1
		fi
		if [ "$size" != "$msize" ]; then
			bad "$rel: size differs from the manifest (file $size, manifest $msize)"
			problems=1
		fi
		if ! allowed "$mlic"; then
			bad "$rel: licence '$mlic' is not cleared to ship"
			printf '        source: %s\n' "${msrc:-none recorded}"
			problems=1
		fi
		if [ -z "$msrc" ] || [ "$msrc" = "-" ]; then
			bad "$rel: no source recorded"
			problems=1
		fi
		[ "$problems" = 0 ] && ok "$rel ($mlic)"
	done
done

# A manifest line with no file is not fatal, but it means the record is drifting.
while IFS='	' read -r name msha msize mlic msrc rest; do
	case "$name" in ''|'#'*) continue ;; esac
	found=0
	for d in $DIRS; do
		[ -f "$KIT/$d/$name" ] && found=1
	done
	case "$name" in */*) found=0; [ -f "$KIT/$name" ] && found=1 ;; esac
	[ "$found" = 0 ] && printf 'warn  %s is in the manifest but not in the tree\n' "$name"
done < "$MANIFEST"

printf '\n%s: %s file(s) checked, %s failure(s)\n' \
	"$([ "$fail" = 0 ] && echo PASS || echo FAIL)" "$files" "$fail"
if [ "$fail" = 0 ]; then exit 0; fi
if [ "$WARN" = 1 ]; then
	printf 'WARN mode: %s failure(s) reported, build not blocked\n' "$fail"
	exit 0
fi
exit 1
