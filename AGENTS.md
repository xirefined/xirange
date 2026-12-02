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
| `tests/`, `tools/` | tests; `install.ps1` (tests, then a copy to a game); `ci.sh` (what GitHub checks); `release.sh` (the release zips); `xiver.py` (the version, the change files, the changelog) |
| `changes/` | what each change does for players, one file each, waiting for the next release (`changes/README.md`) |
| `xireport.lua`, `xiupdate.lua`, `tests/test_xireport.lua`, `tests/lua51_check.lua`, `dll/xi_find.h`, `dll/xi_chain.c`, `tools/xiver.py`, `tools/test_xiver.py`, `.github/workflows/` (`checks.yml`, `prepare-release.yml`, `release.yml`), the README's load block | shared by the suite, the same file in each: change them in xihdui, then run `python tools/suite.py sync` there |

## Making a change

1. Work on a branch. Check `git status` first, and leave uncommitted work that is not yours alone.
2. Follow the style of the code around it (comment density, names, idiom). Comments say why.
3. Check it (below), and in the game where it can be seen. State what was checked and what could not be.
   - **Facts about the game come from the game, never a guess:** offsets, sizes, ranges, how a value behaves (while
     you move, turn, zone or change target). Read them from it (`/xr status all`, the calibration log, a log of the value
     each frame on a private test server) before building on them, and say where each came from (TECHNICAL.md,
     "Where the numbers come from"). Not measurable yet? Say so and measure first; don't ship a guess as a fact.
   - **A picture or video of a fix is of the build that has it:** `/xr status` (`//xr status`) starts with the build
     running and when it loaded. Reload after installing, and check that line before asking anyone to look.
   - **Anything drawn into another addon's window** (the distance in xihdui's Target window) is checked with that
     addon's current build: install and load xihdui's newest too, not whichever copy the game has.
4. Describe it in `changes/<name>.md`: lines starting `- `, as they will read in the changelog (contributor-only lines
   start `- For contributors: `; `changes/README.md`). Never edit `CHANGELOG.md` or `addon.version`: a release writes
   them. A build's version (0.4.0.7) comes from git, never a commit. Releases are the maintainer's, made on GitHub
   (Actions, "prepare release": CONTRIBUTING.md, "Versions and releases").

## Checks

| Check | Command | Who |
|---|---|---|
| What GitHub checks: the Lua tests, Windower's DLL, nothing that must not be shared | `bash tools/ci.sh` (WSL on Windows) | anyone |
| Lua tests (both builds) | `bash tests/run.sh` (needs luajit; WSL on Windows) | anyone |
| Windower's DLL, `dll/xirange-<version>-windower.dll` | `bash dll/build.sh [version]` (needs i686-w64-mingw32-gcc; WSL on Windows) | anyone |
| The version, the change files waiting, this checkout's build | `python tools/xiver.py check` (`pending`, `build`) | anyone |
| The tests, then copies the addon to Ashita (or Windower: `-Windower <folder>`, its DLL built; both, with `XR_WINDOWER` in `local.env`), named with this checkout's build | `tools\install.ps1` (needs Python 3; `-AshitaOnly`: Ashita's alone) | anyone with Ashita or Windower |
| The release zips, from a release as made only | `bash tools/release.sh` (Git Bash on Windows) | the maintainer, and GitHub |

The tests that read the game's letters need `local.env` (`GAME=` the game folder, as in `local.env.example`);
without it they are skipped and say so.

GitHub runs `tools/ci.sh` and `tools/xiver.py check` on every push and pull request, refuses game files and built
files, and refuses a pull request that sets a version or edits CHANGELOG.md. Installing: `tools\install.ps1`.

Install both loaders from one run, never two: the build's version comes from git, and a commit landing between two runs
names the second's files with another version. Set the folders in `local.env` (`XR_ASHITA`, `XR_WINDOWER`: Windows
paths): with `XR_WINDOWER` set, a plain `tools\install.ps1` installs both, one build and one version.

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

## Docs: part of every change

A change isn't done until every doc that states what it changed says the new thing. The docs are public: short
sentences, "you", plain words, and no one's name, path or PC; "the maintainer" where a role is needed.

| When you change | Also update |
|---|---|
| A command, its arguments or its reply | `docs/commands.md`; the README's Commands table if listed there; the reply or help text in the code |
| A setting or its default | `addon/xirange/xr_settings.lua` (its help is the tooltip), then `luajit gen_commands.lua` in `tools/` to remake `docs/commands.md`'s table; the README's Settings table if it's there |
| Anything a player sees or does differently | a `changes/<name>.md` line, and the README section that describes it |
| A message the addon prints | the README's Troubleshooting, if it quotes the message |
| A file, folder, build or test command | TECHNICAL.md (its Map and build section), CONTRIBUTING.md's steps, this file's Checks |
| How it works (threads, hooks, the game's code) | TECHNICAL.md, and its Invariants if one changes |
| Something only on Ashita, or only on Windower | say which, wherever the fact is stated |

Before you finish, search the docs for the old name, value or message (`git grep -n "<old>" -- "*.md"`) and fix every
hit. Then say in your report which docs you changed, or why none needed it.

`python3 tools/docscheck.py` checks what a script can: every relative link and #anchor, every command the code
answers named in the docs and every documented command still in the code. `tools/ci.sh` runs it
on every pull request, and `.claude/settings.json` runs it when Claude Code stops, after a change: it hands back any
fault once. A command left out of the docs on purpose goes in its `undocumented` list, with why.

## Never

- Commit or share anything of Square Enix's, a capture, or a built file.
- Write to the game's files, or automate play on the live servers. Game input is for a private test server only.
- Put anyone's name, e-mail, path or chat in the repo. `/xr report` strips them.
- Rewrite history, push or publish. Releases are the maintainer's, made on GitHub.
- Say something works that was not run.

## Pitfalls

- Backslashes in shell heredocs get eaten. Write scripts to a file.
- On Windows, commit with Windows' git (Git Bash), not WSL's: WSL's sees every file as changed (line endings).
- Line endings are mixed: keep each file's own. Windows PowerShell 5.1's `Get-Content`/`Set-Content` corrupt UTF-8.
- Every command says what it did, or what it takes; a mistyped one is refused, not ignored.

## Committing

Use your own name, and say in the pull request if AI wrote the code and that it was run. A commit made by an assistant names the
assistant as author and committer.
