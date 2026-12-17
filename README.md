# dot.files

Sets up a fresh Mac with one command. Start with **[SETUP.md](SETUP.md)**.

| Path | What |
|---|---|
| `SETUP.md` | the one command, and what it does |
| `install.sh` | installs and configures everything; safe to re-run |
| `backup.sh` | run before a wipe: secrets, private config, Claude history, Downloads → backup folder |
| `export-settings.sh` | refresh app settings in this repo from the current Mac |
| `backup-downloads.sh` | copy `~/Downloads` to the backup folder (also called by `backup.sh`) |
| `Brewfile` | CLI tools and apps (`brew bundle`) |
| `Brewfile.gamer` | extra apps for `install.sh --gamer`; `--work` is the work look |
| `home/` | `.bash_profile`, `.profile`, `.gitconfig` |
| `bin/` | personal scripts → `~/.local/bin` |
| `macos/` | app prefs (iTerm2, Rectangle, Stats, Itsycal, AltTab, Hidden Bar), `system.sh` |
| `editors/` | VS Code + Cursor settings and extension lists |
| `ad-professional-tone/` | professional writing-tone guide |

Secrets are never committed; `.bash_profile` sources `~/.secrets`.
