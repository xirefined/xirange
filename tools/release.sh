#!/bin/bash
# xirange's release zips, in build/release/, packed only from a release as made (the "prepare release" workflow makes
# it: CONTRIBUTING.md, "Versions and releases"; tools/xiver.py packable: nothing waiting in changes/, the changelog's
# newest section this version's). The tests and Windower's DLL first.
#   bash tools/release.sh
#     xirange-<version>.zip           Ashita v4's: addons/xirange/*.lua, LICENSE-DistancePlus.txt
#     xirange-<version>-windower.zip  Windower 4's: addons/xirange/ the files windower/MANIFEST lists, and its DLL
#                                     (dll/build.sh: needs i686-w64-mingw32-gcc)
#   each with LICENSE, README.md, TECHNICAL.md, CHANGELOG.md, docs/*.md (every file the README links, so its links work
#   in the unzipped folder; links into addon/xirange/ made relative). Extracted into an Ashita v4 folder or a Windower
#   folder, each lands in addons\xirange.
# On Windows, run it from Git Bash: git runs there (WSL's git sees every file changed), and luajit and the DLL's
# compiler through WSL when they are not found.
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[ $# -eq 0 ] || { echo "tools/release.sh takes nothing: it packs the release zips (a release is made on GitHub: CONTRIBUTING.md)"; exit 1; }
py="$(python3 -c 'print("python3")' 2> /dev/null || echo python)"
ver="$("$py" tools/xiver.py current)"; ver="${ver%$'\r'}"     # (Windows' Python ends its lines \r\n)
"$py" tools/xiver.py packable || exit 1
run_tests() { if command -v luajit > /dev/null; then bash tests/run.sh; else wsl bash tests/run.sh; fi; }

run_tests
if command -v i686-w64-mingw32-gcc > /dev/null; then bash dll/build.sh "$ver"; else wsl bash dll/build.sh "$ver"; fi
mkdir -p build/release
"$py" - "$(cygpath -m "$root" 2> /dev/null || echo "$root")" "$ver" <<'EOF'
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
