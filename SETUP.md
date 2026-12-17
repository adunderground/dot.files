# Mac setup

One command sets up a new Mac. It asks for what it needs at the start, installs everything,
then walks you through the few clicks macOS won't let a script make.

## Quick start

On the new Mac, sign in to github.com in Safari, open this page, and paste this into Terminal:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" && eval "$(/opt/homebrew/bin/brew shellenv)" && brew install gh && gh auth login --hostname github.com --git-protocol https --web && gh repo clone adunderground/dot.files ~/adev/dot.files && ~/adev/dot.files/install.sh
```

That installs Homebrew and the GitHub CLI, signs you in (so it also works while this repo is
private), downloads the repo and starts `install.sh`.

**Gaming too?** Add ` --gamer` to the end of that command to also get Steam, Discord, PhotoCraft and ArtCraft. On a
Mac that's already set up, run `~/adev/dot.files/install.sh --gamer`.

**Something failed?** The end of the run lists it. Fix it if needed and run
`~/adev/dot.files/install.sh` again: finished steps are skipped.

## What it does

| Part | What happens |
|---|---|
| Asks first | Mac password, GitHub sign-in, backup folder (optional), whether to clone personal repos, whether to install Telegram |
| Runs on its own | everything in the `Brewfile`, Claude desktop, shell files, Node.js, command-line agents, app and macOS settings, VS Code extensions |
| Your turn | default browser, app permissions, Raycast import and missing extensions, Claude history |
| Checks | the required software below |

App settings, macOS settings and the "your turn" steps happen once, so a re-run never undoes
your later changes. To redo one, delete its file in `~/.local/state/dot.files/`. A shell or
editor file that gets replaced is kept in `replaced/` in that same folder.

## Required software (core)

Everything in the `Brewfile` gets installed; the run only counts as done when these work:

| Software | Installed by |
|---|---|
| Node.js 22 | `fnm`, not `brew "node"`, so versions can switch per project |
| Python 3 | `Brewfile` |
| Itsycal | `Brewfile` |
| Spotify | `Brewfile` |
| Obsidian | `Brewfile` (the vault is the `AD_obsidian` repo) |
| Claude Code | `npm` |
| GitHub CLI (`gh`), signed in | Quick start command |
| Playwright MCP for Claude Code | `claude mcp add`, for all projects; it drives Google Chrome (`Brewfile`) |
| Google Chrome, as the default browser | `Brewfile`; macOS asks you to confirm the default |

Optional: Telegram. The installer asks once (y/n) and remembers a no; to be asked again, delete
`~/.local/state/dot.files/telegram`.

## Flags

| Flag | Adds | App list |
|---|---|---|
| `--gamer` | Steam, Discord, PhotoCraft (photo editor), ArtCraft (AI images and video) | `Brewfile.gamer` |
| `--work` | work look (blue, galaxy); no extra apps yet | `Brewfile.work`, used once it exists |

## Before wiping the old Mac

1. Quit the Claude desktop app, then from Terminal:
   `DEST=<backup folder> ./backup.sh` → writes `{private,claude-history}.tgz` and `Downloads/` there.
2. Raycast → Settings → Advanced → **Export** → save into the same folder.
3. `./export-settings.sh` → refreshes app settings in this repo; review `git diff`,
   then commit and push.
4. Confirm both `.tgz` files are in the backup folder, and fully uploaded if it's a cloud one.

Unpushed branches and stashes are not backed up.

## Where settings come from

| App | What comes back | Source |
|---|---|---|
| iTerm2 | profile, Anonymous Pro 16, colors, window size, keys | `macos/prefs` |
| Rectangle | all shortcuts, launch at login | `macos/prefs` |
| Stats | enabled modules, widgets, menu-bar order | `macos/prefs` |
| Itsycal | icon style, week start, agenda days | `macos/prefs` |
| AltTab, Hidden Bar | shortcuts, appearance | `macos/prefs` (AltTab license: `private.tgz`) |
| macOS | Dock, Finder, hot corner, screenshots, clock | `macos/system.sh` |
| VS Code, Cursor | settings; extensions for VS Code | `editors/` |
| OBS, gh, ssh, `~/.secrets`, Claude config | scenes, config, keys | `private.tgz` |
| Raycast | everything; store extensions also from `raycast/extensions.txt` | `.rayconfig` in the backup folder |

Sign in again to get these back: Chrome, Firefox, Slack, Spotify, Postman. Signal has to be
re-linked from the phone. Dock apps have to be re-added, and the iTerm AI API key re-entered.

## Good to know

- **iTerm2 settings:** iTerm2 rewrites them when it quits, so run `install.sh` from Terminal.
- **Claude history** is tied to the folder path (`/Users/<name>/adev/...`). It only works if
  the username matches the old Mac and the repos are back under `~/adev`. If the sidebar doesn't
  come back, the transcripts are still in `~/.claude/projects`.
- **Claude plugins** re-download the first time `claude` starts with the restored settings.
- **Skills** from `~/adev/skills-lock.json`: from `~/adev`, run `npx skills experimental_install`.
- **Cursor** installs as "Grok Build.app"; Homebrew renamed it.

## If an agent is helping

Run `install.sh` in a terminal the user can type in, and start from its list of failures. Never
type passwords or tokens for them. Never commit secrets or private config (`~/.claude/*`,
skills, memory), even while the repo is private. Use `gh` for git and GitHub wherever it covers the job.
