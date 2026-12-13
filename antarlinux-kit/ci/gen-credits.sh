#!/bin/sh
# Generate the credits page from assets/BACKGROUNDS.manifest.
#
# One source of truth: the same manifest the build gate checks. The page lists
# every picture that ships, its licence and where it came from, so the licences
# are visible in the product and not only in a commit.
#
# Usage: ci/gen-credits.sh [output.html]
set -eu

KIT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MANIFEST=${MANIFEST:-$KIT/assets/BACKGROUNDS.manifest}
OUT=${1:-$KIT/ci/site/credits.html}

[ -f "$MANIFEST" ] || { printf 'no manifest at %s\n' "$MANIFEST" >&2; exit 1; }

escape_html() { printf '%s' "$1" | sed 's/\&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g'; }
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
{
	cat <<'HTML'
<!doctype html>
<html lang="ar" dir="rtl">
<meta charset="utf-8">
<title>حقوق الصور — AntarLinuxOS / Picture credits</title>
<style>
 body{font-family:"Noto Sans Arabic",system-ui,sans-serif;max-width:60rem;margin:2rem auto;padding:0 1rem;line-height:1.6;color:#1c1c1c}
 table{border-collapse:collapse;width:100%;font-size:.95rem}
 th,td{border-bottom:1px solid #d8d8d8;padding:.5rem .4rem;text-align:start;vertical-align:top}
 th{background:#f4f4f4}
 code{font-size:.85em}
 .note{color:#555;font-size:.9rem}
</style>
<h1>حقوق الصور</h1>
<p class="note">يسرد هذا الجدول معلومات الترخيص والمصدر المسجّلة لخلفيات النظام. ويُبنى آلياً من
<code>assets/BACKGROUNDS.manifest</code>، وهو الملف نفسه الذي يفحصه البناء.</p>
<h1>Picture credits</h1>
<p class="note">This page lists the recorded licence and source information for system backgrounds.
This table is generated from <code>assets/BACKGROUNDS.manifest</code>, the same file the build
checks. The check currently reports warnings without stopping the build.</p>
<table>
<thead><tr>
 <th>الملف<br>File</th><th>الترخيص<br>Licence</th><th>المصدر<br>Source</th>
 <th>أضيف بواسطة<br>Added by</th><th>التاريخ<br>Date</th><th>ملاحظة<br>Note</th>
</tr></thead>
<tbody>
HTML
	while IFS='	' read -r name msha msize mlic msrc by when note; do
		case "$name" in ''|'#'*) continue ;; esac
		src=$(escape_html "$msrc")
		case "$msrc" in
			http://*|https://*) src="<a href=\"$src\">$src</a>" ;;
		esac
		printf '<tr><td><code>%s</code></td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>\n' \
			"$(escape_html "$name")" "$(escape_html "$mlic")" "$src" "$(escape_html "$by")" "$(escape_html "$when")" "$(escape_html "$note")"
	done < "$MANIFEST"
	cat <<'HTML'
</tbody>
</table>
<p class="note">وجود خلفية في هذه القائمة لا يعني أن ترخيصها مؤكّد. / A listing here does not mean the background is cleared for redistribution.</p>
</html>
HTML
} > "$tmp"

mkdir -p "$(dirname "$OUT")"
mv "$tmp" "$OUT"
printf 'credits written: %s\n' "${OUT#$KIT/}"
