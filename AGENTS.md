# xirange, for an AI working on it

For any coding assistant (Claude, Codex, Copilot, ...) and the person using it. People's version: [CONTRIBUTING.md](CONTRIBUTING.md).

## What it is

An [Ashita v4](https://www.ashitaxi.com/) addon: the distance to your target for FINAL FANTASY XI, coloured by range, shown on its own or in the Target window through xihdui. Lua only: no DLL, nothing built. **No game file is ever changed.** How it works in detail:
[TECHNICAL.md](TECHNICAL.md). One of a suite of six that work alone or together: xihdui, ximap, xirange, xiperf, imguiscale, xikeys.

| Folder | What |
|---|---|
| `addon/xirange/` | Lua (LuaJIT): `xr_core.lua` the rules, `xirange.lua` the addon, `xr_ui.lua` settings, `xr_overlay.lua` drawing, `xr_hdui.lua` and `xr_share.lua` the link to xihdui, `xr_gamefont.lua` the game's letters |
| `tests/`, `tools/` | tests, installing, the release zip |
| `xireport.lua`, `xiupdate.lua`, `tests/test_xireport.lua` | shared by the six, the same file in each: changed in xihdui first, then copied to all (`python tools/suite.py sync` there). Don't change them only here |

## Making a change

1. A branch in your fork (the author: a clean folder; other sessions may be working in it, so look at `git status` first and leave
   anyone's uncommitted work alone).
2. Read like the code around it: comment density, names, idiom. Comments say why.
3. Check it (below), and in the game where it can be seen. Say what you checked and what you couldn't.
4. `CHANGELOG.md` and the version are the author's to set as it lands: put the lines in the pull request.

## Checks

| Check | Command | Who |
|---|---|---|
| Lua tests | `bash tests/run.sh` (needs luajit; WSL on Windows) | anyone |
| The tests, then copies the addon to Ashita | `tools\install.ps1` | anyone with Ashita |

GitHub runs what anyone can, and refuses game files and built files. Installing: `tools\install.ps1`.

## What to know here

- Every number (range bands, sizes) has a source in TECHNICAL.md, "Where the numbers come from". A new one needs its own; what is not
  yet known is in "Open questions". Don't present a guess as measured.
- Sizes come from the game's hitboxes, not Ashita's `ModelSize` (it read -1 for everything on a test server).
- Entity indexes outside the game's table count as none: reading past it crashed the game.
- xihdui finds it through a shared block (`Local\\xirange_<pid>`): its layout is a contract between two addons and changes in both.
- `addon/xirange/LICENSE-DistancePlus.txt` covers what came from DistancePlus: keep it, and say where numbers and code came from.

## Never

- Commit or share anything of Square Enix's, a capture, or a built file.
- Write to the game's files, or automate play on the live servers. Game input is for a private test server only.
- Put anyone's name, e-mail, path or chat in the repo. `/xr report` strips them: keep it so.
- Rewrite history, push, publish or release: the author does that.
- Say something works that you didn't run.

## Things that cost us a day

- Backslashes in shell heredocs get eaten. Write scripts to a file.
- Line endings are mixed: keep each file's own. Windows PowerShell 5.1's `Get-Content`/`Set-Content` corrupt UTF-8.
- Every command says what it did, or what it takes; a mistyped one is refused, not ignored.

## Committing

The author's sessions: author and committer both `Claude <noreply@anthropic.com>` (`GIT_AUTHOR_*`, `GIT_COMMITTER_*`). Contributors: your
own name; say in the pull request if AI wrote the code and that you ran it. AI-written code is welcome, and this project says openly that
its own is.
