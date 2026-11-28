#!/bin/bash
# The Lua tests and a syntax check of every addon file (Linux and WSL: needs luajit): Ashita's build and Windower's
cd "$(dirname "$0")/.."
fail=0
files=$(git ls-files 'addon/*.lua' 'windower/*.lua' 2>/dev/null)
[ -n "$files" ] || files=$(find addon windower -name '*.lua')   # (a copy git cannot read here: a worktree made on Windows)
for f in $files; do luajit -e "assert(loadfile([[$f]]))" || fail=1; done
cd tests && for t in test_core test_share test_addon test_windower lua51_check test_xireport; do luajit $t.lua || fail=1; done
exit $fail
