#!/usr/bin/env bash
# Warm image for gcx linux profiles (run as root by `gcx image linux` on plain Ubuntu 24.04).
# Toolchains only: no repos, no credentials.
set -euxo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -yq build-essential git zstd pigz unzip xz-utils curl jq python3 python3-venv \
  ca-certificates clang cmake ninja-build pkg-config libgtk-3-dev rsync
git config --system --add safe.directory '*'

# Node via mise (24 default, 20 and 22 for repos that pin them: `mise exec node@20 -- npm test`)
curl -fsSL https://mise.run | MISE_INSTALL_PATH=/usr/local/bin/mise sh
mkdir -p /opt/mise /etc/mise
printf '[tools]\nnode = "24"\n' > /etc/mise/config.toml
cat > /etc/profile.d/gcx.sh <<'EOF'
export MISE_DATA_DIR=/opt/mise MISE_GLOBAL_CONFIG_FILE=/etc/mise/config.toml MISE_YES=1
export PATH=/opt/mise/shims:/opt/flutter/bin:$PATH
export CI=1 NODE_OPTIONS=--max-old-space-size=8192
EOF
. /etc/profile.d/gcx.sh
mise install node@24 node@22 node@20
mise reshim

# Flutter (set FLUTTER to the version your repos pin, then rebake); owned by gcx so flutter can write its cache
FLUTTER=3.47.7
curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER}-stable.tar.xz" | tar -xJ -C /opt
chown -R gcx:gcx /opt/flutter /opt/mise
sudo -iu gcx bash -lc 'flutter --disable-analytics >/dev/null; dart --disable-analytics >/dev/null; flutter precache --linux --no-android --no-ios && flutter --version'

apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/*
echo IMAGE-OK
