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

**Using an AI assistant?** It reads [AGENTS.md](AGENTS.md) (Claude Code through CLAUDE.md; most others by themselves;
else point it there).

Open an issue before anything bigger than a fix, so no one's work is wasted. The maintainer reads every issue and pull
request; a reply within a week is normal. How the code works, and where each part lives: [TECHNICAL.md](TECHNICAL.md).

### Your first pull request

1. Fork the repository on GitHub, clone your fork, and make a branch for your change.
2. Install the tools, in Linux or WSL (Ubuntu): `sudo apt install luajit gcc-mingw-w64-i686 python3`.
3. Run the tests: `bash tests/run.sh`. The ones that read the game's letters need the game's folder: copy `local.env.example` to
   `local.env` and set `GAME=` (a WSL path). Without it they're skipped.
4. Make your change. To build Windower's DLL alone: `bash dll/build.sh`.
5. Try it in game: `tools\install.ps1 -Ashita <your Ashita folder>` runs the tests and copies xirange into
   `addons\xirange` (or `-Windower <folder>` for Windower, which also builds its DLL). Then `/addon reload xirange`.
6. Add a line for players at the end of `## Unreleased`, at the top of CHANGELOG.md (if the heading isn't there, add
   it). Lines only contributors care about start `- For contributors:`. Leave the version as it is: the maintainer
   sets it when merging.
7. Open a pull request saying what it fixes or does better, and how you checked it. GitHub runs the tests on it.

For a change to the Lua alone, there's a quicker loop: edit the files in your game's `addons\xirange` folder, type
`/addon reload xirange` (`//lua reload xirange` on Windower), then copy the files back to your clone.

AI-written code is accepted if it is stated and has been run.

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
