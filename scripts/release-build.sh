#!/bin/bash
# Builds every release asset into build/release: Burrow-<arch>.dmg, Burrow-<arch>.zip and the
# signed appcast for arm64, x86_64 and universal (appcast.xml, appcast-x86_64.xml,
# appcast-universal.xml). Upload everything in build/release with the release.
# Usage: scripts/release-build.sh
set -euo pipefail

cd "$(dirname "$0")/.."
# Ad-hoc releases make macOS ask for every permission again after each update.
[[ "$(scripts/sign-identity.sh)" != - ]] || { echo "No \"Burrow Self-Signed\" certificate in any keychain" >&2; exit 1; }
rm -rf build/release
mkdir -p build/release
for arch in arm64 x86_64 universal; do
    echo "==> $arch"
    dir="build/release/$arch"
    scripts/bundle.sh "$arch" "$dir"
    ditto -c -k --keepParent "$dir/Burrow.app" "$dir/Burrow-$arch.zip"
    scripts/appcast.sh "$arch" "$dir"
    scripts/dmg.sh "$arch" "$dir"
    mv "$dir/Burrow-$arch.zip" "$dir/Burrow-$arch.dmg" "$dir"/appcast*.xml build/release/
done
ls build/release
