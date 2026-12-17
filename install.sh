#!/bin/bash
# Sets up a Mac from this repo. Safe to re-run: finished steps are skipped, a failed step
# doesn't stop the rest, and anything that failed is listed at the end.
#   --gamer   also install the apps in Brewfile.gamer (Steam, Discord)
# Must work in macOS's own bash 3.2. First run on a new Mac: see "Quick start" in SETUP.md.
set -uo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
STATE="$HOME/.local/state/dot.files"     # one file per one-time step; delete a file to redo that step
SAVED="$STATE/replaced/$(date +%Y%m%d-%H%M%S)"
BASH5=/opt/homebrew/bin/bash
APPDIR="${APPDIR:-/Applications}"
SUPPORT="$HOME/Library/Application Support"
NODE_VERSION=22
FAILED=()

# ---------- helpers ----------
step() { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
note() { printf '  %s\n' "$*"; }
fail() { printf '  \033[31m✗ %s\033[0m\n' "$*"; FAILED+=("$*"); }
die()  { printf '\033[31m%s\033[0m\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
once() { [ ! -e "$STATE/$1" ]; }         # true until `finished <name>` is called
finished() { touch "$STATE/$1"; }
pause() { printf '  \033[1mPress Return when done (or s to come back to it next run): \033[0m'; read -r REPLY; [ "$REPLY" != s ]; }
yes_no() { printf '  \033[1m%s [y/N] \033[0m' "$1"; read -r REPLY; [[ "$REPLY" == [yY]* ]]; }

# try "what it is" command args...
try() {
  local what=$1; shift
  if "$@"; then ok "$what"; else fail "$what"; return 1; fi
}

# put <file> <destination>: copy, keeping whatever was there before
put() {
  cmp -s "$1" "$2" && return 0
  if [ -e "$2" ]; then
    mkdir -p "$SAVED" && cp -p "$2" "$SAVED/" && note "kept your old $(basename "$2") in $SAVED" || return 1
  fi
  mkdir -p "$(dirname "$2")" && cp "$1" "$2"
}

# brewfile <file> <what it is>: install it, reporting each thing that didn't make it
brewfile() {
  local skip="" line cask app
  # Homebrew refuses to install over an app you installed by hand, so leave those alone
  while IFS='|' read -r cask app; do
    [ -d "$APPDIR/$app.app" ] && ! brew list --cask "$cask" >/dev/null 2>&1 && skip="$skip $cask"
  done <<'APPS'
github|GitHub Desktop
steam|Steam
discord|Discord
APPS
  if HOMEBREW_BUNDLE_CASK_SKIP="${skip# }" brew bundle --file "$1"; then
    ok "$2"
  else
    while read -r line; do fail "$2: ${line#→ }"; done < <(
      HOMEBREW_BUNDLE_CASK_SKIP="${skip# }" brew bundle check --verbose --file "$1" 2>&1 | grep '^→')
  fi
}

# ---------- banners ----------
# gradient <256-color>...: print stdin, one color per line
gradient() {
  local line
  while IFS= read -r line; do
    printf '\033[38;5;%sm%s\033[0m\n' "$1" "$line"
    [ $# -eq 1 ] || shift
  done
}
banner() {
  echo
  gradient 51 45 39 99 165 201 <<'ART'
  ██████╗  ██████╗ ████████╗███████╗██╗██╗     ███████╗███████╗
  ██╔══██╗██╔═══██╗╚══██╔══╝██╔════╝██║██║     ██╔════╝██╔════╝
  ██║  ██║██║   ██║   ██║   █████╗  ██║██║     █████╗  ███████╗
  ██║  ██║██║   ██║   ██║   ██╔══╝  ██║██║     ██╔══╝  ╚════██║
  ██████╔╝╚██████╔╝   ██║██╗██║     ██║███████╗███████╗███████║
  ╚═════╝  ╚═════╝    ╚═╝╚═╝╚═╝     ╚═╝╚══════╝╚══════╝╚══════╝
ART
  printf '     \033[2mfresh mac in  ·  your mac out  ·  grab a coffee\033[0m\n'
}
gamer_banner() {
  echo
  gradient 46 46 47 48 49 50 51 51 <<'ART'
     ▀▄   ▄▀      ▄▄▄████▄▄▄       ▄██▄       ▀▄   ▄▀
    ▄█▀███▀█▄    ███▀▀██▀▀███    ▄█▀██▀█▄    ▄█▀███▀█▄
   █▀███████▀█   ▀▀███▀▀███▀▀    ▀█▀██▀█▀   █▀███████▀█
   ▀ ▀▄▄ ▄▄▀ ▀    ▀█▄ ▀▀ ▄█▀     ▀▄    ▄▀   ▀ ▀▄▄ ▄▄▀ ▀
ART
  echo
  gradient 226 220 214 208 202 196 <<'ART'
    ██████╗  █████╗ ███╗   ███╗███████╗██████╗
   ██╔════╝ ██╔══██╗████╗ ████║██╔════╝██╔══██╗
   ██║  ███╗███████║██╔████╔██║█████╗  ██████╔╝
   ██║   ██║██╔══██║██║╚██╔╝██║██╔══╝  ██╔══██╗
   ╚██████╔╝██║  ██║██║ ╚═╝ ██║███████╗██║  ██║
    ╚═════╝ ╚═╝  ╚═╝╚═╝     ╚═╝╚══════╝╚═╝  ╚═╝
ART
  printf '          \033[2mplayer one ready  ·  insert coin\033[0m\n'
}

# ---------- options and checks ----------
# Later: --work, adding its own Brewfile.work the same way.
GAMER=no
for arg in "$@"; do
  case "$arg" in
    --gamer) GAMER=yes ;;
    -h|--help) echo "usage: install.sh [--gamer]   (--gamer adds Steam and Discord)"; exit 0 ;;
    *) die "Unknown option: $arg (usage: install.sh [--gamer])" ;;
  esac
done
[ "$(uname -s)-$(uname -m)" = Darwin-arm64 ] || die "This script is for Apple silicon Macs."
[ "$(id -u)" -ne 0 ] || die "Run this as yourself, not with sudo."
[ -t 0 ] || die "Run this in a terminal; it needs to ask you a few things."
mkdir -p "$STATE" "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH" HOMEBREW_NO_ASK=1 HOMEBREW_NO_ENV_HINTS=1

banner
[ "$GAMER" = no ] || gamer_banner

# ---------- everything that needs you comes first ----------
step "Homebrew"
have brew || [ ! -x /opt/homebrew/bin/brew ] || eval "$(/opt/homebrew/bin/brew shellenv)"
if ! have brew; then
  note "The Homebrew installer will ask for your Mac password."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  [ -x /opt/homebrew/bin/brew ] || die "Homebrew didn't install. Fix that, then run this again."
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi
ok "Homebrew"

step "Git + GitHub"
# Merge settings one by one so nothing already in ~/.gitconfig is lost
merge_gitconfig() {
  local key value
  while IFS='=' read -r key value; do
    git config --global "$key" "$value" || return 1
  done < <(git config -f "$REPO/home/.gitconfig" --list)
}
try "git settings" merge_gitconfig
have gh || brew install gh
gh auth status >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web
if gh auth status >/dev/null 2>&1; then
  try "GitHub login" gh auth setup-git
else
  fail "GitHub login (run: gh auth login)"
fi

step "Shell"
have "$BASH5" || brew install bash
set_login_shell() {
  [ -x "$BASH5" ] || return 1
  if ! grep -qx "$BASH5" /etc/shells; then
    note "Adding Homebrew bash to the allowed shells needs your Mac password."
    echo "$BASH5" | sudo tee -a /etc/shells >/dev/null || return 1
  fi
  [ "$(dscl . -read "/Users/$(id -un)" UserShell | awk '{print $2}')" = "$BASH5" ] || chsh -s "$BASH5"
}
try "Homebrew bash is the default shell" set_login_shell

BACKUP=""
CLONE=no
if once backup; then
  step "Backup"
  note "If you ran backup.sh on your old Mac, where is that folder? You can drag it in here."
  note "It overwrites the current versions of the files in it (Claude settings, ssh, secrets)."
  printf '  \033[1mFolder (Return to skip): \033[0m'
  read BACKUP                              # no -r: that's what unescapes a dragged-in path
  BACKUP="${BACKUP/#\~/$HOME}"
  if [ -z "$BACKUP" ]; then finished backup
  elif [ ! -f "$BACKUP/private.tgz" ]; then fail "Backup: no private.tgz in $BACKUP"; BACKUP=""; fi
fi
if once repos; then
  step "Personal repos"
  if yes_no "Clone AD_obsidian, ti2026 and i-have-adhd into ~/adev?"; then CLONE=yes; else finished repos; fi
fi

TELEGRAM=no
if once telegram && [ ! -d "$APPDIR/Telegram Desktop.app" ] && [ ! -d "$APPDIR/Telegram.app" ]; then
  step "Optional apps"
  if yes_no "Install Telegram?"; then TELEGRAM=yes; else finished telegram; fi
fi

# ---------- unattended from here ----------
step "Apps and tools (the long part; nothing to type until it says so)"
brew trust oven-sh/bun >/dev/null 2>&1   # older Homebrew has no `trust` and doesn't need it
brewfile "$REPO/Brewfile" "Brewfile"
[ "$GAMER" = no ] || brewfile "$REPO/Brewfile.gamer" "Brewfile.gamer"
[ "$TELEGRAM" = no ] || try "Telegram" brew install --cask telegram-desktop
[ -d "$APPDIR/Claude.app" ] || try "Claude desktop" brew install --cask claude

step "Shell files"
try ".bash_profile" put "$REPO/home/.bash_profile" "$HOME/.bash_profile"
try ".profile" put "$REPO/home/.profile" "$HOME/.profile"
try "personal scripts" cp "$REPO"/bin/* "$HOME/.local/bin/"

step "Node.js, Python tools and command-line agents"
install_node() {
  eval "$(fnm env --shell bash)" || return 1
  fnm list | grep -q "v$NODE_VERSION\." || fnm install "$NODE_VERSION" || return 1
  fnm default "$NODE_VERSION" && fnm use "$NODE_VERSION" >/dev/null
}
from_web() { curl -fsSL "$1" | "$2"; }
try "Node.js $NODE_VERSION" install_node
[ -f "$HOME/.local/bin/env" ] || try "uv" from_web https://astral.sh/uv/install.sh sh
have claude || try "Claude Code" npm install -g @anthropic-ai/claude-code
have playwright-cli || try "Playwright CLI" npm install -g @playwright/cli
# Python 3.12: yara-python has no wheel for the newest Python
have skillspector || try "skillspector" uv tool install --python 3.12 git+https://github.com/NVIDIA/skillspector.git
have cursor-agent || try "Cursor CLI" from_web https://cursor.com/install bash

if [ -n "$BACKUP" ]; then
  step "Backup"
  restore_private() {
    tar -xzf "$BACKUP/private.tgz" -C "$HOME" || return 1
    [ ! -f "$HOME/.secrets" ] || chmod 600 "$HOME/.secrets"
    [ ! -d "$HOME/.ssh" ] || chmod 700 "$HOME/.ssh"
    [ ! -f "$HOME/.ssh/id_rsa" ] || chmod 600 "$HOME/.ssh/id_rsa"
  }
  try "private files" restore_private && finished backup
fi

step "App settings"
# Each is imported once, so a re-run never undoes changes you made since.
import_prefs() {  # <settings id> <process name>
  if [ "$2" = iTerm2 ] && pgrep -x iTerm2 >/dev/null; then
    note "iTerm2 overwrites its settings when it quits: quit it and run this from Terminal."; return 1
  fi
  killall "$2" 2>/dev/null
  sed "s#/Users/ad<#$HOME<#" "$REPO/macos/prefs/$1.plist" | defaults import "$1" - && finished "prefs-$1"
}
while IFS='|' read -r id process; do
  if once "prefs-$id"; then try "$process settings" import_prefs "$id" "$process"; fi
done <<'APPS'
com.knollsoft.Rectangle|Rectangle
eu.exelban.Stats|Stats
com.mowglii.ItsycalApp|Itsycal
com.lwouis.alt-tab-macos|AltTab
com.dwarvesv.minimalbar|Hidden Bar
com.googlecode.iterm2|iTerm2
APPS
if once macos; then try "Dock, Finder and other macOS settings" "$REPO/macos/system.sh" && finished macos; fi
if once editors; then
  try "VS Code settings" put "$REPO/editors/Code/settings.json" "$SUPPORT/Code/User/settings.json" &&
  try "Cursor settings" put "$REPO/editors/Cursor/settings.json" "$SUPPORT/Cursor/User/settings.json" &&
  finished editors
fi
if have code; then
  installed="$(code --list-extensions 2>/dev/null)"
  while read -r ext; do
    grep -qix "$ext" <<<"$installed" || try "VS Code extension $ext" code --install-extension "$ext" </dev/null
  done < "$REPO/editors/Code/extensions.txt"
fi

if [ "$CLONE" = yes ]; then
  step "Personal repos"
  cloned=yes
  for r in adunderground/AD_obsidian adunderground/ti2026 ayghri/i-have-adhd; do
    dir="$HOME/adev/$(basename "$r")"
    [ -d "$dir" ] || try "$r" gh repo clone "$r" "$dir" || cloned=no
  done
  [ "$cloned" = no ] || finished repos
fi

# ---------- things only you can click ----------
if once permissions; then
  step "Your turn: app permissions"
  for app in Rectangle Raycast AltTab Stats Itsycal "Hidden Bar"; do open -a "$app" 2>/dev/null; done
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
  note "Turn on Rectangle, Raycast, AltTab and Stats under Accessibility."
  note "Then, under Screen & System Audio Recording, turn on AltTab."
  if pause; then finished permissions; fi
fi
if once raycast; then
  step "Your turn: Raycast settings"
  note "Raycast > Settings > Advanced > Import, and pick your .rayconfig file."
  note "No .rayconfig? Just press Return."
  if pause; then finished raycast; fi
fi
if [ -n "$BACKUP" ] && [ -f "$BACKUP/claude-history.tgz" ]; then
  step "Your turn: Claude history"
  note "Open Claude, sign in, quit it (Cmd-Q), then run this in Terminal:"
  note "tar -xzf $(printf %q "$BACKUP/claude-history.tgz") -C ~"
  note "It only works if your username is the same as on the old Mac."
  pause
fi

# ---------- check ----------
step "Checking the required software"
fresh() { "$BASH5" -lic "$1" >/dev/null 2>&1 </dev/null; }   # what a new terminal window sees
try "Node.js $NODE_VERSION" fresh "node -v | grep -q '^v$NODE_VERSION\.'"
try "Python 3" fresh "python3 --version"
try "Claude Code" fresh "claude --version"
for app in Itsycal Spotify Obsidian; do try "$app" test -d "$APPDIR/$app.app"; done
if [ "$GAMER" = yes ]; then
  for app in Steam Discord; do try "$app" test -d "$APPDIR/$app.app"; done
fi

if [ ${#FAILED[@]} -eq 0 ]; then
  echo
  if have cowsay; then cowsay "Moo-ving in complete. Welcome home."; fi
  step "All done. Open a new terminal window to use the new shell."
else
  step "Finished, but these need attention:"
  printf '%s\n' "${FAILED[@]}" | sort -u | while read -r f; do note "- $f"; done
  note "Run $REPO/install.sh${*:+ $*} again to retry; finished steps are skipped."
  exit 1
fi
