<div align="center">

# <img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/name-xirange.png" alt="xirange" height="84">

**Shows how far away your target is in FINAL FANTASY XI, coloured by whether you're in range.**

<a href="https://www.playonline.com/ff11us/"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/badge-ffxi.svg" alt="FINAL FANTASY XI"></a>
<a href="https://www.ashitaxi.com/"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/badge-ashita.svg" alt="Ashita v4"></a>
<a href="https://www.windower.net/"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/badge-windower.svg" alt="Windower 4"></a>
<a href="LICENSE"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/badge-mit.svg" alt="License: MIT"></a>

<a href="https://github.com/xirefined/xirange/releases/latest"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/button-download.svg" alt="Download"></a>
<a href="https://xirefined.com/#mod-xirange"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/button-website.svg" alt="Website"></a>
<a href="CHANGELOG.md"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/button-changelog.svg" alt="Changelog"></a>
<a href="https://github.com/xirefined/xirange/issues/new/choose"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/button-bug.svg" alt="Report a bug"></a>

</div>

---

<!-- screenshots: the maintainer adds them here -->

The game doesn't show how far away your target is. xirange shows the distance to a hundredth of a yalm, centre to centre, and colours it by whether your shots, your magic or your ninjutsu reach from there. The colours count both your sizes, as the game does. xirange only reads the game. It changes no game file and no game code.

It has been tested on Windows, with Ashita and with Windower, at 16:9, and in a window at 4:3 and 21:9. Linux and Wine haven't been tested yet.

The code is written by AI (Claude, by Anthropic). The maintainer decides what gets made and what ships. Changes are tested before they ship, and what hasn't been tested yet is listed above. [How AI is used and tested](docs/ai.md)

## What you get

- For a bow, crossbow or gun, the number is blue where your shots strike true, green where they hit squarely, yellow in range and white out of range.
- For magic and ninjutsu, it's green while you're in casting range.
- The colours follow your job, and your support job when your main job has none, so WAR/NIN gets ninjutsu's. With `/xr mode` you pick them yourself.
- Colours show only on a monster you can fight, and for magic on players and pets too. NPCs stay white.
- While you pick a sub-target (a cure on `<stpc>`, say), the number is the distance to the one under the cursor.
- Your pet's distance shows too. Two more lines can be turned on: which of your abilities reach the target, and whether you're high or low enough to dodge a ground attack.
- You can drag the number anywhere. It's in the game's letters or a font you choose, on a black box so it reads over bright ground.
- With [xihdui](https://github.com/xirefined/xihdui) loaded, the distance sits in the game's Target window, under your target's name, and xirange's on-screen number steps aside.

## Requirements

- [Ashita v4](https://www.ashitaxi.com/) or [Windower 4](https://www.windower.net/).
- Like every addon that changes the game, it's outside Square Enix's terms of service: use it at your own risk. Private servers have their own rules for addons, so check yours first.

## Install

### Ashita

1. Download `xirange-<version>.zip` from [Releases](https://github.com/xirefined/xirange/releases). Take the zip under Assets, not the green Code button.
2. Extract it into your Ashita folder, the one with `ashita-cli.exe` in it (on HorizonXI: `HorizonXI\Game`). The files land in `addons\xirange`.
3. Add `/addon load xirange` to your Ashita script, so it loads every time. That's the `.txt` file in Ashita's `scripts` folder that your launcher profile runs (often `default.txt`). If the game is already running, also type `/addon load xirange`.
4. Check it works: target something. The distance shows right of the middle of the screen, a third of the way down. With xihdui, it shows in the Target window instead. `/xr status` names your target and its distance. If nothing shows, see [Troubleshooting](#troubleshooting).

### Windower

1. Download `xirange-<version>-windower.zip` from [Releases](https://github.com/xirefined/xirange/releases).
2. Extract it into your Windower folder, the one with `Windower.exe` in it. The files land in `addons\xirange`: Lua files, and a small DLL that shares the distance with xihdui.
3. Add `lua load xirange` to `Windower\scripts\init.txt`, so it loads every time. If the game is already running, also type `//lua load xirange`.
4. Check it works: target something. The distance shows top right, where DistancePlus puts its number. With xihdui, it shows in the Target window instead. `//xr status` names your target and its distance. If nothing shows, see [Troubleshooting](#troubleshooting).

If you use DistancePlus, keep only one of the two loaded. Both can run, but each shows a number.

## Update

1. Download the new zip.
2. Extract it where you extracted the first one, over the old files.
3. If the game is running, type `/addon reload xirange` (Windower: `//lua reload xirange`). Otherwise the new version loads the next time you start the game.

Your settings are kept. On Ashita, xirange tells you in the chat log when a newer release is out. It checks GitHub at most once a day and reads only the version number. `/xr update off` turns the check off. Windower has no update check.

## Commands

Type `/xirange` or `/xr` on Ashita, `//xirange` or `//xr` on Windower.

| Command | What it does |
|---|---|
| `/xr` | Opens the settings window |
| `/xr status` | The build running and when it loaded, your target and its distance, and where the number shows |
| `/xr status all` | The same, then everything a bug report needs |
| `/xr mode <auto\|bow\|xbow\|gun\|magic\|ninjutsu\|plain>` | Chooses the colours (`auto` picks them from your job) |
| `/xr decimals <0..12>` | Sets the digits after the point |
| `/xr pet`, `/xr height`, `/xr abilities` `[on\|off]` | Shows or hides the extra lines |
| `/xr list`, `/xr get <name>`, `/xr set <name> <value>`, `/xr reset <name>` | Reads or changes any setting by name |
| `/xr report` | Makes a bug report (see [Troubleshooting](#troubleshooting)) |

Windower has no settings window, so `//xr` gives the status there, and `//xr help` lists the main commands. Every command and setting is in [docs/commands.md](docs/commands.md).

## Settings

Settings are kept for each character. On Ashita they're in `config\addons\xirange\<character>\` in your Ashita folder, and on Windower in `addons\xirange\data\settings.xml`.

On Ashita, `/xr` opens the settings window, with a tooltip on every setting. On Windower, `//xr list` shows every setting and `//xr set <name> <value>` changes one, such as `//xr set font Segoe UI`.

To move the number, drag it. On Ashita, the settings window must be open while you drag.

| Setting | Default |
|---|---|
| Colours (`mode`) | auto: from your job and support job |
| Digits after the point (`decimals`) | 2 |
| Colours only on what you can act on (`by_kind`) | on |
| Hide xirange's number while xihdui shows the distance (`by_xihdui`) | on |
| The number's letters (`ov_font`) | the game's |
| Black box behind the number (`ov_bg`) | on |
| Pet's distance, height, abilities (`show_pet`, `show_height`, `show_abilities`) | on, off, off |

## Works with

xirange is part of [xirefined](https://github.com/xirefined), a set of FFXI addons.

<!-- xirefined:load (the same in every xirefined README; xihdui's tools/suite.py checks it) -->
The xirefined addons all work together. If you use several, load them in this order.

On Ashita, in your Ashita script, right after `/load addons` (xihdui first, so the title screen doesn't flicker):

```
/addon load xihdui
/addon load imguiscale
/addon load xiperf
/addon load xiwide
/addon load xirange
/addon load ximap
/addon load xikeys
```

On Windower, in `Windower\scripts\init.txt` (imguiscale is Ashita only):

```
lua load xihdui
lua load xiperf
lua load xiwide
lua load xirange
lua load ximap
lua load xikeys
```
<!-- /xirefined:load -->

## Compared with other addons

| | xirange | [DistancePlus](https://docs.windower.net/addons/distanceplus/) (Windower) | [distance](https://github.com/AshitaXI/Ashita-v4beta/blob/main/addons/distance/distance.lua) (Ashita) | [rangebox](https://github.com/5chm33/rangebox) (Ashita) |
|---|---|---|---|---|
| Loader | Ashita v4 and Windower 4 | Windower | Ashita | Ashita |
| Precision | 0.01 (up to 12 places) | 0.01 (up to 12) | 0.1 | ? |
| Counts both models' sizes | yes | yes | no | no |
| Bow, crossbow and gun colours | yes | yes | no | range tiers only |
| Magic and ninjutsu colours | yes | yes | no | fixed tiers |
| Colours from your jobs, support job included | yes | main job only | no | no |
| Which abilities reach, pet distance, height | yes | yes | no | height inside the distance |
| In the game's letters | yes, or a font you choose | no | no | ? |
| In the game's Target window | yes, with xihdui | no | no | no |
| Settings window | Ashita (commands on Windower) | commands | commands | commands |
| Licence | MIT | BSD-3-Clause | GPL-3 | none stated |

DistancePlus is the closest match on Windower, and xirange's ranges come from it.

## Troubleshooting

| What you see | What to do |
|---|---|
| Nothing happens after loading it | The folder must be `addons\xirange`, not `addons\xirange\xirange` or `addons\xirange-main`. Move the files so `xirange.lua` is directly in `addons\xirange`. |
| No distance in xihdui's Target window | Turn on xihdui's **Distance in the Target window** setting, and keep xirange's `by_xihdui` on. Without them, xirange shows the number on screen itself. |
| Windower: **"DLL: didn't load, so xihdui can't show it."** | Extract the whole zip into your Windower folder again, so `xirange-<version>-windower.dll` sits beside `xirange.lua`. Your antivirus may have removed it. Then reload. Until then, xirange still shows its own number. |
| **"Letters: a system font, not the game's."** | xirange couldn't read the letters from your game's files. `/xr status all` says why. |

To report a problem, type `/xr report` and open a [new issue](https://github.com/xirefined/xirange/issues/new/choose). On Ashita the report is on your clipboard, so paste it in. On Windower, attach `addons\xirange\data\report.txt`. The report holds xirange's version, its state and its settings. On Ashita it also holds the game's and Ashita's versions and your graphics setup. It holds no paths or names, not even your target's.

## Uninstall

1. With the game closed, delete `addons\xirange`. On Windower, your settings go with it.
2. Remove its line from your Ashita script (Windower: `scripts\init.txt`).
3. Optional, on Ashita: delete `config\addons\xirange` too. It holds your settings and the update check setting.

## Build it yourself

In Linux or WSL (Ubuntu: `sudo apt install luajit gcc-mingw-w64-i686 python3`), from a clone at a release tag:

```bash
git checkout v<version>
bash tools/release.sh       # tests, Windower's DLL, then build/release/xirange-<version>.zip and -windower.zip
```

The packer refuses main between releases, because changes wait there for the next one. `bash tests/run.sh` runs the tests alone. The ones that read the game's letters need the game's folder in `local.env` (`GAME=`, a WSL path; see `local.env.example`). Without it they are skipped and say so. GitHub builds each release's zips the same way from its tag. More in [TECHNICAL.md](TECHNICAL.md#build-test-release).

## Contributing

Bug reports and pull requests go to the [repository](https://github.com/xirefined/xirange). How to set up and send a change is in [CONTRIBUTING.md](https://github.com/xirefined/xirange/blob/main/CONTRIBUTING.md).

## Credits and licence

MIT ([LICENSE](LICENSE)). The code is written by AI (Claude, by Anthropic). The ranges come from Sammeh's DistancePlus for Windower, under its BSD licence ([LICENSE-DistancePlus.txt](addon/xirange/LICENSE-DistancePlus.txt)). None of its code is used. How it works: [TECHNICAL.md](TECHNICAL.md). Changes: [CHANGELOG.md](CHANGELOG.md).
