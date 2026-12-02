# xirange

How far away your target is, coloured so you can tell at a glance whether you're in range, for FINAL FANTASY XI.

Ashita v4 and Windower 4 · pre-release · MIT · changes no game files · on Ashita, checks GitHub once a day for a newer
version

<!-- screenshots: the maintainer adds them here -->

## What you get

- **The distance to your target**, centre to centre, to a hundredth of a yalm. The colours count both your sizes,
  as the game does. While you pick a sub-target (a cure on `<stpc>`, say), it's the distance to the one under the
  cursor, the one you're about to use.
- **Ranged colours** for bow, crossbow and gun: blue where your shots strike true, green where they hit squarely,
  yellow in range, white out of range.
- **Magic and ninjutsu colours:** green while you're in casting range.
- **The right colours for your job**, picked on their own, from your support job too (WAR/NIN gets ninjutsu). Or pick
  them yourself.
- **Colours only where they mean something:** on a monster you can fight, and for magic on players and pets too. NPCs
  stay white.
- **More on request:** which of your abilities reach the target, your pet's distance, and whether you're high or low
  enough to dodge a ground attack.
- **Readable anywhere.** The number goes wherever you drag it, in the game's letters or a font you choose, on a black
  box so it reads over bright ground (the box can be turned off).
- **In the Target window with xihdui:** the distance sits under your target's name (while you pick a sub-target, the
  sub-target's distance shows there too).

## Requirements

- [Ashita v4](https://www.ashitaxi.com/) or [Windower 4](https://www.windower.net/). Nothing else.
- Windows. Linux and Wine: untested.
- Like every addon that changes the game, it's outside Square Enix's terms of service: use it at your own risk.
  Private servers have their own rules for addons, so check yours first.

## Install

### Ashita

1. Download `xirange-<version>.zip` from [Releases](https://github.com/xirefined/xirange/releases). Take the zip under
   Assets, not the green Code button.
2. Extract it into your Ashita folder, the one with `ashita-cli.exe` in it (on HorizonXI: `HorizonXI\Game`). The files
   land in `addons\xirange`.
3. In game, type `/addon load xirange`.
4. Check it works: target something. The distance shows right of the middle of the screen, a third of the way down
   (in the Target window with xihdui), and `/xr status` says what xirange sees.

Optional: to load it every time, add `/addon load xirange` to your Ashita script. That's the `.txt` file in Ashita's
`scripts` folder that your launcher profile runs (often `default.txt`). To load the whole suite, see
[Works with](#works-with).

### Windower

1. Download `xirange-<version>-windower.zip` from [Releases](https://github.com/xirefined/xirange/releases).
2. Extract it into your Windower folder, the one with `Windower.exe` in it. The files land in `addons\xirange`.
3. In game, type `//lua load xirange`.
4. Check it works: target something. The distance shows top right, where DistancePlus puts its own (in the Target
   window with xihdui), and `//xr status` says what xirange sees.

Optional: to load it every time, add `lua load xirange` to `Windower\scripts\init.txt`.

## Update

1. Download the new zip.
2. Extract it where you extracted the first one, over the old files.
3. Type `/addon reload xirange` (Windower: `//lua reload xirange`).

Your settings are kept. On Ashita, xirange says in the chat log when a newer release is out. It checks GitHub at most
once a day and reads only the version number. `/xr update off` turns the check off. Windower has no update check.

## Commands

Type `/xirange` or `/xr` on Ashita, `//xirange` or `//xr` on Windower.

| Command | What it does |
|---|---|
| `/xr` | Opens the settings window (Ashita) |
| `/xr status` | Says the build running and when it loaded, your target and its distance, and where the number shows |
| `/xr status all` | The same, then everything a bug report needs |
| `/xr mode <auto\|bow\|xbow\|gun\|magic\|ninjutsu\|plain>` | Chooses the colours (`auto` picks them from your job) |
| `/xr decimals <0..12>` | Sets the digits after the point |
| `/xr pet`, `/xr height`, `/xr abilities` `[on\|off]` | Shows or hides the extra lines |
| `/xr list`, `/xr get <name>`, `/xr set <name> <value>`, `/xr reset <name>` | Reads or changes any setting by name |
| `/xr report` | Makes a bug report (see [Troubleshooting](#troubleshooting)) |

Every command and setting: [docs/commands.md](docs/commands.md).

## Settings

- **Where they're kept:** for each character, in `config\addons\xirange\<character>\` in your Ashita folder, or in
  `addons\xirange\data\settings.xml` in your Windower folder.
- **How to change them:** on Ashita, `/xr` opens the settings window, with a tooltip on every setting. On Windower,
  `//xr list` shows every setting, and `//xr set <name> <value>` changes one (`//xr set ov_size 2`,
  `//xr set font Segoe UI`).
- **Where the number goes:** on Ashita it starts right of the middle, a third of the way down. On Windower, top
  right, where DistancePlus puts its own. Drag it anywhere (on Ashita, while
  the settings window is open).

| Setting | Default |
|---|---|
| Colours (`mode`) | auto: from your job and support job |
| Digits after the point (`decimals`) | 2 |
| Colours only on what you can act on (`by_kind`) | on |
| Hide xirange's own number while xihdui shows the distance (`by_xihdui`) | on |
| The number's letters (`ov_font`) | the game's |
| Black box behind the number (`ov_bg`) | on |
| Pet's distance, height, abilities (`show_pet`, `show_height`, `show_abilities`) | on, off, off |

## Works with

<!-- xirefined:load (the same in every xirefined README; xihdui's tools/suite.py checks it) -->
- Works on its own, and with the rest of the suite: xihdui, ximap, xirange, xiperf, xiwide, imguiscale, xikeys. To load
  them all on Ashita, put these lines in your Ashita script in this order, xihdui first, right after `/load addons`
  (so the title screen never flickers):

  ```
  /addon load xihdui
  /addon load imguiscale
  /addon load xiperf
  /addon load xiwide
  /addon load xirange
  /addon load ximap
  /addon load xikeys
  ```

  On Windower, add `lua load xihdui`, `lua load xiperf`, `lua load xiwide`, `lua load xirange`, `lua load ximap` and
  `lua load xikeys` to `Windower\scripts\init.txt`, in that order. imguiscale is Ashita only.
<!-- /xirefined:load -->
- **xihdui:** with it loaded, xihdui draws the distance in the game's Target window, and xirange's own number steps
  aside. Both settings that do this are on by default: xihdui's "Distance in the Target window" and xirange's
  `by_xihdui`.
- **DistancePlus** (Windower): both can run, but both show a number. Unload one.

## Compared with other addons

| | xirange | [DistancePlus](https://docs.windower.net/addons/distanceplus/) (Windower) | [distance](https://github.com/AshitaXI/Ashita-v4beta/blob/main/addons/distance/distance.lua) (Ashita) | [rangebox](https://github.com/5chm33/rangebox) (Ashita) |
|---|---|---|---|---|
| Loader | Ashita v4 and Windower 4 | Windower | Ashita | Ashita |
| Precision | 0.01 (up to 12 places) | 0.01 (up to 12) | 0.1 | ? |
| Counts both models' sizes | yes | yes | no | no |
| Bow, crossbow and gun colours (strike true, square, in range, out) | yes | yes | no | range tiers only |
| Magic and ninjutsu colours | yes | yes | no | fixed tiers |
| Colours from your jobs, support job included | yes | main job only | no | no |
| Which abilities reach, pet distance, height | yes | yes | no | height inside the distance |
| In the game's own letters | yes (or a chosen font) | no | no | ? |
| In the game's Target window | yes, with xihdui | no | no | no |
| Settings window | Ashita (commands on Windower) | commands | commands | commands |
| Licence | MIT | BSD-3-Clause | GPL-3 | none stated |

DistancePlus is the feature match on Windower, and xirange credits it for the ranges.

## Troubleshooting

- **Nothing happens after loading it:** the folder must be `addons\xirange`, not `addons\xirange\xirange` or
  `addons\xirange-main`. Move the files so `xirange.lua` is directly in `addons\xirange`.
- **No distance in the Target window:** load xihdui, turn on its "Distance in the Target window", and keep xirange's
  `by_xihdui` on. Without them, xirange shows the number on screen itself.
- **Windower: xirange says "Couldn't load xirange-<version>-windower.dll":** the DLL must be in
  `addons\xirange`, beside `xirange.lua`. Extract the whole zip into your Windower folder again; an antivirus may have
  held the DLL back. Without
  it, xirange still shows its own number, but not in xihdui's Target window.
- **Ashita: no distance at all, even with a target selected:** update Ashita. Copies from before 11 November 2026 read
  the target from the wrong place after that month's game update.
- **The number is in a plain font, not the game's letters:** xirange couldn't read them from your game's files.
  `/xr status all` says why.
- **To report a problem:** type `/xr report`, open a [new issue](https://github.com/xirefined/xirange/issues/new/choose)
  and paste it: on Ashita it's on the clipboard. On Windower, attach `addons\xirange\data\report.txt` instead. On Ashita the report holds the
  versions, your graphics setup and xirange's state; on Windower, xirange's version, its state and its settings. Neither
  holds paths or names (not even your target's).

## Uninstall

1. Type `/addon unload xirange` (Windower: `//lua unload xirange`).
2. Close the game, then delete `addons\xirange`: on Windower its DLL stays in use until the game closes.
3. Remove its line from your Ashita script (Windower: `scripts\init.txt`).
4. Optional, on Ashita: delete `config\addons\xirange` too. It holds your settings. On Windower they were in
   `addons\xirange\data`, already gone.

## Build it yourself

In Linux or WSL (Ubuntu: `sudo apt install luajit gcc-mingw-w64-i686 python3`), from a clone at a release tag (main
holds changes waiting for the next release between releases, and the packer refuses it):

```bash
git checkout v<version>
bash tools/release.sh       # tests, Windower's DLL, then build/release/xirange-<version>.zip and -windower.zip
```

`bash tests/run.sh` runs the tests alone. The ones that read the game's letters need the game's folder in `local.env`
(`GAME=`, a WSL path; see `local.env.example`); without it they are skipped and say so. GitHub builds each release's
zips the same way from its tag (`.github/workflows/release.yml`). More: [TECHNICAL.md](TECHNICAL.md#build-test-release).

## Contributing

Reports, ideas and fixes are welcome: see CONTRIBUTING.md in the [repository](https://github.com/xirefined/xirange/blob/main/CONTRIBUTING.md).

## Credits and licence

MIT ([LICENSE](LICENSE)). The code is written with AI (Claude, by Anthropic) and tested in game. The ranges come from
Sammeh's DistancePlus for Windower, under its BSD licence
([LICENSE-DistancePlus.txt](addon/xirange/LICENSE-DistancePlus.txt)); none of its code is used. How it works and
how to build it: [TECHNICAL.md](TECHNICAL.md). Changes: [CHANGELOG.md](CHANGELOG.md).
