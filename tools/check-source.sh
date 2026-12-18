#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later OR LGPL-3.0-or-later
# Linux checks for a prepared checkout. No guest or graphics access.
set -eu
cd "$(dirname "$0")/.."
shasum -a 256 -c patches/SHA256SUMS
for script in tools/*.sh; do sh -n "$script"; done
make -s -C out/source/guest/bundle/tools/conference check CXX=g++ \
    SDK=/test/sdk BUILD=../../build/portable COMMON='-Wall -Wextra -Werror -O2'
make -n -C out/source/guest/bundle BUILD=build/check ARCH=x86_64 NATIVE=x86_64 \
    SDK=/test/sdk conference-lab bundle >out/build-plan.txt
grep -q reims-conference-lab.bundle out/build-plan.txt
echo 'Portable parser and dry-run build plan passed. macOS compilation is separate.'
