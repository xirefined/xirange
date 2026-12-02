# xirange: technical notes

How xirange works, where its numbers come from, open questions, and how to build, test and release it. For
what it does and how to install it, see [README.md](README.md).

## Map

### Contents

- [How it works](#how-it-works): the two loaders, the threads, what is read each frame, the overlay and the shared
  block.
- [Where the numbers come from](#where-the-numbers-come-from): each range and its source.
- [Open questions (to check in game)](#open-questions-to-check-in-game): what is not yet confirmed in the game.
- [Build, test, release](#build-test-release): the install script, the tests and the release flow.
- [What it costs](#what-it-costs): time per frame, memory and reloads, as measured.
- [How AI was used](#how-ai-was-used): what AI wrote, and what it did not.

### Codemap

- `addon/xirange/xirange.lua`: Ashita's entry (events, the window's panel and drag handle, drawing).
- `addon/xirange/xr_app.lua`: the addon itself, on both loaders (no loader calls).
- `addon/xirange/xr_host_ashita.lua`: the game as Ashita gives it.
- `addon/xirange/xr_settings.lua`: every setting, declared once (no loader calls).
- `addon/xirange/xr_core.lua`: the numbers and rules (no loader calls).
- `addon/xirange/xr_ui.lua`: the settings window.
- `addon/xirange/xr_share.lua`: the shared block.
- `addon/xirange/xr_xihdui.lua`: finds xihdui's DLL among the game's modules, and asks whether it is showing the
  distance (both loaders).
- `addon/xirange/xr_xihdui_ffi.lua`: the modules on Ashita (ffi).
- `addon/xirange/xr_overlay.lua`, `addon/xirange/xr_gamefont.lua`: the on-screen number; the game's letters read
  from its files.
- `addon/xirange/xiupdate.lua`: the suite's update check (the same file in every suite addon; copied unchanged
  from xihdui, edit it there). Its state is kept in `config\addons\xirange\update.txt`, with `roots.pem` beside it.
- `addon/xirange/xireport.lua`: the suite's bug report, `/xr report` (the same file in every suite addon, with
  `tests/test_xireport.lua`; copied unchanged from xihdui, edit it there). Paths, the Windows user name and your
  character's name are taken out of every line; xirange leaves the target's name and id out itself.
- `windower/xirange/xirange.lua`: Windower's entry (events, commands, its settings file). Its `//xr report` writes
  each line through `xr_app.scrub` (plain Lua 5.1: xireport.lua needs ffi), which cuts every path to its file's name.
- `windower/xirange/xr_host_windower.lua`: the game as Windower gives it.
- `windower/xirange/xr_draw_windower.lua`: drawing on Windower (its images and texts libraries).
- `windower/MANIFEST`: the files the Windower zip and install take (the shared ones from `addon/xirange/`).
- `dll/windower/xr_native.c`, `dll/windower/luacore.def`, `dll/build.sh`: Windower's DLL (the shared block, the
  game's modules), built into `dll/xirange-<version>-windower.dll`; it calls Lua through Windower's LuaCore.dll.
- `tools/install.ps1`: the tests, then a copy to a game, named with this checkout's build.
- `tools/release.sh`: the release zips.
- `tools/ci.sh`: GitHub's checks.
- `tools/xiver.py`, `tools/test_xiver.py`: the version, the change files, the changelog; its tests.
- `changes/`: what each change does for players, waiting for the next release (`changes/README.md`).
- `tests/test_windower.lua`: the Windower build under a stand-in Windower, ffi taken away.
- `tests/lua51_check.lua`: the Windower files use only plain Lua 5.1.
- `tests/test_core.lua`: the rules, and the game's letters read from the game's files when they are there.
- `tests/test_share.lua`: xihdui's newest copy and the shared block, Windows stood in for.
- `tests/test_addon.lua`: the addon under a stand-in Ashita.
- `tests/run.sh`: every test and every Lua file's syntax.
- `tests/localenv.lua`, `local.env.example`: the game's folder for the tests that read its letters (`GAME=` in
  `local.env`, not committed), and the folders `tools/install.ps1` installs into (`XR_ASHITA`, `XR_WINDOWER`).
- `dll/xi_find.h`, `dll/xi_chain.c`: the suite's shared code, kept in step with the others; xirange builds neither.
- `docs/commands.md`: every command and setting.

### Invariants

**Invariant:** xirange hooks nothing, patches no game code and makes no Direct3D calls of its own. Its only DLL,
Windower's (`dll/windower/xr_native.c`), writes the shared block, lists the game's modules and asks xihdui two
questions. `dll/build.sh` builds nothing else.

**Invariant:** xirange keeps no lasting hold on xihdui's DLL, and never calls a kept address blind. Each call of an
xihdui export first takes a reference on the module at that address and checks that it still gives that export; it
lets go after the call (`xr_xihdui_ffi.lua`, `xr_native.c`'s `call`). An xihdui that never installed (no HD files yet)
does not pin its DLL, so unloading or reloading it frees the DLL, and a call there would crash the game past any
`pcall`. A call that finds the DLL gone gives no answer, and the modules are looked through again.
`tests/test_share.lua` checks it.

**Invariant:** on Ashita, the fonts and primitives that draw the number are made only at `d3d_present`, on the thread
that draws (`ov.make`). Ashita runs load, unload and commands on another thread. `tests/test_addon.lua` counts any
made off the drawing thread.

**Invariant:** `xr_app.lua`, `xr_core.lua` and `xr_settings.lua` make no loader calls. They reach the game only
through the host (`xr_host_ashita.lua` or `xr_host_windower.lua`), so they run unchanged on both loaders.

**Invariant:** the files Windower gets are plain Lua 5.1, with no ffi and nothing of Ashita's. `windower/MANIFEST`
lists them, and `tests/lua51_check.lua` checks them.

**Invariant:** the shared block is laid out twice, in `xr_share.lua` (Ashita's ffi) and `dll/windower/xr_native.c`
(Windower's DLL). Change both. Fields are only added at the end, and `size` grows with them. Moving, resizing or
removing a field bumps the version.

**Invariant:** the suite's shared files are changed only in xihdui. Its `tools/suite.py sync` copies them here. They
are `addon/xirange/xiupdate.lua`, `addon/xirange/xireport.lua`, `dll/xi_find.h`, `dll/xi_chain.c`,
`tests/lua51_check.lua`, `tests/test_xireport.lua`, `tools/xiver.py`, `tools/test_xiver.py` and the three
workflows.

## How it works

- **Two loaders, one addon.** The addon itself is `xr_app.lua`, the same on Ashita v4 and Windower 4: what is known
  each frame, the colour, who draws it, the panel's lines, `/xr status` (a few short lines; `all`: the rest, and the report), the calibration log, the commands. It reads
  the game through a host: `xr_host_ashita.lua` (Ashita's managers) or `xr_host_windower.lua` (Windower's mobs and
  resources), which give it the same plain numbers (distances in yalms, sizes, the height with larger higher, spawn
  kinds as the game's flags, ability ranges in yalms and targets as the game's bits). Each loader's entry file
  (`addon/xirange/xirange.lua`, `windower/xirange/xirange.lua`) wires up its events, its settings file and its drawing.
  The rules (`xr_core.lua`) and the game's letters (`xr_gamefont.lua`) are shared unchanged.
- **One list of settings** (`xr_settings.lua`): each setting's name, kind, range, default and help. The commands
  (`/xr list`, `get`, `set`, `reset`), both loaders' defaults and the docs' table go by it, and a test checks that every
  setting the Ashita window sets is on it.
- **Windower's Lua** is plain Lua 5.1 with its bit library: no ffi, no LuaJIT extensions. The files it gets
  (`windower/MANIFEST`) are checked for those (`tests/lua51_check.lua`). What needs ffi there is done by xirange's own DLL,
  `xirange-<version>-windower.dll` (`dll/windower/xr_native.c`, loaded with `package.loadlib`): the shared block xihdui
  reads, and the game's loaded modules, for finding xihdui (`xihdui-<version>-windower.dll`). `xr_xihdui.lua` is the
  same on both loaders: it asks a system layer for the modules, Ashita's ffi (`xr_xihdui_ffi.lua`) or that DLL. The
  suite's update check and clipboard report are Ashita's only.
- **Threads.** Neither loader runs everything on the thread that draws. Ashita runs an addon's load, unload and
  commands on another thread; only its `d3d_*` events (`d3d_present`) come on the drawing thread. Windower runs its
  addons' Lua on a thread of its own. xirange hooks nothing, patches no game code and makes no device calls of its
  own. On Ashita its load reads the game's letters (files only), and the font and primitives that draw them (a
  texture from a file each) are made at the first `d3d_present`, on the drawing thread (`ov.make`); a test checks that
  none is made elsewhere. Its unload destroys them through Ashita's font and primitive managers, as every Ashita addon
  does; that part is Ashita's. Commands change settings, which the next frame draws. On Windower everything goes
  through Windower's own text, image and primitive calls; its DLL only writes the shared block, lists the game's
  modules and calls xihdui's two exports, which each read a number.
- **Windower's drawing**: its images library draws whole images, not parts of one, so the game's letters are written
  one image each (`data\0.png` to `9.png`, `dot.png`) from the same sheet, each load (each file only when it differs). Windower places and sizes what
  addons draw in its interface's units (the window over its UI scale), not screen pixels: the settings keep screen
  pixels, as on Ashita, and `xr_draw_windower.lua` turns them into units. The number is dragged through Windower's
  mouse event, as its text boxes are; it starts where DistancePlus puts its own (its right end 178 units from the
  right edge, 21 down).
- **The interface scale, while running**: read again once a second on the drawing thread, so a change (a window
  resized, a live interface scale) moves and resizes the number within a second, not at the next load. Ashita's
  scaling library reads it once, at its load; `xr_overlay.lua` reads the same two fields of the game's YMDB manager
  itself (found once at load, as that library finds it: Ashita's `addons\libs\scaling.lua`, the window's height at
  +0x12 and the menus' at +0x16). A read that fails keeps the scale it has. On Windower, `xr_draw_windower.lua` asks
  `windower.get_windower_settings()` again, and the panel is put back at its place in the new units.
- **The box behind the number** (`ov_bg`): a plain quad drawn under the game's letters (made before them, so drawn
  first), 2 interface units round their cells, black at `ov_bg_opacity`; for the system font, the font's own
  background. Only behind xirange's own number: xihdui's Target window has its own.

- Each frame xirange reads your target, or the sub-target while you choose one (what you are about to use; both
  loaders the same). Windower: `get_mob_by_target('st')`, else `'t'`. Ashita: its target manager's index 0, and while
  a sub-target is chosen, of its two indexes the one that isn't the target as it was before choosing began (which
  slot holds which is not yet seen in the game, so neither is assumed). Then its distance (the entity's distance, squared, centre to centre: its square root is
  shown), both model sizes (the entity's `ModelHitboxSize`), the height between you (the entities' Z), your job and pet.
- The colour comes from the mode (see the rules below); the mode from your main job, checked again on every job change.
  A main job with no mode of its own takes its support job's (DistancePlus reads only the main job).
  RNG's mode is from the ranged slot: an archery weapon (skill 25) is a bow; a marksmanship one (26) a crossbow when
  the ammunition's name has "Bolt" in it, else a gun (the gear looked at twice a second, and only for RNG).
- **xirange measures, others draw**: each frame it writes its numbers to a shared block (below). xihdui can
  draw your target's distance in the game's Target window from it (xihdui's own setting).
- **Only what the game updates is measured**: on Ashita, `GetEntity` takes only entities the game draws (render
  flag 0x200); on Windower, the mob's `valid_target` must be true. Windower also lists entities past the game's
  update range, with their distance and place frozen where they were last seen; those count as not there.
- **Controlled by xihdui** (the default): xirange asks xihdui whether it is drawing the distance in the Target window
  (`unsigned xh_targetrow(void)`: frames since it last did), finding xihdui's DLL among the game's loaded modules
  (`xihdui-<version>.dll`; a running game keeps older copies loaded once they have installed: one that never did, with no
HD files yet, is freed at its unload, see Invariants). Every
  copy that can say is asked whether it shows the distance (`int xh_distance_on(void)`, xihdui 0.14.14 and later: 0 from
  one switched off), and the one that does is asked when it last drew it: it is not always the newest (an older version put
  back, the newer copy still loaded). Of those
  that cannot say, the newest (the highest version in its name, number by number): an older one is switched off, its count
  stopped where it was. The modules are looked through every 60 s; while the copy asked says no, they are also
  counted once a second, and looked through at once when there are more (a reload's new copy, or xihdui loaded
  after xirange, found within a second). Counting them takes a few hundred microseconds in the game, so it is not
  done each frame; with no target, xihdui is not asked at all, only once a second for `/xr status`. While it is, xirange draws nothing; when it has not for 0.3 s (its setting off, its menus
  off, an older xihdui), xirange's overlay shows the number. Off: the overlay always.
- **The overlay**: the number's right end and top where it is placed (drag it while the settings window is
  open). In the game's letters: the sheet "font font" in `ROM\119\51.DAT` (a 256 by 256 DXT3 texture; the names'
  letter cells in its lower half, listed by its records in row order, digits first; the period the small font's,
  4 by 11 at 23,13) is decoded when xirange loads and written as a PNG to `config\addons\xirange\gamefont.png`
  (Ashita's primitives load textures from files; nothing is shipped), only when it differs from the file there: two
  games started together from one folder would otherwise cut it short under each other's first frame. Each character is a primitive: a cell drawn at
  half its size times the game's interface scale (as the game draws names in its menus; read again once a second, see
  below) times the size setting, a
  pixel over the one before; the period at full size; every glyph's ink bottom on the digits'. The game folder is
  found from Ashita's resource manager (`GetFilePath`). If it cannot be read, the system font stands in. In a system
  font: Ashita's fonts, placed by their measured width. Either is written only when the text, colour, place or font
  changes. First placed (when the settings have no place yet, a new character's too) right of the middle, a third of
  the way down.
- **Ability list**: abilities 0x200-0x5FF of Ashita's resources that you have (`HasAbility`, `HasPetCommand`) and
  that act on a target (none that can be used on yourself, even if it can be used on others too), read 2 s after a job change (the game sends the new job's abilities a
  little after the job) and again when your pet comes or goes (if reading fails, again 5 s later). Each one's range is `GetAbilityRange` (the game's own
  table); in reach when the distance is under that range plus both sizes.
- **Calibration log**: action packets (0x28) of yours with category 2 (a ranged attack finished): the first target's
  first action's message (352 a hit, 576 "hits squarely", 577 "strikes true") is logged with the weapon kind, its item
  id, the distance and both sizes, in `config\addons\xirange\calib.csv`. `/xr learn` gives, for each kind of hit, the
  smallest and largest distance less both sizes (and the 0.1 of a big target): what the bands are made of.
  The packet's layout: byte 4 the data's size, then the actor (32 bits), target count (10), category (4), param (16),
  unknown (16), recast (32); targets from bit 150: id (32), action count (4), then each action: reaction (5),
  animation (12), effect (4), stagger (3), knockback (3), param (17), message (10).
- **The shared block** `Local\xirange_<pid>` (a 4096-byte named file mapping, made by xirange; 100 bytes used,
  little-endian, no padding): magic 0x474E5258 ('XRNG') at 0, version 1 at 4, seq at 8 (a seqlock: odd while
  xirange writes; read it, copy, read it again: equal and even), frame at 12 (+1 each frame; unchanged for half a
  second: xirange stopped; found odd when xirange opens it, a write cut short before a reload, it is made even);
  the target: index at 16 (0 none), distance at 20 (float, yalms, centre to centre),
  colour at 24 (ARGB), text at 28 (24 bytes, NUL-terminated, with the digits set); reserved, 0, at 52 to 91
  (ximap's tracked entity until 0.3.3: its request at 52 and xirange's answer at 56 to 91; ximap now measures that
  distance itself, and an older ximap reads the zeros as no answer); flags at 92 (bit 0: "Controlled by xihdui"); size at 96 (0.2.5 and later: the bytes laid out, 100;
  0 from an older xirange, read as 96). This is the layout's one reference (xihdui reads it; the shared
  notes mirror it). Fields are only added at the end, size growing with them and version staying 1; moving,
  resizing or removing one bumps version. A reader checks magic, version 1, and that size covers what it reads.
- **Targets let go**: when your target goes to none while the entity is still there (the same server id, HP above
  0, you in the same zone), its last distance is kept (the last 20); `/xr status all` lists the largest first.

## Where the numbers come from

| Number | Value | Source |
|---|---|---|
| Bow True Shot / Square Shot | 6.02-9.52 / 4.62-14.52 yalms, plus both sizes | DistancePlus 1.3.0.11 (Sammeh, BSD licence: [LICENSE-DistancePlus.txt](addon/xirange/LICENSE-DistancePlus.txt)) |
| Crossbow True Shot / Square Shot | 5.00-8.40 / 3.62-11.72 | DistancePlus |
| Gun True Shot / Square Shot | 3.02-4.32 / 2.22-6.82 | DistancePlus |
| Ranged reach | 25 yalms (sizes not added) | DistancePlus; the [FFO wiki](http://wiki.ffo.jp/html/9286.html) gives 25 as the ranged reach too |
| A target over 1.6 big | 0.1 more on each band | DistancePlus |
| Magic / ninjutsu casting range | 20 / 16.1 yalms, plus both sizes; 0.1 more for a target over 2.0 big | DistancePlus (its extra cases for sizes 4.4 and 5.3 can never apply: those are over 2.0, so xirange does what it does, 0.1 more) |
| Pet command reach | 4 yalms, plus both sizes; 0.1 more for a pet over 1.6 | DistancePlus |
| Height | 8.5 above, 7.5 below | DistancePlus |
| Abilities' ranges | per ability | Ashita: the game's own tables, through Ashita's `GetAbilityRange`. Windower: its resources give the game's range index, scaled by DistancePlus's table (2: 1.55 ... 12: 1.667), as DistancePlus does on Windower |
| Ranged hit messages | 352 hit, 576 squarely (!), 577 strikes true (!!) | the game's action messages (the log's "!!"/"!" since the 10 Nov 2009 update: FFO wiki) |

Cross-checks, not used directly:

- BG Wiki's [Distance Correction](https://www.bg-wiki.com/ffxi/Distance_Correction) gives only sweet spots, and says
  they are approximate because the creature's size matters: throwing ~3.5, gun ~6.5, short bow ~8.6, crossbow ~10.7,
  longbow ~11.8 yalms.
- The FFO wiki page BG Wiki cites gives bands: throwing 0-3.5, gun 5-6, short bow 6-8, crossbow 7-10, longbow 8-11.
- With sizes of about 0.5 to 1.5 together, DistancePlus's True Shot bands are about 3.5-5.8 (gun) and 5.5-9.9
  (crossbow) centre to centre: near the FFO wiki's bands, a little short of BG Wiki's sweet spots. Neither source
  says whether its distances include the sizes, so they cannot settle it; the game's own messages can.

DistancePlus does not say where its numbers come from, and has one bow band for short and long bows alike. They are
the defaults. After shots from a range of distances with each weapon,
`/xr learn` shows where each kind of hit was seen (less both sizes), and the bands can be set from that in the
settings window (Ranged tab).

## Open questions (to check in game)

- **Ashita's two target indexes while you choose a sub-target**: which holds the sub-target and which the main
  target is not yet seen (the community's reading: the sub-target in 0, the main target moved to 1). xirange takes the
  one that isn't the target from before choosing, so it is right either way. To check: with a monster targeted, start
  a cure on `<stpc>` and move the cursor over party members at different distances; the number should follow the
  cursor, on both loaders, and `/xr status all`'s indexes line shows both slots.

- **Where the game drops a target by itself**: no public source found. Walk away from a target until the game lets
  it go, a few times; `/xr status all` lists the distances (the largest first).
- **Model size**: Ashita's entity `ModelHitboxSize` is used, the size DistancePlus reads as Windower's `model_size`
  (xirange on Windower reads `model_size` itself).
  (`ModelSize` can read -1.00 for every entity; the hitbox size reads 0.40 for a Mithra and 1.10 for a Wild Rabbit.) Not yet compared with retail. `/xr status all` shows both sizes.
- **Calibrating on a private server**: LandSandBoat decides True Shot and Square Shot by its own rules (a bow's shot
  "hit squarely" at about 1.3 yalms there, inside DistancePlus's no-bonus range), so only retail hits say what the bands
  are. A shot logs the distance when the game reports it, so moving (or teleporting) while an arrow flies skews it.
- **The interface scale changing while running**: whether the game's YMDB fields (Ashita) and
  `get_windower_settings()` (Windower) change while the game runs (xihdui's live interface scale, a window resized)
  is not yet seen. xirange reads them again once a second, which is right either way. To check: with a target, change
  the scale while watching the number; it should take its new size within a second.
- **Short and long bows**: one band for both, as in DistancePlus; the log will show whether they differ.
- **Height's sign**: the game's vertical (Ashita's Z, Windower's `z`) runs down, so xirange turns it round on both
  loaders and a target above you shows a positive height. Checked on a test server (2026-11-29): on Ashita
  a monster up a slope read +3.05; on Windower (before 0.3.6, which turns it round there too) a pet in a tree above
  read -10, and two characters on Ashita and Windower each read the other as above. Since 0.3.6 Windower reads as
  Ashita does (a target above, +4.11, 2026-11-29).
- **Windower, in game**: checked on a test server (2026-11-28 and 29): the game's letters read through
  `windower.ffxi_path`, the number and the panel drawn and dragged, the distance and both sizes the same as Ashita's
  for the same target, a monster, a player (alive and dead: green for magic) and a pet (the pet line, and as the
  target) seen as such, the bow colours, the ability list; with xihdui loaded there (0.17.19), the distance in its
  Target window and none of xirange's own. The game drops your target when it dies or when you are
  moved far away, so a dead or frozen target never shows a number. Still to compare: the ability ranges
  (DistancePlus's table) against Ashita's. Windower places what addons draw in its interface's units (the window over
  its UI scale), not screen pixels: xr_draw_windower.lua turns the settings' pixels into those.

## Build, test, release

```
tools\install.ps1 [-Ashita <ashita folder>] [-Windower <Windower folder>] [-AshitaOnly]
```

runs the tests (LuaJIT in WSL) and copies the addon to `ashita\addons\xirange`, or with `-Windower` (alone) to
`Windower\addons\xirange` (both when both are given, or when `XR_WINDOWER` is set; `-AshitaOnly`: Ashita's alone),
there with its DLL, built by `dll/build.sh` (WSL, with
i686-w64-mingw32-gcc). The tests alone: `bash tests/run.sh`. The tests that read the game's letters need the
game folder in `local.env` (`GAME=...`, see `local.env.example`); without it they are skipped and say so.

`local.env` can also hold the folders `install.ps1` installs into (Windows paths): `XR_ASHITA` (else
`C:\Games\FFXI\ashita`) and `XR_WINDOWER`. Install both loaders from one run (set `XR_WINDOWER`, or give both
folders), not two: the build's version comes from git once a run, and a commit landing between two runs names the
second's files with another.

`bash tools/ci.sh` runs what GitHub checks on every push and pull request (`.github/workflows/checks.yml`): the
tests, Windower's DLL (`dll/build.sh [version]`: the addon's version unless given one) and that nothing that must not
be shared was added (where git can't read the checkout, a worktree made on Windows run from WSL, it says it skipped
that check, and on GitHub it fails); GitHub also runs `tools/xiver.py check`, and on a pull request `tools/xiver.py pr` (no version
set, no CHANGELOG.md edit).

Versions and releases (the rules are in CONTRIBUTING.md): the version in the repo is always the last release's, and a
change's lines wait in `changes/<name>.md`. A build's version comes from git, never a commit (`tools/xiver.py build`:
the release, or the release and how many commits it has since it, merged branches' too, 0.4.0.7);
`tools\install.ps1` gives it to `dll/build.sh` and writes it into the entries it installs (`tools/xiver.py stamp`).

A release is made on GitHub: Actions, **prepare release** (`.github/workflows/prepare-release.yml`) gathers the change
files into CHANGELOG.md and sets the version (`tools/xiver.py release`), runs `tools/ci.sh` and `tools/release.sh` on
that, and pushes the commit `X: release` with its tag `vX`. `.github/workflows/release.yml` then runs
`bash tools/release.sh` from the tag on GitHub's Ubuntu runner, checks every zip is that version's, writes
`SHA256SUMS.txt`, and creates the release `xirange <version>`: its notes are the `## <version> (date)` section of
CHANGELOG.md and the SHA-256s, both zips and `SHA256SUMS.txt` are attached, and it is marked a pre-release while the
workflow's `PRERELEASE` is `'true'`. `bash tools/release.sh` packs `build/release/xirange-<version>.zip` (Ashita) and
`xirange-<version>-windower.zip` (Windower) only from a release as made (`tools/xiver.py packable`: nothing waiting in
`changes/`); on Windows it runs from Git Bash (luajit and the DLL's compiler through WSL). `tools/xiver.py`,
`tools/test_xiver.py` and the three workflows are the same files in every xirefined repo.

## What it costs

Measured on a test server with the whole suite loaded:

- **Per frame (Ashita, 2026-11-30, 0.4.0.2):** xirange's frame (its `d3d_present`), timed inside the game with a
  target: 41 to 54 microseconds, down from 76 to 95 in 0.4.0, and about 0.8 KB of garbage a frame, down from 1.7 to
  1.9 KB. Most of it is calls into Ashita, a few microseconds each (`GetEntity`, the target, the distance), so a frame
  makes as few as it can: what changes seldom is read 4 times a second (xr_app.lua). Of the rest, the suite's update
  check (`xiupdate.step`) was 6 to 10 microseconds (made cheap in 0.4.0.1, not timed here since), xihdui's two
  questions 4 to 6. (Under LuaJIT outside the game,
  with stand-ins for the loader, the same frame is about 8 microseconds: the stand-ins cost nothing.) xiperf's addon
  test (`/xp addons`), which compares the game thread with and without an addon, could not tell xirange's cost from
  its noise on a busy PC: two runs gave -0.53 and -0.37 ms (cheaper with it), an earlier one +0.47.
- **Windower:** each `windower.ffxi` call makes a whole table of what it returns. A frame now reads the target's mob
  once (it read mobs up to 9 times, and the player twice), and the player, party and pet 4 times a second
  (`tests/test_windower.lua` counts them). Not timed in the game.
- **Memory:** Ashita's `/addon list` shows about 4.5 MB for xirange through a long run (zones, reloads of every suite
  addon, job and mode changes). Just after loading it can show 20 MB, garbage from reading the game's letters, gone at
  the next collection.
- **Reloads:** 40 reloads in a row on Windower left no handles of xirange's own (Windower's reload takes one handle
  each, for any addon), and the shared block is let go at each unload.

## How AI was used

- **Code: AI-written.** All of xirange's code was written by Claude (Anthropic's Claude Code), and tested in
  game.
- **Numbers: not AI-made.** Every range above is from the source named beside it, or from the game itself.
- **No art.** xirange draws text only, in the game's own letters (read from your game's files) or a system font.
