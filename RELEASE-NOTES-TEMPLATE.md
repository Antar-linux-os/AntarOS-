# Release notes template

Every release body uses this shape, in this order, in both languages. The generator
in `.github/workflows/build.yml` fills it from the build's own measurements; nothing
in it is typed from memory.

```
## تحذير أمان مهم / Important safety warning

- جرّبها أولاً في VirtualBox أو أي آلة افتراضية. / Try it first in VirtualBox or any virtual machine.
- خذ نسخة احتياطية من أي قرص فيه بيانات تحتاجها قبل تشغيل المثبّت، فالتثبيت يمسح القرص كاملاً.
  / Back up any disk that holds data you need before running the installer: installing erases the whole disk.

---

## AntarLinuxOS <VERSION> (full <ARCH>)

<سطر عربي: النسخة والمعمارية وسطح المكتب>
<English line: the edition, the architecture, the desktop>

### ما تم إثباته في هذا الإصدار / What this build proved
- <one line per thing the test run actually did, from its own proof file>

### طريقة التجربة / How to try it
1. نزّل `antarlinuxos-3.25-<arch>.iso` و`SHA256SUMS.txt` في مجلد فارغ.
   / Download the ISO and SHA256SUMS.txt into an empty folder.
2. تحقّق: الحجم **<BYTES>** بايت، والبصمة `<SHA256>`.
   / Check: size <BYTES> bytes, SHA256 <SHA256>.
3. <الخطوات في VirtualBox> / <the same steps in VirtualBox>

### English summary
<one paragraph: what the image is, what is installed, what was tested>

## Known issues in this release / مشاكل معروفة في هذه النسخة

Everything below was measured in this build's own test run, not assumed.

- <measured issue> / <same in Arabic>
- This is the <32-bit|64-bit> edition. / هذه نسخة <32|64> بت.
- Test results for this build: <the install-proof lines, verbatim>
```

Rules
- Title: `AntarLinuxOS <version>` for 32-bit, `AntarLinuxOS 64 <version>` for 64-bit.
- Tag: `build-<n>`, one release per edition.
- The architecture appears in the heading, the Arabic line, the English summary and
  the edition line, and all four agree.
- The known issues section lists only what this build measured. A fixed issue is
  removed from it, not softened.
- The test-results line is copied from `install-proof.txt` of that build.
- The 64-bit release carries the `latest` label; the 32-bit one does not.
