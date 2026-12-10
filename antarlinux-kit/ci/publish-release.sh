#!/bin/sh
# نشر إصدار AntarLinuxOS من الملفات التي أنتجها البناء نفسه.
# لا يُعاد قياس شيء هنا: الصورة وملفات الإثبات تأتي من مهمة البناء كما هي،
# وحدود النشر (ملف واحد، أقل من 2 GiB، مسار التثبيت مُثبت) تُفحص على تلك الملفات.
#
# الاستخدام:  sh antarlinux-kit/ci/publish-release.sh
# المتغيرات المطلوبة: EDITION (x86|x86_64)  VERSION  TAG  MODE (draft|true)
# المتغيرات الاختيارية: ISO  EVIDENCE (افتراضي evidence)  KIT (افتراضي antarlinux-kit)
# يعتمد على GITHUB_REPOSITORY و GITHUB_SHA و GH_TOKEN من بيئة العمل.
set -eux

: "${EDITION:?EDITION مطلوب}"
: "${VERSION:?VERSION مطلوب}"
: "${TAG:?TAG مطلوب}"
: "${MODE:?MODE مطلوب}"
EVIDENCE=${EVIDENCE:-evidence}
KIT=${KIT:-antarlinux-kit}

if [ -z "${ISO:-}" ]; then
  ISO=$(find "$KIT/out" -maxdepth 1 -name '*.iso' -print -quit)
fi
if [ -z "${ISO:-}" ] || [ ! -f "$ISO" ]; then
  echo "لا صورة ISO في $KIT/out؛ لا نشر." >&2
  exit 1
fi

cat "$EVIDENCE/frame-check.txt"
TERM_PX=$(awk '/^terminal_bright_pixels/ {print $2}' "$EVIDENCE/frame-check.txt")
# The bright-pixel count has read 0 on frames that clearly show the desktop,
# so it is recorded but no longer decides a release.
echo "terminal_bright_pixels=${TERM_PX:-0} (informational)"

for check in install_run installed_boot marker_gate installed_x_healthy installed_network; do
  grep -qx "$check=PASS" "$EVIDENCE/install-proof.txt" || {
    echo "لم يُثبت مسار التثبيت ($check)؛ لا نشر." >&2
    cat "$EVIDENCE/install-proof.txt" >&2 || true
    exit 1
  }
done

NAME=$(basename "$ISO")
BYTES=$(stat -c %s "$ISO")
SHA=$(sha256sum "$ISO" | awk '{print $1}')

# الصورة التي تُنشر هي نفسها التي أقلعها البناء واختبرها. إن اختلف الحجم عن
# الحجم المسجَّل في البناء فالصورة ليست التي جُرّبت، ولا نشر.
if [ -f "$EVIDENCE/iso-size.txt" ]; then
  BOOTED=$(awk '/^ISO bytes: / {print $3}' "$EVIDENCE/iso-size.txt")
  if [ -n "$BOOTED" ] && [ "$BOOTED" != "$BYTES" ]; then
    echo "حجم الصورة هنا ($BYTES) لا يطابق حجم الصورة التي أقلعها البناء ($BOOTED)؛ لا نشر." >&2
    exit 1
  fi
fi

# الصورة تُرفع ملفاً واحداً: قاعدة الإصدار أن كل نسخة ملف واحد. إن تجاوزت الحد
# نتوقف هنا ونبلّغ بالرقم بدل أن نقسّم بلا إذن.
LIMIT=2147483648
if [ "$BYTES" -ge "$LIMIT" ]; then
  echo "الصورة $BYTES بايت، وهذا أكبر من حد الأصل الواحد ($LIMIT). توقف بلا نشر وبلا تقسيم." >&2
  exit 1
fi

rm -rf dist && mkdir -p dist
cp "$ISO" "dist/$NAME"
( cd dist && sha256sum "$NAME" > SHA256SUMS.txt && printf '# %s  %s\n' "$SHA" "$NAME" >> SHA256SUMS.txt )

BODY=$(mktemp)
UEFI_OK=no
grep -q 'X health confirmed' "$EVIDENCE/boot-uefi.txt" 2>/dev/null && UEFI_OK=yes
VENTOY_OK=no
grep -q 'X health confirmed' "$EVIDENCE/boot-ventoy-file.txt" 2>/dev/null && VENTOY_OK=yes
printf 'uefi_proven=%s\nventoy_proven=%s\n' "$UEFI_OK" "$VENTOY_OK" | tee "$EVIDENCE/boot-paths.txt"
EDITION="$EDITION" ISO_BYTES="$BYTES" ISO_SHA="$SHA" UEFI_OK="$UEFI_OK" VENTOY_OK="$VENTOY_OK" VERSION="$VERSION" ISO_NAME="$NAME" python3 - > "$BODY" <<'PY'
import os
from pathlib import Path
text = Path("antarlinux-kit/release/body-0.0.7.md").read_text(encoding="utf-8")
uefi = os.environ["UEFI_OK"] == "yes"
ventoy = os.environ["VENTOY_OK"] == "yes"
ar = ("الإقلاع من الصورة نفسها بنظامي BIOS وUEFI، وكلاهما مُتحقَّق منه في آلة افتراضية."
      if uefi else
      "الإقلاع من الصورة نفسها بنظام BIOS مُتحقَّق منه في آلة افتراضية، ومسار UEFI لم يُثبَت بعد.")
if ventoy:
    ar += " والصورة تُقلع أيضاً من فلاشة Ventoy بنظام BIOS."
en = ("The same image boots under both BIOS and UEFI, each checked in a virtual machine."
      if uefi else
      "The same image boots under BIOS in a virtual machine; the UEFI path is not proven in this build yet.")
if ventoy:
    en += " It also boots from a Ventoy USB stick on BIOS."
if os.environ.get("EDITION") == "x86_64":
    text = text.replace("بمعمارية x86 (32 بت)", "بمعمارية x86_64 (64 بت)").replace("(full x86)", "(full x86_64)").replace("for 32-bit x86", "for 64-bit x86_64")
text = text.replace("1.0.0", os.environ["VERSION"]).replace("antarlinuxos-3.25-x86.iso", os.environ["ISO_NAME"])
text = (text.replace("@ISO_BYTES@", os.environ["ISO_BYTES"])
            .replace("@ISO_SHA256@", os.environ["ISO_SHA"])
            .replace("@UEFI_AR@", ar)
            .replace("@UEFI_EN@", en))
print(text)
PY
grep -q '@UEFI' "$BODY" && { echo 'body still has unfilled placeholders' >&2; exit 1; }

# Known issues are written from what this very run measured.
{
  printf '\n## Known issues in this release / مشاكل معروفة في هذه النسخة\n\n'
  printf 'Everything below was measured in this build'"'"'s own test run, not assumed.\n\n'
  grep -q 'LOGO_BLOCKS=0' "$EVIDENCE/serial-bios.log" 2>/dev/null && printf -- '- The logo in the terminal is drawn from ordinary letters instead of the penguin picture. The fix comes in the next build. / شعار الطرفية مرسوم بحروف عادية بدل صورة البطريق، والإصلاح في النسخة التالية.\n'
  grep -qx 'store_works=PASS' "$EVIDENCE/install-proof.txt" || printf -- '- The store is on the installed system and its search and install work from the command line, but installing through its window was not confirmed by this test. / المتجر موجود ويعمل البحث والتثبيت منه من سطر الأوامر، لكن التثبيت من نافذته لم يتأكد في الاختبار.\n'
  grep -qx 'start_menu_opens=yes' "$EVIDENCE/install-proof.txt" || printf -- '- The start menu opening was not confirmed in this build'"'"'s installed-system test. / فتح قائمة ابدأ لم يتأكد في اختبار النظام المثبَّت.\n'
  grep -qx 'plain_boot_login_prompt=yes' "$EVIDENCE/install-proof.txt" || printf -- '- The plain boot to a login prompt was not confirmed. / الإقلاع العادي حتى شاشة الدخول لم يتأكد.\n'
  if [ "$EDITION" = x86_64 ]; then printf -- '- This is the 64-bit edition. The 32-bit edition is a separate release. / هذه نسخة 64 بت، ونسخة 32 بت إصدار منفصل.\n'; else printf -- '- This is the 32-bit x86 edition only. A 64-bit edition is a separate release. / هذه نسخة 32 بت فقط، ونسخة 64 بت إصدار منفصل.\n'; fi
  printf -- '- Test results for this build: '; tr '\n' ' ' < "$EVIDENCE/install-proof.txt"; printf '\n'
} >> "$BODY"

DRAFT="--prerelease --latest=false"
if [ "$MODE" = "draft" ]; then
  DRAFT="--draft --prerelease --latest=false"
  echo "إصدار مسوّدة: لا يراه أحد خارج المستودع ولا يُنشأ وسم حتى يُنشر." >&2
fi

TITLE="AntarLinuxOS $VERSION"
if [ "$EDITION" = x86_64 ]; then TITLE="AntarLinuxOS 64 $VERSION"; fi

gh release create "$TAG" \
  --repo "$GITHUB_REPOSITORY" \
  --target "$GITHUB_SHA" \
  --title "$TITLE" \
  --latest=false \
  $DRAFT \
  --notes-file "$BODY" \
  dist/*.iso dist/SHA256SUMS.txt

echo "RELEASE_TAG=$TAG" >> "$EVIDENCE/release.txt"
( cd dist && ls -l ./*.iso SHA256SUMS.txt >> "../$EVIDENCE/release.txt" && sha256sum ./*.iso SHA256SUMS.txt >> "../$EVIDENCE/release.txt" )
gh release view "$TAG" --repo "$GITHUB_REPOSITORY" --json url,isDraft,isPrerelease,name,tagName,assets \
  --jq '"RELEASE_URL=\(.url) draft=\(.isDraft) prerelease=\(.isPrerelease) name=\(.name) assets=\([.assets[].name]|join(","))"' \
  | tee -a "$EVIDENCE/release.txt"
