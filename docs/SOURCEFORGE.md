# Publishing a home ISO through SourceForge

GitHub refuses a release asset of 2 GiB or more. SourceForge does not, so a home
image that outgrows GitHub can be carried there while the repository stays on
GitHub. Everything below is from SourceForge's own documentation, checked on
2026-12-10.

## What it accepts

- **One file up to 10 GB.** Their words: "Individual files larger than 10 GB will
  not replicate out to our mirrors and can not be downloaded."
- **Storage is not quota'd.** 5 GB is described as ideal, 20 to 30 GB as
  permissible, and they ask to be contacted before anything huge.
- **Methods:** the web File Manager, or SFTP, SCP and rsync to `frs.sourceforge.net`
  under `/home/frs/project/<project>/`. rsync is what they recommend above 100 MB,
  because it resumes.

## What has to exist first

1. A SourceForge account. The account username is also the SSH login.
2. A project, created under that account. The upload path is
   `/home/frs/project/<project>/`, so the project must exist before a file can go
   anywhere.
3. Permission: the account must be a project admin or hold the "release
   technician" permission.

## The key

SourceForge accepts ED25519, ECDSA, and the older RSA and DSA keys; ED25519 or
ECDSA are what they recommend. One set of keys serves every service on the
account, so the same key uploads files and pushes code.

```
ssh-keygen -t ed25519 -C "<sf-username> for sourceforge"
```

- The **public** key (`id_ed25519.pub`, one line) is posted at
  <https://sourceforge.net/auth/shell_services>, which needs a logged-in session.
  A public key is not a secret and can travel in a message.
- The **private** key never leaves the machine that uploads and never travels in a
  message. It is a persistent secret: it belongs in the vault, and the upload runs
  from a host that reads it from there.
- A passphrase-less key is acceptable for automation, and SourceForge says to use
  such a key only from the host doing the automated work, with a separate key for
  anything interactive.

## Uploading one ISO with resume

```
rsync -avP --partial --append-verify -e "ssh -i <private-key>" \
  antarlinuxos-home-3.25-x86_64.iso \
  <sf-username>@frs.sourceforge.net:/home/frs/project/<project>/
```

`-P` shows progress and keeps a partial file; `--append-verify` resumes a broken
transfer without re-sending what already arrived. Without resume, the same upload
is `scp -i <private-key> <iso> <sf-username>@frs.sourceforge.net:/home/frs/project/<project>/`.

## Checking it arrived intact

```
ssh -i <private-key> <sf-username>@frs.sourceforge.net \
  "sha256sum /home/frs/project/<project>/<file>.iso"
```

That number must equal the sha256 the build recorded for the image it booted.

## The download page

Nothing extra is needed. The project's Files tab is the download page: each file
has a direct download link, an info panel with its hashes, and a "Default download
for" setting that marks the recommended file for each OS. A release folder is
optional tidiness.

## Where the split stands

The parts under GitHub remain the fallback that works today: a home ISO at or over
2 GiB is split at 1900 MiB, with `SHA256SUMS-parts.txt` and a `REJOIN.txt` whose
line is `cat <name>.part-* > <name>`. If the image goes to SourceForge instead, the
single ISO is what is uploaded and the parts are not used.
