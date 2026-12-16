# dot.files

Mac setup for a fresh machine. Hand **[SETUP.md](SETUP.md)** to an agent.

| Path | What |
|---|---|
| `SETUP.md` | step-by-step rebuild guide (agent-readable) |
| `backup.sh` | run before a wipe: secrets, private config, Claude history, Downloads → backup folder |
| `export-settings.sh` | refresh app settings in this repo from the current Mac |
| `backup-downloads.sh` | copy `~/Downloads` to the backup folder (also called by `backup.sh`) |
| `Brewfile` | CLI tools and apps (`brew bundle`) |
| `home/` | `.bash_profile`, `.profile`, `.gitconfig` |
| `bin/` | personal scripts → `~/.local/bin` |
| `macos/` | app prefs (iTerm2, Rectangle, Stats, Itsycal, AltTab, Hidden Bar), LidRun rules, `system.sh` |
| `editors/` | VS Code + Cursor settings and extension lists |
| `ad-professional-tone/` | professional writing-tone guide |

Secrets are never committed; `.bash_profile` sources `~/.secrets`.
