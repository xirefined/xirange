#!/bin/bash
# Builds xirange's Windower module, dll/xirange-<version>-windower.dll (Linux or WSL: needs i686-w64-mingw32-gcc).
# Ashita's xirange needs no DLL (LuaJIT's ffi does the same there). The version names it, so each build has a new
# name: Windower keeps a loaded DLL until the game closes, and a reload would otherwise get the old one.
#   bash dll/build.sh [version]     the version given (tools\install.ps1 gives this checkout's build, from
#                                   tools/xiver.py build: 0.4.0.7), else the addon's (the release's)
set -e
here="$(cd "$(dirname "$0")" && pwd)"
v="${1:-$(sed -n "s/^addon.version *= *'\([^']*\)'.*/\1/p" "$here/../addon/xirange/xirange.lua")}"
[ -n "$v" ] || { echo "no addon.version in addon/xirange/xirange.lua"; exit 1; }
[[ "$v" =~ ^[0-9]+(\.[0-9]+)+$ ]] || { echo "dll/build.sh takes a version (numbers and dots), not $v"; exit 1; }
out="$here/xirange-$v-windower.dll"
# (an import library for Windower's LuaCore.dll, made from the list of what the module calls)
i686-w64-mingw32-dlltool -d "$here/windower/luacore.def" -l "$here/windower/libluacore.a" -D LuaCore.dll
i686-w64-mingw32-gcc -std=c11 -O2 -Wall -Wextra -shared -static-libgcc -s -Wl,--no-insert-timestamp -o "$out" "$here/windower/xr_native.c" \
    "$here/windower/libluacore.a" -lpsapi -Wl,--kill-at -Wl,--no-insert-timestamp,--image-base=0x6cc00000
# (no time stamp and a fixed image base, the suite's own (xihdui 0x6b400000, ximap 0x6c400000 and 0x6c800000): the
# linker otherwise picks the base from the output's path, so the same source built in two folders differed)
rm -f "$here/windower/libluacore.a"
echo "built dll/xirange-$v-windower.dll"
