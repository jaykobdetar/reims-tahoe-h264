#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later OR LGPL-3.0-or-later
# Run in the trial guest, from the repository root. Uses only synthetic input.
set -eu
umask 077
cd "$(dirname "$0")/.."
bundle=/Library/GPUBundles/reims-graphics.bundle
codesign --verify --strict "$bundle"
cmp "$bundle/Contents/MacOS/reims-graphics" out/products/reims-graphics.bundle/Contents/MacOS/reims-graphics
bin=out/products/devicecheck
unset RGFX_CONFERENCE_TRIAL
mkdir out/samples
RGFX_CONFERENCE_TRIAL=0 "$bin" 0 out/samples/before.264 2
"$bin" 7 out/samples/nv12.264 2
"$bin" 7 out/samples/bgra.264 1
"$bin" 2 out/samples/ordinary.264 2
RGFX_CONFERENCE_TRIAL=0 "$bin" 0 out/samples/after.264 2
echo "Client checks passed. Independently decode out/samples with tools/verify.py."
