#!/bin/sh
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C
src=guest/bundle/tools/conference
mkdir -p check
sed 's/registerConferenceEncoder()/verifyProviderAvailable()/g' "$src/probe.m" >check/client.m
printf '%s\n' '#include "Conference.h"' 'extern OSStatus verifyProviderAvailable(void);' >check/observe.h
flags="-arch x86_64 -mmacosx-version-min=15.0 -Wall -Wextra -Werror -Wno-unused-parameter -Os -fblocks -I$src"
xcrun clang $flags -Dmain=clientMain -include check/observe.h -c check/client.m -o check/client.o
xcrun clang++ -std=c++17 -fobjc-arc $flags -c devicecheck.mm -o check/devicecheck.o
xcrun clang++ -arch x86_64 -mmacosx-version-min=15.0 check/client.o check/devicecheck.o -o check/devicecheck \
  -framework Metal -framework Foundation -framework CoreFoundation -framework CoreMedia \
  -framework CoreVideo -framework IOSurface -framework VideoToolbox
if xcrun nm check/devicecheck | grep -E '(_VTRegisterVideoEncoderWithInfo|_registerConferenceEncoder|__ZN4rgfx5video)';then exit 4;fi
