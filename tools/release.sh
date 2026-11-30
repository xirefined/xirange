#!/bin/bash
# xirange's versions and release zips (CONTRIBUTING.md, "Versions and releases"). Three steps, each run by hand:
#   bash tools/release.sh build      after a change lands on main: the build number raised (0.3.7 -> 0.3.7.1 ->
#                                    0.3.7.2), and an empty "## Unreleased" made if there is none
#   bash tools/release.sh release [--minor | --major | --version X]
#                                    the release: stops if "## Unreleased" has no lines; makes it "## X (date)" (X the
#                                    next patch: 0.3.8 after 0.3.7.x; --minor 0.4.0, --major 1.0.0) with a new empty
#                                    "## Unreleased" above it; sets X in both loaders' entries; runs the tests; commits
#                                    "X: release" and tags vX (annotated). Pushes nothing.
#   bash tools/release.sh            packs the release zips, in build/release/: refuses a build version (four numbers)
#                                    and lines under "## Unreleased"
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
entries=(addon/xirange/xirange.lua windower/xirange/xirange.lua)
ver="$(sed -n "s/^addon.version *= *'\([^']*\)'.*/\1/p" addon/xirange/xirange.lua)"
[ -n "$ver" ] || { echo "no addon.version in addon/xirange/xirange.lua"; exit 1; }

# the lines under "## Unreleased" (blank ones left out)
unreleased() { awk '/^## /{ on = ($0 ~ /^## Unreleased[ \r]*$/); next } on && NF' CHANGELOG.md; }
set_version() {
    for f in "${entries[@]}"; do
        sed -i "s/^\(_\{0,1\}addon\.version *= *'\)[^']*'/\1$1'/" "$f"
        grep -q "addon.version *= *'$1'" "$f" || { echo "the version was not set in $f"; exit 1; }
    done
}
run_tests() { if command -v luajit > /dev/null; then bash tests/run.sh; else wsl bash tests/run.sh; fi; }

case "$1" in
build)
    IFS=. read -r a b c d <<< "$ver"
    next="$a.$b.$c.$(( ${d:-0} + 1 ))"
    set_version "$next"
    grep -q '^## Unreleased' CHANGELOG.md || sed -i '0,/^## /s//## Unreleased\n\n## /' CHANGELOG.md
    echo "xirange $ver -> $next (add the change's lines at the end of \"## Unreleased\" in CHANGELOG.md)"
    exit 0 ;;
release)
    IFS=. read -r a b c _ <<< "$ver"
    case "$2" in
        '') next="$a.$b.$(( c + 1 ))" ;;
        --minor) next="$a.$(( b + 1 )).0" ;;
        --major) next="$(( a + 1 )).0.0" ;;
        --version) next="$3"; [[ "$next" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "--version takes three numbers (0.4.0)"; exit 1; } ;;
        *) echo "release takes --minor, --major or --version X"; exit 1 ;;
    esac
    [ -n "$(unreleased)" ] || { echo "nothing under \"## Unreleased\" in CHANGELOG.md: no release"; exit 1; }
    git diff --quiet HEAD -- || { echo "uncommitted changes: commit or set them aside first"; exit 1; }
    git rev-parse -q --verify "refs/tags/v$next" > /dev/null && { echo "v$next is tagged already"; exit 1; }
    sed -i "s/^## Unreleased[ \r]*$/## Unreleased\n\n## $next ($(date +%F))/" CHANGELOG.md
    set_version "$next"
    run_tests || { echo "the tests failed: nothing committed (git checkout -- . puts it back)"; exit 1; }
    git add CHANGELOG.md "${entries[@]}"
    git commit -q -m "$next: release"
    git tag -a "v$next" -m "xirange $next"
    echo "xirange $next: committed and tagged v$next (not pushed). Pack the zips: bash tools/release.sh"
    exit 0 ;;
'') ;;
*) echo "tools/release.sh takes build, release, or nothing (pack the zips)"; exit 1 ;;
esac

[[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "$ver is a build, not a release: bash tools/release.sh release first"; exit 1; }
[ -z "$(unreleased)" ] || { echo "lines under \"## Unreleased\" in CHANGELOG.md: they are not in $ver"; exit 1; }
run_tests
if command -v i686-w64-mingw32-gcc > /dev/null; then bash dll/build.sh; else wsl bash dll/build.sh; fi
mkdir -p build/release
py="$(python3 -c 'print("python3")' 2> /dev/null || echo python)"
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
