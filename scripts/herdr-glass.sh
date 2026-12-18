#!/bin/sh
# Install Herdr Glass (github.com/noah4520/herdr-glass), the gallery layout Konsole Glass builds on,
# at the commit that was reviewed (no network access, runs only git and file copies). Bump REV after
# reading a newer version's files.
set -eu
REV=ec845db
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
git clone -q https://github.com/noah4520/herdr-glass "$dir/src" && git -C "$dir/src" checkout -q "$REV"
sh "$dir/src/scripts/install.sh" "${1:-}"
