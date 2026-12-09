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

1. Fork the repository on GitHub, clone your fork, and make a branch for your change. Only the maintainer can push
   to the repository itself, so changes come from a fork. For a small fix you can skip the clone: edit the file on
   GitHub's website, and GitHub makes the fork for you and offers to open the pull request.
2. Install the tools, in Linux or WSL (Ubuntu): `sudo apt install luajit gcc-mingw-w64-i686 python3`.
3. Run the tests: `bash tests/run.sh` (or `bash tools/ci.sh`: the tests, Windower's DLL and the other checks GitHub
   runs). The ones that read the game's letters need the game's folder: copy `local.env.example` to
   `local.env` and set `GAME=` (a WSL path). Without it they're skipped.
4. Make your change. To build Windower's DLL alone: `bash dll/build.sh`.
5. Try it in game: `tools\install.ps1 -Ashita <your Ashita folder>` (needs Python 3 on Windows) runs the tests and
   copies xirange into `addons\xirange` (or `-Windower <folder>` for Windower, which also builds its DLL; with
   `XR_ASHITA` and `XR_WINDOWER` in `local.env`, a plain run installs both, `-AshitaOnly` Ashita's alone). Install
   both from one run, not two: a commit between two runs gives the second another version. Then
   `/addon reload xirange`. The copy's version is your build's (0.4.0.7: below).
6. Say what changes for players in a small file of its own, `changes/<name>.md`, as the changelog's lines will read
   ([how](changes/README.md)). Lines only contributors care about start `- For contributors: `. Leave CHANGELOG.md and
   the version alone: a release writes them.
7. Open a pull request saying what it fixes or does better, and how you checked it. GitHub runs the tests on it, and
   refuses a pull request that sets the version or edits CHANGELOG.md.

For a change to the Lua alone, there's a quicker loop: edit the files in your game's `addons\xirange` folder, type
`/addon reload xirange` (`//lua reload xirange` on Windower), then copy the files back to your clone.

AI-written code is accepted if it is stated and has been run.

## Versions and releases

Changes land on main one at a time; players get them in releases, made when the maintainer decides.

- **The version in the repo is always a release's** (0.4.0, tagged `v0.4.0`): the last one, until the next is made.
  Only a release sets it, in both loaders' entries.
- **A build between releases** is the last release and a fourth number: how many commits it has since
  that release, merged branches' too (0.4.0.7). It comes from git when it is built (`python tools/xiver.py build`), never a commit:
  `tools\install.ps1` names Windower's DLL with it and writes it into the copies it installs, so every build has its
  own DLL name (a running game keeps a DLL of the same name loaded). Versions compare number by number
  (0.4.0 < 0.4.0.7 < 0.4.1), so the update check never offers a build as a release.
- **A release is made on GitHub**: Actions, **prepare release**, Run workflow on main (patch, minor, major, or an exact
  version; "dry run" pushes nothing). It gathers the `changes/` files into CHANGELOG.md as `## X (date)`, in the
  order they came onto main, sets X in both entries (`tools/xiver.py release`), runs `tools/ci.sh` and
  `tools/release.sh` on that, then pushes the commit `X: release` and the tag `vX` together (nothing, if main moved on
  meanwhile). `.github/workflows/release.yml` then packs the zips from the tag and creates the release `xirange X`:
  its notes the `## X (date)` section of CHANGELOG.md and the SHA-256s, both zips and `SHA256SUMS.txt` attached,
  marked a pre-release while the workflow's `PRERELEASE` is `'true'`. If main is protected against GitHub Actions,
  the workflow needs a `RELEASE_TOKEN` secret that may push. A publish that failed after the tag was pushed: Actions,
  **release**, Run workflow with the tag.
- `python tools/xiver.py pending` lists what the next release holds; `check`, that the repo follows these rules.
  `bash tools/release.sh` packs the zips of a release as made (it refuses anything else).
- `tools/xiver.py`, `tools/test_xiver.py` and the three workflows in `.github/workflows/` are the same in every
  xirefined repo (kept so by xihdui's `tools/suite.py`): change them there.

## Licence

Code you contribute is MIT, as the project.
