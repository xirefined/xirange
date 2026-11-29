# xirange: guide for AI coding assistants

The guide for people is [CONTRIBUTING.md](CONTRIBUTING.md).

## What it is

An [Ashita v4](https://www.ashitaxi.com/) and [Windower 4](https://www.windower.net/) addon: the distance to your target for FINAL FANTASY XI, coloured by range, shown on its own or in the Target window through xihdui. Lua only: no DLL, nothing built. **No game file is changed.** Details:
[TECHNICAL.md](TECHNICAL.md). One of a suite of seven that work alone or together: xihdui, ximap, xirange, xiperf, xiwide, imguiscale, xikeys.

| Folder | Contents |
|---|---|
| `addon/xirange/` | Ashita's build (LuaJIT) and the shared files: `xr_app.lua` the addon (both loaders), `xr_core.lua` the rules, `xr_settings.lua` every setting, `xr_gamefont.lua` the game's letters; Ashita's own: `xirange.lua` the entry, `xr_host_ashita.lua` the game, `xr_ui.lua` the window, `xr_overlay.lua` drawing, `xr_xihdui.lua` and `xr_share.lua` the link to xihdui |
| `windower/xirange/`, `windower/MANIFEST` | Windower 4's build (plain Lua 5.1): `xirange.lua` the entry, `xr_host_windower.lua` the game, `xr_draw_windower.lua` drawing; MANIFEST lists every file its zip takes |
| `tests/`, `tools/` | tests, installing, the release zip |
| `xireport.lua`, `xiupdate.lua`, `tests/test_xireport.lua` | shared by the six, the same file in each: change them in xihdui, then run `python tools/suite.py sync` there |

## Making a change

1. Work on a branch. Check `git status` first, and leave uncommitted work that is not yours alone.
2. Follow the style of the code around it (comment density, names, idiom). Comments say why.
3. Check it (below), and in the game where it can be seen. State what was checked and what could not be.
4. `CHANGELOG.md` and the version are set by the maintainer on merging: put the lines in the pull request.

## Checks

| Check | Command | Who |
|---|---|---|
| Lua tests (both builds) | `bash tests/run.sh` (needs luajit; WSL on Windows) | anyone |
| The tests, then copies the addon to Ashita (or Windower: `-Windower <folder>`) | `tools\install.ps1` | anyone with Ashita or Windower |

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
- `addon/xirange/LICENSE-DistancePlus.txt` covers what came from DistancePlus: keep it, and say where numbers and code came from.

## Never

- Commit or share anything of Square Enix's, a capture, or a built file.
- Write to the game's files, or automate play on the live servers. Game input is for a private test server only.
- Put anyone's name, e-mail, path or chat in the repo. `/xr report` strips them.
- Rewrite history, push, publish or make releases.
- Say something works that was not run.

## Pitfalls

- Backslashes in shell heredocs get eaten. Write scripts to a file.
- Line endings are mixed: keep each file's own. Windows PowerShell 5.1's `Get-Content`/`Set-Content` corrupt UTF-8.
- Every command says what it did, or what it takes; a mistyped one is refused, not ignored.

## Committing

Use your own name, and say in the pull request if AI wrote the code and that it was run. A commit made by an assistant names the
assistant as author and committer.
