#!/bin/bash
# Runs xirange's tests (LuaJIT), then packs build/release/xirange-<version>.zip for a GitHub release:
#   addons/xirange/*.lua, LICENSE-DistancePlus.txt, LICENSE, README.md, TECHNICAL.md
# Extracted into an Ashita v4 folder, it lands in addons\xirange.
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
ver="$(sed -n "s/^addon.version *= *'\([^']*\)'.*/\1/p" "$root/addon/xirange/xirange.lua")"
[ -n "$ver" ] || { echo "no addon.version in addon/xirange/xirange.lua"; exit 1; }
for f in "$root"/addon/xirange/*.lua; do luajit -e "assert(loadfile([[$f]]))"; done
(cd "$root/tests" && luajit test_core.lua && luajit test_share.lua && luajit test_addon.lua)
mkdir -p "$root/build/release"
python3 - "$root" "$ver" <<'EOF'
import glob, os, sys, zipfile
root, ver = sys.argv[1:]
files = [(f, os.path.basename(f)) for f in sorted(glob.glob(f'{root}/addon/xirange/*.lua'))]
files += [(f'{root}/addon/xirange/LICENSE-DistancePlus.txt', 'LICENSE-DistancePlus.txt'),
          (f'{root}/LICENSE', 'LICENSE'), (f'{root}/README.md', 'README.md'), (f'{root}/TECHNICAL.md', 'TECHNICAL.md')]
with zipfile.ZipFile(f'{root}/build/release/xirange-{ver}.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for src, name in files:
        z.write(src, f'addons/xirange/{name}')
EOF
echo "packed build/release/xirange-$ver.zip"
