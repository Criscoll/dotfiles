# darktable: facts for the LAPTOP (temporary handoff file)

This file is tracked only so the laptop can receive the machine-specific facts that used to live in SKILL.md. On the laptop, run once, from the dotfiles repo root:

```bash
cd ~/Repos/dotfiles/stow-managed/.claude/skills/darktable
cp local.handoff-laptop.md local.md          # local.md is gitignored
git rm local.handoff-laptop.md && git commit -m "Remove darktable laptop handoff file"
```

Then re-verify every line below on the laptop and trim it. Values are **snapshots from 2026-11-15/16, the old skill text**, not live state. Re-read them with the commands in SKILL.md. Delete this section after the copy.

## Install
- darktable is an AppImage: `~/Applications/Darktable-<ver>-x86_64.AppImage` (5.6.2 when last used). A 0-byte file means a truncated download; FUSE (`libfuse.so.2`) must be present.
- Config and library: `~/.config/darktable/` (`library.db`, `darktablerc`). Thumbnail cache: `~/.cache/darktable/`.
- `darktable-generate-cache` is only available after `--appimage-extract` (see SKILL.md); re-extract after an upgrade.
- Archive drive: `/media/cristian/EXTERNAL1TB/Media/01_PHOTOGRAPHY` (exFAT).

## Hardware character
- About 7 GB RAM total with an integrated GPU borrowing from it; around 4 GB available is a healthy minimum for editing. Firefox and the elementary AppCenter background process (`io.elementary.appcenter -s`, safe to `pkill -f io.elementary.appcenter` with the user's say-so) were the usual RAM hogs.
- NVMe was nearly full, too small to hold the photos: keep library, cache and XMP-writing local, originals on the external drive, and use a small local working set for edits (SKILL.md section 6). Never "copy locally" to the NVMe without checking `df -h /`.
- OpenCL gave little on the iGPU; treat as optional.
- RAWs should not be edited off a USB HDD or the camera card.

## Library on the laptop
- Library at `~/.config/darktable/library.db`, about 2 MB when last measured. Back it up to the external drive; darktable's snapshots beside it are not a backup.
- Film rolls last known: roll 1-2 = NZ 2025 on the NVMe (`~/Media/Photos/new_zealand_2025`, including the film scan roll), roll 4 = `Photos/2025/2025-06-28` (12 X100VI test files from the import-pattern test, kept as real archive copies). Re-read `film_rolls` before relying on this.
- The older library holds roughly 11.9k `.xmp` files from the former `write_sidecar_files=on import` setting; leave them alone.
- The import dialog on the laptop was set to the capture-date patterns with base `Photos/$(EXIF.YEAR)`. The 2026-11-15 pattern test passed there (`$(EXIF.*)` works in the base directory, zero-padded).

## Settings on the laptop
- `write_sidecar_files` was changed from `on import` to `after edit` on 2026-11-15, after it put over a thousand XMPs on the X100VI card.
- JPEG quality 95, `cache_disk_backend=TRUE`.
- Check `rg '^session/' ~/.config/darktable/darktablerc` before any import.

## The X100VI card
- Label, mount path and contents vary; read them live (`findmnt`, `df -h`, `ls DCIM`). The card is exFAT and normally has `.Trash-1000`, `.Spotlight-V100`, `.Trashes`, `FFDB`, `UPD` clutter.
- Check free space on the drive against the card's used size before every offload; chunked import is the fallback.

## Tooling on the laptop
- `exiftool` and `ffprobe` were installed on 2026-11-19 for the `_reorg` tools.
