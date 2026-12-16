#!/usr/bin/env bash
# Copy ~/Downloads to the backup folder in DEST as plain files (browsable, no unpacking). Safe to re-run:
# only new or changed files are copied, nothing in the backup is deleted.
set -euo pipefail

DEST="${DEST:?set DEST to the backup folder, e.g. DEST=/Volumes/<drive>/mac-backup}"
mkdir -p "$DEST/Downloads"

rsync -a --exclude .DS_Store ~/Downloads/ "$DEST/Downloads/"

echo "Copied ~/Downloads -> $DEST/Downloads ($(du -sh "$DEST/Downloads" | cut -f1), $(find "$DEST/Downloads" -type f | wc -l | tr -d ' ') files)"
