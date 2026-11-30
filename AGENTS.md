# xirange: guide for AI coding assistants

The guide for people is [CONTRIBUTING.md](CONTRIBUTING.md).

## What it is

An [Ashita v4](https://www.ashitaxi.com/) and [Windower 4](https://www.windower.net/) addon: the distance to your target for FINAL FANTASY XI, coloured by range, shown on its own or in the Target window through xihdui. Lua, plus a small DLL for Windower (its Lua has no ffi): `dll/windower/xr_native.c`, built by `dll/build.sh`. **No game file is changed.** Details:
[TECHNICAL.md](TECHNICAL.md). One of a suite of seven that work alone or together: xihdui, ximap, xirange, xiperf, xiwide, imguiscale, xikeys.

| Folder | Contents |
|---|---|
| `addon/xirange/` | Ashita's build (LuaJIT) and the shared files: `xr_app.lua` the addon (both loaders), `xr_core.lua` the rules, `xr_settings.lua` every setting, `xr_gamefont.lua` the game's letters; Ashita's own: `xirange.lua` the entry, `xr_host_ashita.lua` the game, `xr_ui.lua` the window, `xr_overlay.lua` drawing, `xr_xihdui.lua` (both loaders), `xr_xihdui_ffi.lua` and `xr_share.lua` the link to xihdui |
| `windower/xirange/`, `windower/MANIFEST` | Windower 4's build (plain Lua 5.1): `xirange.lua` the entry, `xr_host_windower.lua` the game, `xr_draw_windower.lua` drawing; MANIFEST lists every file its zip takes |
| `dll/` | Windower's DLL: `windower/xr_native.c` (the shared block, the game's modules), `windower/luacore.def` (the Lua calls it imports from Windower's LuaCore.dll), `build.sh` (i686-w64-mingw32-gcc) |
| `tests/`, `tools/` | tests; `install.ps1` (tests, then a copy to a game); `release.sh` (build numbers, releases, the zips) |
| `xireport.lua`, `xiupdate.lua`, `tests/test_xireport.lua`, `tests/lua51_check.lua`, `dll/xi_find.h`, `dll/xi_chain.c`, the README's load block | shared by the suite, the same file in each: change them in xihdui, then run `python tools/suite.py sync` there |

## Making a change

1. Work on a branch. Check `git status` first, and leave uncommitted work that is not yours alone.
2. Follow the style of the code around it (comment density, names, idiom). Comments say why.
3. Check it (below), and in the game where it can be seen. State what was checked and what could not be.
4. Add the change's lines for players at the end of `## Unreleased` in `CHANGELOG.md` (contributor-only lines start
   `- For contributors:`), and raise the build number: `bash tools/release.sh build` (0.4.0 -> 0.4.0.1). Releases are
   the maintainer's; pushing a release tag makes the GitHub release (CONTRIBUTING.md, "Versions and releases").

## Checks

| Check | Command | Who |
|---|---|---|
| Lua tests (both builds) | `bash tests/run.sh` (needs luajit; WSL on Windows) | anyone |
| Windower's DLL, `dll/xirange-<version>-windower.dll` | `bash dll/build.sh` (needs i686-w64-mingw32-gcc; WSL on Windows) | anyone |
| The tests, then copies the addon to Ashita (or Windower: `-Windower <folder>`, its DLL built) | `tools\install.ps1` | anyone with Ashita or Windower |
| The release zips, from a release version only | `bash tools/release.sh` (Git Bash on Windows) | the maintainer |

The tests that read the game's letters need `local.env` (`GAME=` the game folder, as in `local.env.example`);
without it they are skipped and say so.

GitHub runs the checks marked anyone, and refuses game files and built files. Installing: `tools\install.ps1`.

## Rules specific to xirange

- One addon on two loaders: logic goes in `xr_app.lua` or `xr_core.lua`; loader calls only in the entry files and the
  hosts (`xr_host_*.lua`, Windower's drawing). A new setting goes in `xr_settings.lua` (and `docs/commands.md`'s table).
- What Windower gets is plain Lua 5.1 (`tests/lua51_check.lua`): no ffi, goto or `\x` escapes there. A new shared file
  goes in `windower/MANIFEST`.

- Every number (range bands, sizes) has a source in TECHNICAL.md, "Where the numbers come from". A new one needs its own; what is not
  yet known is in "Open questions". Don't present a guess as measured.
- Sizes come from the game's hitboxes, not Ashita's `ModelSize` (it can read -1).
- Entity indexes outside the game's table count as none: reading past it crashed the game.
- xihdui finds it through a shared block (`Local\\xirange_<pid>`): its layout is a contract between two addons and changes in both.
  It is declared twice here, in `xr_share.lua` (Ashita's ffi) and `dll/windower/xr_native.c` (Windower): change both.
- The Windower DLL's name carries the version, so each build has its own (a running game keeps a DLL of the same name
  loaded); the addon deletes other versions' DLLs as it loads.
- `addon/xirange/LICENSE-DistancePlus.txt` covers what came from DistancePlus: keep it, and say where numbers and code came from.

## Never

- Commit or share anything of Square Enix's, a capture, or a built file.
- Write to the game's files, or automate play on the live servers. Game input is for a private test server only.
- Put anyone's name, e-mail, path or chat in the repo. `/xr report` strips them.
- Rewrite history, push or publish. `tools/release.sh release` only when the maintainer asks for a release.
- Say something works that was not run.

## Pitfalls

- Backslashes in shell heredocs get eaten. Write scripts to a file.
- On Windows, commit with Windows' git (Git Bash), not WSL's: WSL's sees every file as changed (line endings).
- Line endings are mixed: keep each file's own. Windows PowerShell 5.1's `Get-Content`/`Set-Content` corrupt UTF-8.
- Every command says what it did, or what it takes; a mistyped one is refused, not ignored.

## Committing

Use your own name, and say in the pull request if AI wrote the code and that it was run. A commit made by an assistant names the
assistant as author and committer.
