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

tmp=$(mktemp)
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
<p class="note">كل صورة داخل النظام مذكورة هنا بترخيصها ومصدرها. الجدول يُبنى آلياً من
<code>assets/BACKGROUNDS.manifest</code>، ونفس الملف يفحصه البناء ويفشل إذا وجد صورة بلا ترخيص.</p>
<h1>Picture credits</h1>
<p class="note">Every picture shipped inside the image is listed here with its licence and source.
This table is generated from <code>assets/BACKGROUNDS.manifest</code>, the same file the build
checks; the build fails if a picture has no entry.</p>
<table>
<thead><tr>
 <th>الملف<br>File</th><th>الترخيص<br>Licence</th><th>المصدر<br>Source</th>
 <th>أضيف بواسطة<br>Added by</th><th>التاريخ<br>Date</th><th>ملاحظة<br>Note</th>
</tr></thead>
<tbody>
HTML
	while IFS='	' read -r name msha msize mlic msrc by when note; do
		case "$name" in ''|'#'*) continue ;; esac
		src=$msrc
		case "$msrc" in
			http*) src="<a href=\"$msrc\">$msrc</a>" ;;
		esac
		printf '<tr><td><code>%s</code></td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>\n' \
			"$name" "$mlic" "$src" "$by" "$when" "$note"
	done < "$MANIFEST"
	cat <<'HTML'
</tbody>
</table>
<p class="note">صور لم يُثبت ترخيصها لا تظهر هنا لأنها لا تُشحن. / Pictures with no proven licence
are not listed here because they do not ship.</p>
</html>
HTML
} > "$tmp"

mkdir -p "$(dirname "$OUT")"
mv "$tmp" "$OUT"
printf 'credits written: %s\n' "${OUT#$KIT/}"
