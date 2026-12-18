#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later OR LGPL-3.0-or-later
# Materialize a new build tree. An optional local clone avoids the download.
set -eu
umask 077
cd "$(dirname "$0")/.."
root=$PWD
case "$root" in *[[:space:]]*) echo "Use a checkout path without whitespace." >&2; exit 1;; esac
pin=$(cat UPSTREAM)
test "$pin" = 926083754f2818010fbcc32137a28ef0db3d1072
shasum -a 256 -c patches/SHA256SUMS
mkdir -p out
if test -e out/source; then echo 'out/source exists. Use a fresh checkout.' >&2; exit 1; fi
stage=$(mktemp -d "$root/out/prepare.XXXXXX")
if [ "$#" -eq 0 ]; then
    repo="$stage/upstream"
    git init -q "$repo"
    git -C "$repo" fetch --depth=1 https://github.com/steelbrain/reims-vgpu.git "$pin"
else
    repo=$1
fi
test "$(git -C "$repo" rev-parse --verify "$pin^{commit}")" = "$pin"
git -C "$repo" archive -o "$stage/inputs.tar" "$pin" guest/bundle guest/kext guest/graft guest/rgfxgate guest/prebuilt crates/reims-vgpu-graphics/include
mkdir "$stage/tree"
tar -xf "$stage/inputs.tar" -C "$stage/tree"
cd "$stage/tree"
# Prevent git apply from treating the containing patch repository as its root.
git init -q
for patch in "$root"/patches/0[123]-*.patch; do
    git apply --check --whitespace=error-all "$patch"
    git apply --whitespace=error-all "$patch"
done
cp "$root/tools/devicecheck.mm" .
cd "$root"
mv "$stage/tree" out/source
echo "Prepared $pin in out/source"
