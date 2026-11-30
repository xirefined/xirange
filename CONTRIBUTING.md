# Contributing to xirange

Bug reports, screenshots of something wrong, fixes and ideas are accepted.

## How things work here

- **The code is written with AI (Claude) and tested in game.** How it works and where its numbers come from: [TECHNICAL.md](TECHNICAL.md).
- **Nothing of Square Enix's is added**, and no file of the game's is changed.
- One of seven: xihdui, ximap, xirange, xiperf, xiwide, imguiscale, xikeys. A change that another one sees (a shared file, what they say to each other)
  is made in both.

## Bugs and ideas

`/xr report` copies what a bug report needs; paste it into a [new issue](https://github.com/xirefined/xirange/issues/new/choose). Ideas have a
form there too.

## Code

**Using an AI assistant?** It reads [AGENTS.md](AGENTS.md) (Claude Code through CLAUDE.md; most others by themselves; else point it there).

- **The addon** is Lua, one addon for Ashita and Windower (TECHNICAL.md, How it works): copy it to the game with
  `tools\install.ps1`, then `/addon reload xirange` (Ashita) or `//lua reload xirange` (Windower).
- **Tests:** `bash tests/run.sh` (LuaJIT). GitHub runs them on every pull request.
- A pull request says what it fixes or does better, how it was checked, and the lines for the changelog. AI-written code is accepted if it is stated
  and has been run.

## Versions and releases

Changes land on main one at a time; players get them in releases, made when the maintainer decides.

- **A release** is three numbers (0.4.0), tagged `v0.4.0`. **A build between releases** is the last release and a
  fourth number (0.4.0.1, 0.4.0.2), raised by each change on main with `bash tools/release.sh build`. Every build has
  its own Windower DLL name, since a running game keeps a DLL of the same name loaded. Versions compare number by
  number (0.4.0 < 0.4.0.2 < 0.4.1), so the update check never offers a build as a release.
- Each change adds its lines for players at the end of `## Unreleased`, at the top of CHANGELOG.md. Lines only
  contributors need start `- For contributors:`.
- `bash tools/release.sh release` (`--minor`, `--major` or `--version X`) makes a release: it stops if
  `## Unreleased` is empty, names that section `## X (date)`, sets X in both loaders' entry files, runs the tests,
  commits `X: release` and tags `vX`. It pushes nothing. `bash tools/release.sh` packs the zips (to check them
  locally); it refuses a build or lines left under `## Unreleased`. On Windows, run these from Git Bash (they use WSL
  for luajit and the DLL's compiler).
- **Pushing the tag makes the GitHub release.** Push it on its own, `git push origin vX` (GitHub starts no workflow
  when more than three tags are pushed at once). The tag runs `.github/workflows/release.yml` (the same file in every
  xirefined repo) on GitHub's Ubuntu runner: it runs `bash tools/release.sh`, checks every zip is version X's, writes
  `SHA256SUMS.txt`, and creates the release `xirange X`, its notes the `## X (date)` section of CHANGELOG.md and the
  SHA-256s, with both zips and `SHA256SUMS.txt` attached. It is marked a pre-release while the workflow's
  `PRERELEASE` is `'true'`. Nothing is attached by hand.

## Licence

Code you contribute is MIT, as the project.
