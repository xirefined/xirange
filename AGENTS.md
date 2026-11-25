# xirange: guide for AI coding assistants

The guide for people is [CONTRIBUTING.md](CONTRIBUTING.md).

## What it is

An [Ashita v4](https://www.ashitaxi.com/) addon: the distance to your target for FINAL FANTASY XI, coloured by range, shown on its own or in the Target window through xihdui. Lua only: no DLL, nothing built. **No game file is changed.** Details:
[TECHNICAL.md](TECHNICAL.md). One of a suite of six that work alone or together: xihdui, ximap, xirange, xiperf, imguiscale, xikeys.

| Folder | Contents |
|---|---|
| `addon/xirange/` | Lua (LuaJIT): `xr_core.lua` the rules, `xirange.lua` the addon, `xr_ui.lua` settings, `xr_overlay.lua` drawing, `xr_hdui.lua` and `xr_share.lua` the link to xihdui, `xr_gamefont.lua` the game's letters |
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
| Lua tests | `bash tests/run.sh` (needs luajit; WSL on Windows) | anyone |
| The tests, then copies the addon to Ashita | `tools\install.ps1` | anyone with Ashita |

GitHub runs the checks marked anyone, and refuses game files and built files. Installing: `tools\install.ps1`.

## Rules specific to xirange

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
