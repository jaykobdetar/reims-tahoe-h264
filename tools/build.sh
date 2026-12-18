#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later OR LGPL-3.0-or-later
# Build only. No installation, privileged commands or boot changes.
set -eu
umask 077
export LC_ALL=C COPYFILE_DISABLE=1
cd "$(dirname "$0")/.."
root=$PWD
test "$(uname -s)" = Darwin && test "$(uname -m)" = x86_64 || { echo "Use Intel macOS" >&2; exit 1; }
test ! -e out/products || { echo "Use a clean build directory" >&2; exit 1; }
cd out/source/guest/bundle
sdk=$(xcrun --sdk macosx --show-sdk-path)
mkdir -p build
build=$(mktemp -d build/recheck.XXXXXX)
case "$build" in build/recheck.*) ;; *) exit 2;; esac
make -j2 SDK="$sdk" BUILD="$build" ARCH=x86_64 conference-lab bundle \
    "$build/video_driver_tests" "$build/video_h264_tests" "$build/video_h265_tests"
for t in video_driver_tests video_h264_tests video_h265_tests;do "$build/$t";done
make -C tools/conference -j2 SDK="$sdk" BUILD="../../$build/probe" check all
bundle="$build/products/reims-graphics.bundle"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
cp Info.plist "$bundle/Contents/"
cp "$build/reims-conference-lab.bundle" "$bundle/Contents/MacOS/reims-graphics"
wire=$(awk '/^#define RGFX_VERSION [0-9]+$/{print $3}' ../../crates/reims-vgpu-graphics/include/reims_graphics_wire.h)
test "$wire" = 3
: > "$bundle/Contents/Resources/wire-version-$wire"
codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"
xcrun nm -gU "$bundle/Contents/MacOS/reims-graphics" | grep '_registerConferenceEncoder$'
xcrun otool -L "$bundle/Contents/MacOS/reims-graphics" | grep 'IOGPU.framework'
echo "Bundle built in $PWD/$bundle"
echo "Standalone probe in $PWD/$build/probe/confcheck"

signed="$PWD/$bundle"
probe="$PWD/$build/probe/confcheck"
cd "$root/out/source"
sh "$root/tools/client.sh"
make -C guest/rgfxgate -j2 ARCH_NAME=x86_64 BUNDLE_DIR="$signed"
gate=guest/rgfxgate/build/RgfxGate.kext
test "$(xcrun lipo -archs "$gate/Contents/MacOS/RgfxGate")" = x86_64
cmp guest/prebuilt/RgfxGate.kext/Contents/Info.plist "$gate/Contents/Info.plist"
make -C guest/rgfxgate test
mkdir "$root/out/products"
cp -R "$gate" "$signed" "$root/out/products/"
cp check/devicecheck "$probe" "$root/out/products/"
cd "$root/out/products"
codesign --verify --strict reims-graphics.bundle
shasum -a 256 RgfxGate.kext/Contents/MacOS/RgfxGate reims-graphics.bundle/Contents/MacOS/reims-graphics devicecheck confcheck >SHA256SUMS
echo "Built out/products. No guest or boot files were installed."
