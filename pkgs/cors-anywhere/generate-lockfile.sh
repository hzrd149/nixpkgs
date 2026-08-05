#!/usr/bin/env bash
set -euo pipefail

# Generate a package-lock.json for cors-anywhere.
# Run this from the repo root:
#   ./pkgs/cors-anywhere/generate-lockfile.sh
#
# Requires: nix (any version with nix-shell) or npm.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$(mktemp -d)"
trap 'rm -rf "$SRC_DIR"' EXIT

git archive --format=tar HEAD -- pkgs/cors-anywhere 2>/dev/null || true

# Fetch the source as nix would
nix-shell -p nodejs --run "
  cd '$SRC_DIR'
  curl -sL 'https://github.com/Rob--W/cors-anywhere/archive/refs/tags/0.4.4.tar.gz' | tar xz --strip-components=1
  npm install --package-lock-only --ignore-scripts
"

cp "$SRC_DIR/package-lock.json" "$SCRIPT_DIR/package-lock.json"
echo "Wrote $SCRIPT_DIR/package-lock.json"
echo ""
echo "Now update the npmDepsHash in pkgs/cors-anywhere/default.nix:"
echo "  1. Run: nix build .#cors-anywhere"
echo "  2. Copy the correct hash from the error message"
echo "  3. Replace lib.fakeSha256 in both src.hash and npmDepsHash"
