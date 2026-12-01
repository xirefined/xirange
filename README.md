# xirange

How far away your target is, for FINAL FANTASY XI on Ashita v4 or Windower 4, coloured so you can tell at a glance whether
you're in range.

<!-- screenshots: the maintainer adds them here -->

## What you get

- The distance to your target, to a hundredth of a yalm, counting your size and the target's as the game does.
- Ranged colours for bow, crossbow and gun: blue where your shots strike true, green where they hit squarely,
  yellow in range, white out of range.
- Magic and ninjutsu colours: green while you're in casting range.
- The right colours for your job on their own, from your support job too (WAR/NIN gets ninjutsu), or pick one.
- Colours only on what you can act on: a monster you can fight (and for magic, players and pets); NPCs stay white.
- Which of your abilities reach the target, your pet's distance, and whether you're high or low enough to dodge a
  ground attack.
- The number wherever you put it, in the game's own letters or a font you choose, on a black box so it reads over
  bright ground (it can be turned off).
- With xihdui loaded, the distance sits in the game's Target window, under the target's name.

## Requirements

- [Ashita v4](https://www.ashitaxi.com/) or [Windower 4](https://www.windower.net/)

## Install

### Ashita

1. Download `xirange-<version>.zip` from [Releases](https://github.com/xirefined/xirange/releases) (not the green
   Code button).
2. Extract it into your Ashita folder: the one with `ashita-cli.exe`, `addons` and `scripts` in it (on HorizonXI:
   `HorizonXI\Game`). It lands in `addons\xirange`.
3. In game: `/addon load xirange`. To load it every time, add that line to your Ashita script.

### Windower

1. Download `xirange-<version>-windower.zip` from [Releases](https://github.com/xirefined/xirange/releases).
2. Extract it into your Windower folder: the one with `Windower.exe` and `addons` in it. It lands in
   `addons\xirange`.
3. In game: `//lua load xirange`. To load it every time, add `lua load xirange` to `Windower\scripts\init.txt`.

## Update

Extract the new zip over your `addons\xirange` folder, then `/addon reload xirange` (Windower: `//lua reload
xirange`). Your settings are kept.

On Ashita, xirange tells you in the chat when a newer release is out (it checks GitHub at most once a day and only
reads the version number; nothing is downloaded). `/xr update off` turns the check off. Windower has no update check.

## Commands

`/xirange` or `/xr` on Ashita, `//xirange` or `//xr` on Windower.

| Command | What it does |
|---|---|
| `/xr` | open the settings window (Ashita) |
| `/xr status` | what xirange sees right now |
| `/xr report` | a bug report: on the clipboard (Ashita), in `data\report.txt` (Windower) |
| `/xr mode <auto\|bow\|xbow\|gun\|magic\|ninjutsu\|plain>` | choose the colours (auto: from your job) |
| `/xr decimals <0..12>` | digits after the point |
| `/xr pet`, `/xr height`, `/xr abilities` `[on\|off]` | show or hide the extra lines |
| `/xr list`, `/xr get <name>`, `/xr set <name> <value>`, `/xr reset <name>` | every setting by name |

Every command and setting: [docs/commands.md](docs/commands.md).

## Settings

Kept per character: on Ashita in `config\addons\xirange\<character>\` in your Ashita folder, in `Windower\addons\xirange\data\settings.xml` on
Windower. On Ashita, `/xr` opens a settings window, every setting with a tooltip. Windower has no settings window:
`//xr list` shows every setting and its value, and `//xr set <name> <value>` changes one (`//xr set ov_size 2`,
`//xr set font Segoe UI`).

| Setting | Default |
|---|---|
| Colours (`mode`) | auto: from your job and support job |
| Digits after the point (`decimals`) | 2 |
| Only for what you can act on (`by_kind`) | on |
| Controlled by xihdui (`by_xihdui`): no number of xirange's own while xihdui shows it | on |
| The number's letters (`ov_font`) | the game's own |
| Black box behind the number (`ov_bg`) | on |
| Pet's distance, height, abilities (`show_pet`, `show_height`, `show_abilities`) | on, off, off |

The number starts top right, where DistancePlus puts its own; drag it anywhere (on Ashita, while the settings window
is open).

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

- **xihdui**: with it loaded, xihdui draws the distance in the game's Target window and xirange's own number steps
  aside (xihdui's "Distance in the Target window", xirange's "Controlled by xihdui").
- **DistancePlus** (Windower): both can run, but both show a number; unload one.
- Linux/Wine: untested.
- Like every addon that changes the game, it's outside Square Enix's terms of service. Use at your own risk.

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

- **Nothing happens after `/addon load xirange`:** check the folder is `addons\xirange` (not
  `addons\xirange\xirange` or `addons\xirange-main`).
- **No distance in the Target window:** load xihdui, turn on its "Distance in the Target window", and keep
  xirange's "Controlled by xihdui" on. Without them, xirange shows the number on screen itself.
- **Windower: `//xr status` says "xirange's DLL did not load":** `xirange-<version>-windower.dll` from the zip must
  be in `addons\xirange`, beside `xirange.lua`. Extract the whole zip again (an antivirus program may have held the
  DLL back). Without it, xirange still shows its own number, but not in xihdui's Target window.
- **Ashita: no distance at all, even with a target selected:** update Ashita to its latest version. After a game
  update in November 2026, older copies read the current target from the wrong place (fixed in Ashita's
  `config\ashita\ashita.offsets.ini` on 11 November 2026).
- **The number is in a plain font, not the game's letters:** xirange couldn't read them from your game's files;
  `/xr status` says why.
- **A problem to report:** type `/xr report`, open a [new issue](https://github.com/xirefined/xirange/issues/new/choose)
  and paste it (Ashita: it's on the clipboard, and in `addons\xirange\report.txt`; Windower: attach
  `addons\xirange\data\report.txt`). It holds the versions, your graphics setup and xirange's state, and no paths or
  names (not even your target's).

## Uninstall

`/addon unload xirange` (Windower: `//lua unload xirange`), delete `addons\xirange`, and remove its line from your
Ashita script (Windower: `scripts\init.txt`).

## Build it yourself

In Linux or WSL (Ubuntu: `sudo apt install luajit gcc-mingw-w64-i686 python3`), from a clone at a release tag (main
carries a build number between releases, and the packer refuses it):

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
