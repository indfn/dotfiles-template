#!/usr/bin/env bash
# Konsole Glass comes from GitHub (github.com/indfn/herdr-konsole-glass), not from dotfiles:
# clone or pull it, then link its files into the Herdr home, so a pull is the whole update.
# Herdr Glass (scripts/herdr-glass.sh) must be installed first. Restart Herdr to see changes.
set -euo pipefail
REPO="${KONSOLE_GLASS:-$HOME/Documents/Projects/herdr-konsole-glass}"
APP="${HERDR_APP_HOME:-$HOME/.config/herdr-app}"
if [ -d "$REPO/.git" ]; then git -C "$REPO" pull -q --rebase --autostash  # Herdr saves the layout into it
else git clone -q https://github.com/indfn/herdr-konsole-glass "$REPO"; fi

link() {  # link repo file $1 at the same path in the Herdr home; a real directory there is left alone
  local dst="$APP/$1"
  if [ -d "$dst" ] && [ ! -L "$dst" ]; then echo "skipped $1: $dst is a directory, not a link" >&2; return; fi
  mkdir -p "$(dirname "$dst")" && ln -sfn "$REPO/$1" "$dst"
}
cd "$REPO"
for f in layouts/* themes/* backgrounds/* mods/kg-*; do link "$f"; done
for m in herdr-glass-bg herdr-glass-spaces; do  # Konsole Glass's versions of Herdr Glass's mods
  [ -d "$APP/mods/$m" ] && [ -e "$REPO/mods/$m/main.js" ] && link "mods/$m/main.js"
done
for m in "$APP"/mods/kg-*; do [ -e "$m" ] || rm "$m"; done  # mods since removed from the repo
echo "Konsole Glass at $(git log -1 --format='%h %s' | cut -c1-70)"
