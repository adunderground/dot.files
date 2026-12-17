#!/bin/bash
# Sets up a Mac from this repo. Safe to re-run: finished steps are skipped, a failed step
# doesn't stop the rest, and anything that failed is listed at the end.
#   --gamer   also install the apps in Brewfile.gamer (Steam, Discord, PhotoCraft, ArtCraft)
#   --work    work mode: blue, and also the apps in Brewfile.work once there is one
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
INK=46                                   # accent color: green; --work makes it blue
step() { printf '\n\033[1;38;5;%sm==> %s\033[0m\n' "$INK" "$*"; }
ok()   { printf '  \033[38;5;%sm✓ %s\033[0m\n' "$INK" "$*"; }
note() { printf '  \033[38;5;%sm%s\033[0m\n' "$INK" "$*"; }
fail() { printf '  \033[31m✗ %s\033[0m\n' "$*"; FAILED+=("$*"); }
die()  { printf '\033[31m%s\033[0m\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
once() { [ ! -e "$STATE/$1" ]; }         # true until `finished <name>` is called
finished() { touch "$STATE/$1"; }
ask()  { printf '  \033[1;38;5;%sm%s\033[0m' "$INK" "$1"; }
pause() { ask "Press Return when done (or s to come back to it next run): "; read -r REPLY; [ "$REPLY" != s ]; }
yes_no() { ask "$1 [y/N] "; read -r REPLY; [[ "$REPLY" == [yY]* ]]; }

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
google-chrome|Google Chrome
steam|Steam
discord|Discord
photocraft|PhotoCraft
artcraft|ArtCraft
APPS
  if HOMEBREW_BUNDLE_CASK_SKIP="${skip# }" brew bundle --file "$1"; then
    ok "$2"
  else
    while read -r line; do fail "$2: ${line#→ }"; done < <(
      HOMEBREW_BUNDLE_CASK_SKIP="${skip# }" brew bundle check --verbose --file "$1" 2>&1 | grep '^→')
  fi
}

# ---------- banners ----------
ink() { printf '\033[38;5;%sm' "$INK"; cat; printf '\033[0m'; }
title_art() {
  cat <<'ART'
  _      __    __                     ___   ___
 | | /| / /__ / /______  __ _  ___   / _ | / _ \
 | |/ |/ / -_) / __/ _ \/  ' \/ -_) / __ |/ // /
 |__/|__/\__/_/\__/\___/_/_/_/\__/ /_/ |_/____/

           Your new Mac setup is here
ART
}
title_art_narrow() {
  cat <<'ART'
  _      __    __
 | | /| / /__ / /______  __ _  ___
 | |/ |/ / -_) / __/ _ \/  ' \/ -_)
 |__/|__/\__/_/\__/\___/_/_/_/\__/
               ___   ___
              / _ | / _ \
             / __ |/ // /
            /_/ |_/____/

     Your new Mac setup is here
ART
}
gamer_art() {                            # drawn to sit in the middle of 48 columns
  echo
  while IFS='|' read -r a b c d e; do      # red, orange, yellow, cyan, pink
    printf '  \033[38;5;196m%s\033[38;5;208m%s\033[38;5;226m%s\033[38;5;51m%s\033[38;5;201m%s\n' "$a" "$b" "$c" "$d" "$e"
  done <<'ART'
 ▀▄▄▄▀   | ▄███▄   |  ▄█▄    | ▄███▄   | ▀▄▄▄▀   
▄█▀█▀█▄  |██▄█▄██  |▄█▀█▀█▄  |██▄█▄██  |▄█▀█▀█▄  
█▀█▀█▀█  |▄▀ ▀ ▀▄  |▄▀▄▀▄▀▄  |▄▀ ▀ ▀▄  |█▀█▀█▀█  
ART
  cat <<'ART'

     ____  ____    ___ ____ ___ _  ___ ____
    /___/ /___/   / _ `/ _ `/  ' \/ -_) __/
                  \_, /\_,_/_/_/_/\__/_/
                 /___/

          gamer mode. player one ready
ART
}

# welcome donuts|galaxy [art to show below]
# The title with two spinning donuts beside it (after a1k0n.net's donut.c) or a rotating
# galaxy above it, looping until you press Return. Sized to the window; a window too small
# for them just shows the title.
welcome() {
  local stop="$STATE/welcome-stop" size pid
  size="$(stty size 2>/dev/null)"          # "rows cols" of this window
  rm -f "$stop"
  trap 'kill $(jobs -p) 2>/dev/null; printf "\033[0m\033[?25h"' EXIT   # also on Ctrl-C
  TITLE="$(title_art)" NARROW="$(title_art_narrow)" BELOW="${2:-}" \
  awk -v show="$1" -v ink="$INK" -v stop="$stop" -v lines="${size% *}" -v width="${size#* }" '
  function min(a, b) { return a < b ? a : b }
  function max(a, b) { return a > b ? a : b }
  function repeat(n,   s) { s = ""; while (n-- > 0) s = s " "; return s }
  function measure(text,   i) {
    split("", title); nt = split(text, title, "\n"); tw = 0
    for (i = 1; i <= nt; i++) tw = max(tw, length(title[i]))
  }
  function donut(   e, g, n, m, i, j, f, d, h, c, l, D, t, x, y, b) {
    e = sin(A); g = cos(A); n = sin(B); m = cos(B); A += 0.08; B += 0.04
    for (j = 1; j <= n1; j++) {
      f = st[j]; d = ct[j]; h = ring * d + 2
      for (i = 1; i <= n2; i++) {
        c = sp[i]; l = cp[i]
        D = 1 / (c * h * e + ring * f * g + 5); t = c * h * g - ring * f * e
        x = int(cols / 2 + kx * D * (l * h * m - t * n)); y = int(rows / 2 + ky * D * (l * h * n + t * m))
        if (D > near[y, x]) {
          near[y, x] = D
          b = int(8 * ((f * e - c * d * g) * m - c * d * e - f * g - l * d * n))
          pix[y, x] = min(max(b, 0), 11) + 1
        }
      }
    }
  }
  function galaxy(   i, x, y, b) {
    A -= 0.02
    for (i = 1; i <= stars; i++) {
      x = int(cols / 2 * (1 + far[i] * cos(at[i] + A))); y = int(rows / 2 * (1 + far[i] * sin(at[i] + A)))
      b = 1 + int(11.9 * (1 - far[i]) * glow[i])
      if (b > pix[y, x]) pix[y, x] = b
    }
  }
  function cell(y, x,   p) {
    p = pix[y, x]
    return p ? "\033[38;5;" shade[p] "m" substr(chars, p, 1) : " "
  }
  BEGIN {
    nb = ENVIRON["BELOW"] == "" ? 0 : split(ENVIRON["BELOW"], below, "\n")
    nb += 2                                  # blank line + the prompt
    measure(ENVIRON["TITLE"]); srand()
    if (show == "donuts") {
      # a wide title leaves no room beside it in a normal window, so stack it if that fits
      if (width < tw + 45 && lines >= nb + 12) measure(ENVIRON["NARROW"])
      cols = min(20, min(int((width - tw - 5) / 2), 2 * (lines - nb - 2)))
      chars = ".,-~:;=!*#$@"; split("22 22 28 28 34 34 40 40 46 46 120 120", shade, " ")
    } else {
      cols = min(48, min(width - 4, 2 * (lines - nb - nt - 3)))
      chars = ".`:;^!+*c0#@"; split("24 25 26 27 33 39 75 81 117 123 159 195", shade, " ")
    }
    cols -= cols % 2; rows = cols / 2; moving = cols >= 12
    if (!moving) cols = rows = 0
    ring = 0.4                               # thickness; the radius of the donut is 2
    kx = (cols / 2 - 0.5) / 0.58; ky = (rows / 2 - 0.5) / 0.58
    for (a = 0; a < 6.283; a += 0.25) { n1++; st[n1] = sin(a); ct[n1] = cos(a) }
    for (a = 0; a < 6.283; a += 0.05) { n2++; sp[n2] = sin(a); cp[n2] = cos(a) }
    stars = int(cols * rows * 0.7)
    for (i = 1; i <= stars; i++) {           # three arms, twisting as they go out
      far[i] = 0.99 * rand() ^ 0.8; glow[i] = 0.6 + 0.4 * rand()
      at[i] = int(rand() * 3) * 2.0944 + far[i] * 5 + (rand() - 0.5) * 0.75
    }
    side = show == "donuts" ? cols : 0
    above = show == "donuts" || !moving ? 0 : rows + 1
    height = above ? above + nt : max(rows, nt)
    top = above ? above : int((height - nt) / 2); dtop = above ? 0 : int((height - rows) / 2)
    edge = above ? max(0, int((cols - tw) / 2)) : 0    # galaxy wider than the title, or not
    inset = above ? max(0, int((tw - cols) / 2)) : 0

    middle = side + edge + 3 + tw / 2        # center everything in the window
    shift = max(0, int(width / 2 - middle)); middle += shift; margin = repeat(shift)

    on = "\033[38;5;" ink "m"; off = "\033[0m"
    printf "\n\033[?25l"
    for (frame = 0; frame < 20000; frame++) {
      split("", near); split("", pix)
      if (moving) { if (show == "donuts") donut(); else galaxy() }
      out = frame ? "\033[" (height + nb) "A" : ""
      for (y = 0; y < height; y++) {
        if (above && y < above) {
          line = ""
          for (x = 0; x < cols; x++) line = line cell(y, x)
          out = out margin "   " repeat(inset) line off "\n"; continue
        }
        left = right = ""
        for (x = 0; x < side; x++) {         # the right donut mirrors the left one
          p = cell(y - dtop, x); left = left p; right = p right
        }
        line = title[y - top + 1]
        out = out margin " " left on "  " repeat(edge) line repeat(tw - length(line)) "  " right off "\n"
      }
      if (!frame) {
        out = out on
        for (i = 1; i <= nb - 2; i++) out = out on repeat(int(middle - 23.5)) below[i] "\n"
        out = out on "\n" repeat(int(middle - 10.5)) "Press Return to start" off "\n"
      } else out = out "\033[" nb "B"
      printf "%s", out; fflush()
      if ((getline line < stop) >= 0) exit   # the file exists: Return was pressed
      system(moving ? "sleep 0.03" : "sleep 0.2")
    }
  }' &
  pid=$!
  read -rs
  : > "$stop"; wait "$pid"; rm -f "$stop"
  trap - EXIT
  printf '\033[0m\033[?25h'
}

# ---------- options and checks ----------
GAMER=no
WORK=no
for arg in "$@"; do
  case "$arg" in
    --gamer) GAMER=yes ;;
    --work) WORK=yes; INK=39 ;;
    -h|--help) echo "usage: install.sh [--work] [--gamer]   (--gamer adds Steam, Discord, PhotoCraft and ArtCraft)"; exit 0 ;;
    *) die "Unknown option: $arg (usage: install.sh [--work] [--gamer])" ;;
  esac
done
[ "$(uname -s)-$(uname -m)" = Darwin-arm64 ] || die "This script is for Apple silicon Macs."
[ "$(id -u)" -ne 0 ] || die "Run this as yourself, not with sudo."
[ -t 0 ] || die "Run this in a terminal; it needs to ask you a few things."
mkdir -p "$STATE" "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH" HOMEBREW_NO_ASK=1 HOMEBREW_NO_ENV_HINTS=1

show=donuts; art=""
[ "$WORK" = no ] || show=galaxy
[ "$GAMER" = no ] || art="$(gamer_art)"
if [ -t 1 ]; then welcome "$show" "$art"; else title_art; fi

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
  ask "Folder (Return to skip): "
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
[ "$WORK" = no ] || [ ! -f "$REPO/Brewfile.work" ] || brewfile "$REPO/Brewfile.work" "Brewfile.work"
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
has_playwright_mcp() { jq -e .mcpServers.playwright "$HOME/.claude.json" >/dev/null 2>&1; }
has_playwright_mcp || try "Playwright MCP for Claude Code" \
  claude mcp add --scope user playwright -- npx -y @playwright/mcp@latest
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
# Asks macOS which app opens https links
chrome_is_default() {
  osascript -l JavaScript -e 'ObjC.import("AppKit"); $.NSWorkspace.sharedWorkspace.URLForApplicationToOpenURL($.NSURL.URLWithString("https://example.com")).path.js' 2>/dev/null |
    grep -q '/Google Chrome\.app$'
}
if [ -d "$APPDIR/Google Chrome.app" ] && ! chrome_is_default; then
  step "Your turn: default browser"
  open -a "Google Chrome" --args --make-default-browser
  note "Choose \"Use Chrome\" when macOS asks."
  note "No question? System Settings > Desktop & Dock > Default web browser > Google Chrome."
  pause
fi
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
# Raycast can't install store extensions from the command line: open each missing one's store page
raycast_has() {  # <author/name>: is it installed?
  grep -qslE "\"name\": *\"${1#*/}\"" "$HOME"/.config/raycast/extensions/*/package.json 2>/dev/null
}
if [ -d "$APPDIR/Raycast.app" ]; then
  missing=()
  while read -r ext; do
    [ -n "$ext" ] && ! raycast_has "$ext" && missing+=("$ext")
  done < "$REPO/raycast/extensions.txt"
  if [ ${#missing[@]} -gt 0 ]; then
    step "Your turn: Raycast extensions (${#missing[@]})"
    for ext in "${missing[@]}"; do
      open "raycast://extensions/$ext"
      note "Click Install on $ext in Raycast."
      if pause && raycast_has "$ext"; then ok "Raycast extension $ext"; else fail "Raycast extension $ext"; fi
    done
  fi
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
try "GitHub CLI, signed in" fresh "gh auth status"
try "Playwright MCP" has_playwright_mcp
try "Google Chrome is the default browser" chrome_is_default
for app in Itsycal Spotify Obsidian; do try "$app" test -d "$APPDIR/$app.app"; done
if [ "$GAMER" = yes ]; then
  for app in Steam Discord PhotoCraft ArtCraft; do try "$app" test -d "$APPDIR/$app.app"; done
fi

if [ ${#FAILED[@]} -eq 0 ]; then
  echo
  if have cowsay; then cowsay "Moo-ving in complete. Welcome home." | ink; fi
  step "All done. Open a new terminal window to use the new shell."
else
  step "Finished, but these need attention:"
  printf '%s\n' "${FAILED[@]}" | sort -u | while read -r f; do note "- $f"; done
  note "Run $REPO/install.sh${*:+ $*} again to retry; finished steps are skipped."
  exit 1
fi
