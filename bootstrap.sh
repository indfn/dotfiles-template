#!/usr/bin/env bash
# Fresh machine: install tools, then link every package into $HOME.
set -euo pipefail
cd "$(dirname "$0")"
list() { sed -n "s/^$1: //p" packages.txt; }
sudo apt-get install -y $(list apt)
command -v mise >/dev/null || curl -fsSL https://mise.run | sh  # node etc. come from mise (~/.config/mise)
export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:$PATH"
mise install
for b in node npm npx; do ln -sfn ~/.local/share/mise/shims/$b ~/.local/bin/$b; done  # hooks and GUI apps run /bin/sh without mise on PATH
npm i -g $(list npm)
for p in $(list uv); do uv tool install "$p"; done
for p in $(list go); do go install "$p"; done
if [ ! -x ~/.local/bin/nvim ]; then # apt's Neovim lags; use the latest release tarball (gh checks the asset digest)
  t=$(mktemp -d); gh release download -R neovim/neovim -p nvim-linux-x86_64.tar.gz -D "$t"
  mkdir -p ~/.local/opt && tar xzf "$t/nvim-linux-x86_64.tar.gz" -C ~/.local/opt && ln -sf ~/.local/opt/nvim-linux-x86_64/bin/nvim ~/.local/bin/nvim
  N=~/.local/opt/nvim-linux-x86_64; mkdir -p ~/.local/share/applications ~/.local/share/icons/hicolor/128x128/apps
  cp $N/share/icons/hicolor/128x128/apps/nvim.png ~/.local/share/icons/hicolor/128x128/apps/
  sed "s#^\(Try\)\?Exec=nvim#\1Exec=$HOME/.local/bin/nvim#" $N/share/applications/nvim.desktop > ~/.local/share/applications/nvim.desktop
  for m in text/plain text/markdown application/json application/x-shellscript text/x-python application/x-yaml; do xdg-mime default nvim.desktop $m; done
fi
if [ ! -x ~/.local/opt/google-cloud-sdk/bin/gcloud ]; then # for gcx (gcp/README.md); then: gcloud auth login
  mkdir -p ~/.local/opt && curl -fsSL https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-linux-x86_64.tar.gz | tar xz -C ~/.local/opt
  ln -sf ~/.local/opt/google-cloud-sdk/bin/gcloud ~/.local/bin/gcloud
fi
command -v hc >/dev/null || curl -fsSL https://releases.herdr.dev/app/install.sh | sh  # Herdr app + herdr-core (checksum-verified, user-level)
[ -d "hosts/$(hostname)" ] || cp -r hosts/example "hosts/$(hostname)"  # a new machine starts from the example; edit it after
[ -e ~/.config/herdr-app/layouts/herdr-glass.json ] || { mkdir -p ~/.config/herdr-app && scripts/herdr-glass.sh; }  # base of the Konsole Glass layout
scripts/konsole-glass.sh
ln -sfn "$PWD/hosts/$(hostname)" ~/.config/host  # per-machine env/bashrc/claude.md (hosts/<hostname>)
stow -t ~ $(list stow)
scripts/link-skills.sh
echo "now create ~/.secrets.env (chmod 600), then run: doctor"
