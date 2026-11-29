#!/bin/bash
# Runs xirange's tests (LuaJIT), then packs two zips for a GitHub release, in build/release/:
#   xirange-<version>.zip           Ashita v4's: addons/xirange/*.lua, LICENSE-DistancePlus.txt
#   xirange-<version>-windower.zip  Windower 4's: addons/xirange/ the files windower/MANIFEST lists, and its DLL
#                                   (dll/build.sh: needs i686-w64-mingw32-gcc)
# each with LICENSE, README.md, TECHNICAL.md, CHANGELOG.md, docs/*.md (every file the README links, so its links work
# in the unzipped folder; links into addon/xirange/ made relative). Extracted into an Ashita v4 folder or a Windower
# folder, each lands in addons\xirange.
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
ver="$(sed -n "s/^addon.version *= *'\([^']*\)'.*/\1/p" "$root/addon/xirange/xirange.lua")"
[ -n "$ver" ] || { echo "no addon.version in addon/xirange/xirange.lua"; exit 1; }
for f in "$root"/addon/xirange/*.lua "$root"/windower/xirange/*.lua; do luajit -e "assert(loadfile([[$f]]))"; done
(cd "$root/tests" && for t in test_core test_share test_addon test_windower lua51_check test_xireport; do luajit $t.lua; done)
bash "$root/dll/build.sh"
mkdir -p "$root/build/release"
python3 - "$root" "$ver" <<'EOF'
import glob, os, sys, zipfile
root, ver = sys.argv[1:]
docs = [(f'{root}/LICENSE', 'LICENSE'), (f'{root}/README.md', 'README.md'), (f'{root}/TECHNICAL.md', 'TECHNICAL.md'),
        (f'{root}/CHANGELOG.md', 'CHANGELOG.md')]
docs += [(f, 'docs/' + os.path.basename(f)) for f in sorted(glob.glob(f'{root}/docs/*.md'))]
ashita = [(f, os.path.basename(f)) for f in sorted(glob.glob(f'{root}/addon/xirange/*.lua'))]
ashita += [(f'{root}/addon/xirange/LICENSE-DistancePlus.txt', 'LICENSE-DistancePlus.txt')]
windower = [(f'{root}/{p}', os.path.basename(p)) for p in open(f'{root}/windower/MANIFEST').read().split()]
windower += [(f'{root}/dll/xirange-{ver}-windower.dll', f'xirange-{ver}-windower.dll')]
for name, files in ((f'xirange-{ver}.zip', ashita), (f'xirange-{ver}-windower.zip', windower)):
    with zipfile.ZipFile(f'{root}/build/release/{name}', 'w', zipfile.ZIP_DEFLATED) as z:
        for src, n in files + docs:
            if n.endswith('.md'):
                # (in the repo the addon's files sit in addon/xirange/; in the zip, beside the README)
                text = open(src, encoding='utf-8').read().replace('](addon/xirange/', '](')
                z.writestr(f'addons/xirange/{n}', text)
            else:
                z.write(src, f'addons/xirange/{n}')
EOF
echo "packed build/release/xirange-$ver.zip and xirange-$ver-windower.zip"
