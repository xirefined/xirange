# Contributing to xirange

Anything helps: a bug report, a screenshot of something wrong, a fix, an idea.

## How things work here

- **Everything is out in the open.** The code is written by AI (Claude) and checked in game by a person, and says so. How it works, where
  its numbers come from and what was tried and dropped are in [TECHNICAL.md](TECHNICAL.md).
- **Nothing of Square Enix's is added**, and no file of the game's is changed.
- One of six: xihdui, ximap, xirange, xiperf, imguiscale, xikeys. A change that another one sees (a shared file, what they say to each other)
  is made in both.

## Bugs and ideas

`/xr report` copies what a bug report needs; paste it into a [new issue](https://github.com/petreman/xirange/issues/new/choose). Ideas have a
form there too.

## Code

**Using an AI assistant?** It reads [AGENTS.md](AGENTS.md) (Claude Code through CLAUDE.md; most others by themselves; else point it there).

- **The addon** is Lua: edit it in Ashita's folder or copy it there, then `/addon reload xirange`.
- **Tests:** `bash tests/run.sh` (LuaJIT). GitHub runs them on every pull request.
- A pull request says what it fixes or does better, how it was checked, and the lines for the changelog. AI-written code is welcome: say
  so, and that you ran it.

## Licence

Code you contribute is MIT, as the project.
