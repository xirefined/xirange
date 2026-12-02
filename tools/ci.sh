#!/bin/bash
# What can be checked without the game, on Linux or in WSL (luajit, gcc-mingw-w64-i686): the Lua tests pass (both
# loaders' builds; those that read the game's letters skip without local.env), Windower's DLL compiles, and nothing
# that must not be shared was added. .github/workflows/checks.yml runs it on every push and pull request, and "prepare
# release" on the release it makes.
#   bash tools/ci.sh
set -e
cd "$(dirname "$0")/.."
step() { echo "== $1"; }
step 'Lua tests'; bash tests/run.sh
step "Windower's DLL builds"; bash dll/build.sh
step 'The docs agree with the repo'; python3 -I tools/docscheck.py
step 'Nothing that must not be shared'
# (git must read the checkout to list it: a worktree made on Windows and run from WSL names its .git with a Windows
# path, which WSL's git cannot follow. Said, not passed in silence; on GitHub it never happens, so there it fails)
skipped=''
if files=$(git ls-files); then
    bad=$(echo "$files" | grep -iE '\.(tex|bin|dat|dll|exe|npz|bmp|log|ttf|otf|ttc)$' || true)
    if [ -n "$bad" ]; then echo "$bad"; exit 1; fi
else
    if [ -n "$GITHUB_ACTIONS" ]; then echo "ci: git could not list the files, so nothing was checked"; exit 1; fi
    echo "ci: SKIPPED: git cannot read this checkout here (a worktree made on Windows), so the files were not checked"
    skipped=' but one: nothing that must not be shared was NOT checked'
fi
echo "ci: every check passed$skipped"
