#!/usr/bin/env bash
# Run on the OLD laptop before the wipe. Copies everything that must NOT go in this
# public repo (secrets, private Claude config and history) to the folder given in DEST.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"

export DEST="${DEST:?set DEST to the backup folder, e.g. DEST=/Volumes/<drive>/mac-backup}"
mkdir -p "$DEST"

cd ~
tar -czf "$DEST/private.tgz" \
  .secrets .ssh .npmrc \
  .claude/CLAUDE.md .claude/settings.json .claude/commands .claude/skills .claude/bin \
  .agents .config/herdr/config.toml .config/iterm2/cc-status .config/gh \
  "Library/Application Support/obs-studio/basic" "Library/Application Support/obs-studio/global.ini" \
  Library/Preferences/com.lwouis.alt-tab-macos.license.plist \
  adev/skills-lock.json adev/bash_profile.sh \
  adev/pros-cons.txt adev/docs \
  2> >(grep -v 'Removing leading' >&2) || true

echo "Wrote $DEST/private.tgz ($(du -h "$DEST/private.tgz" | cut -f1))"

# Claude history: Code transcripts + memory, prompt history, and the desktop app's
# Code-tab sidebar (titles, pins, groups). Quit the Claude app first for a clean copy.
tar -czf "$DEST/claude-history.tgz" \
  .claude/projects .claude/history.jsonl \
  "Library/Application Support/Claude/claude-code-sessions" \
  "Library/Application Support/Claude/claude_desktop_config.json" \
  2> >(grep -v 'Removing leading' >&2) || true

echo "Wrote $DEST/claude-history.tgz ($(du -h "$DEST/claude-history.tgz" | cut -f1))"
"$HERE/backup-downloads.sh"
echo "Now export Raycast settings by hand: Raycast > Settings > Advanced > Export -> $DEST/"
