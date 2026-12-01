#!/bin/bash
# Replaces Vendor/mole with Mole's latest GitHub release when it is newer: bin/, lib/, mole and
# LICENSE from the tag, plus the Go binaries (checked against SHA256SUMS): arm64 as bin/*-go, Intel as
# bin/*-go-x86_64 (bundle.sh keeps the one, or both through lipo, that the build's architecture needs).
# Prints the new Mole version, or nothing when Vendor/mole is already current.
# Usage: scripts/update-mole.sh
set -euo pipefail

cd "$(dirname "$0")/.."
CURRENT="$(cat Vendor/mole/VERSION)"
# The same repository also releases "-windows" and "-linux" builds: only plain "V1.2.3" is macOS.
TAG="$(curl -fsSL "https://api.github.com/repos/tw93/Mole/releases?per_page=30" | python3 -c '
import json, re, sys
tags = [r["tag_name"] for r in json.load(sys.stdin)
        if not r["draft"] and not r["prerelease"] and re.fullmatch(r"[Vv]\d+\.\d+\.\d+", r["tag_name"])]
print(max(tags, key=lambda t: tuple(map(int, t[1:].split(".")))))')"
LATEST="${TAG#[Vv]}"

# Already current, or the release is older than what is vendored.
[[ "$LATEST" == "$CURRENT" || "$(printf '%s\n%s\n' "$CURRENT" "$LATEST" | sort -V | tail -1)" == "$CURRENT" ]] && exit 0

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
curl -fsSL "https://github.com/tw93/Mole/archive/refs/tags/$TAG.tar.gz" | tar xz -C "$WORK"
SRC="$(find "$WORK" -mindepth 1 -maxdepth 1 -type d | head -1)"
BASE="https://github.com/tw93/Mole/releases/download/$TAG"
for f in SHA256SUMS {analyze,status}-darwin-{arm64,amd64}; do curl -fsSL -o "$WORK/$f" "$BASE/$f"; done
(cd "$WORK" && grep -E ' (analyze|status)-darwin-(arm64|amd64)$' SHA256SUMS | shasum -a 256 -c - >&2)

NEW="$WORK/vendor"
mkdir -p "$NEW"
cp -R "$SRC/bin" "$SRC/lib" "$SRC/mole" "$SRC/LICENSE" "$NEW/"
install -m 755 "$WORK/analyze-darwin-arm64" "$NEW/bin/analyze-go"
install -m 755 "$WORK/status-darwin-arm64" "$NEW/bin/status-go"
install -m 755 "$WORK/analyze-darwin-amd64" "$NEW/bin/analyze-go-x86_64"
install -m 755 "$WORK/status-darwin-amd64" "$NEW/bin/status-go-x86_64"
echo "$LATEST" > "$NEW/VERSION"

rm -rf Vendor/mole
mv "$NEW" Vendor/mole
echo "$LATEST"
