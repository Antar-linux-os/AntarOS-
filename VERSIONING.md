# Versions, tags and releases

## Versions
`MAJOR.MINOR.PATCH`, in `antarlinux-kit/VERSION`. That one file is the only place the
number lives: the boot menus, the terminal banner, the window titles and the release
body all read it.

- `PATCH` for a rebuild that fixes something without changing what the system is.
- `MINOR` for a new capability the user can see.
- `MAJOR` for a change that breaks the way the system is installed or used.

## Tags and releases
- One release per edition per version. The tag is `build-<n>`, counting up across the
  whole project, never reused.
- The title is `AntarLinuxOS <version>` for 32-bit and `AntarLinuxOS 64 <version>` for
  64-bit.
- One ISO and one `SHA256SUMS.txt` per release, under 2 GiB. An image is never split.
- The 64-bit edition carries the `latest` label. The 32-bit one does not.
- A published release is final. Its tag, its title and its files never change. If a
  release is wrong, the next version fixes it.
- A release body may be corrected in place when its text is wrong, and the correction
  is committed to this repository in the same breath.
- Drafts are made by the workflow, checked against [QA-CHECKLIST.md](QA-CHECKLIST.md),
  and published only after their frames have been looked at.

## Branches
- `main` carries what a reader needs: the README, the docs and screenshots, the
  license, and `antarlinux-kit.txt`, the single file that rebuilds the kit.
- The kit sources and the CI workflow live on `work/live-x86`; the bundle on `main` is
  regenerated from them with `antarlinux-kit/make-bundle.py`, so the bundle and the
  sources never disagree.
- Builds are dispatched from `test/live-x86`, which mirrors `work/live-x86`.
- `main` is protected: no force-pushes, no deletion. History is not rewritten.

## What the publish step needs
The workflow creates the draft with its own `GITHUB_TOKEN`, so the repository's
Actions setting **Workflow permissions** must be *Read and write*. With the read-only
default the run goes all the way through the build, the boot tests and the install
test, and then stops at the publish step with
`HTTP 403: Resource not accessible by integration`. Nothing is lost: the image is
rebuilt on the next attempt, but an hour is. The setting lives at Settings → Actions
→ General → Workflow permissions, or:

```sh
curl -X PUT -H "Authorization: Bearer $TOKEN" \
  https://api.github.com/repos/OWNER/REPO/actions/permissions/workflow \
  -d '{"default_workflow_permissions":"write","can_approve_pull_request_reviews":false}'
```

## How a release is made
1. Change the kit, commit it, push to `test/live-x86`.
2. Dispatch `build.yml` with the tag, the version, `boots=all` and `publish=draft`.
3. Download the evidence, look at every frame, and check
   [QA-CHECKLIST.md](QA-CHECKLIST.md).
4. Publish the draft with the title, the `latest` label for 64-bit, and no
   pre-release flag.
5. Add the version to [CHANGELOG.md](CHANGELOG.md).
