# xirange

How far away your target is, for FINAL FANTASY XI on Ashita v4 or Windower 4, coloured so you can tell at a glance whether
you're in range.

## What you get

- The distance to your target, to a hundredth of a yalm, counting your size and the target's as the game does.
- Ranged colours for bow, crossbow and gun: blue where your shots strike true, green where they hit squarely,
  yellow in range, white out of range.
- Magic and ninjutsu colours: green while you're in casting range.
- The right colours for your job on their own, from your support job too (WAR/NIN gets ninjutsu), or pick one.
- Which of your abilities reach the target, your pet's distance, and whether you're high or low enough to dodge a
  ground attack.
- The number wherever you put it, in the game's own letters or a font you choose, on a black box so it reads over
  bright ground (it can be turned off).
- With xihdui loaded (Ashita), the distance sits in the game's Target window, under the target's name.

## Requirements

- [Ashita v4](https://www.ashitaxi.com/) or [Windower 4](https://www.windower.net/)

## Install

### Ashita

1. Download `xirange-<version>.zip` from [Releases](https://github.com/petreman/xirange/releases) (not the green
   Code button).
2. Extract it into your Ashita folder: the one with `ashita-cli.exe`, `addons` and `scripts` in it (on HorizonXI:
   `HorizonXI\Game`). It lands in `addons\xirange`.
3. In game: `/addon load xirange`. To load it every time, add that line to your Ashita script.

### Windower

1. Download `xirange-<version>-windower.zip` from [Releases](https://github.com/petreman/xirange/releases).
2. Extract it into your Windower folder: the one with `Windower.exe` and `addons` in it. It lands in
   `addons\xirange`.
3. In game: `//lua load xirange`. To load it every time, add `lua load xirange` to `Windower\scripts\init.txt`.

## Update

Extract the new zip over your `addons\xirange` folder, then `/addon reload xirange`. Your settings are kept (in
`ashita\config\addons\xirange`, per character).

xirange tells you in the chat when a newer release is out (it checks GitHub at most once a day and only reads
the version number; nothing is downloaded). `/xr update off` turns the check off.

## Use

| Command | What it does |
|---|---|
| `/xr` | open the settings window |
| `/xr status` | what xirange sees right now |
| `/xr report` | copy a bug report to the clipboard |
| `/xr mode <auto\|bow\|xbow\|gun\|magic\|ninjutsu\|plain>` | choose the colours (auto: from your job) |
| `/xr decimals <0..12>` | digits after the point |
| `/xr pet`, `/xr height`, `/xr abilities` `[on\|off]` | show or hide the extra lines |

`/xirange` works in place of `/xr`. Every command and setting: [docs/commands.md](docs/commands.md).

### On Windower

Type `//xr` in place of `/xr`. The number starts where DistancePlus puts its own, top right; drag it anywhere. There
is no settings window: `//xr list` shows every setting and its value, and
`//xr set <name> <value>` changes one (`//xr set ov_size 2`, `//xr set font Segoe UI`). Settings are kept per
character in `Windower\addons\xirange\data\settings.xml`. The distance in the Target window needs xihdui, which is
for Ashita, so on Windower the number is always on screen. There is no update check, and `//xr report` saves the bug report to `data\report.txt` (attach it to the issue).

## Troubleshooting

- **Nothing happens after `/addon load xirange`:** check the folder is `addons\xirange` (not
  `addons\xirange\xirange` or `addons\xirange-main`).
- **No distance in the Target window:** load xihdui, turn on its "Distance in the Target window", and keep
  xirange's "Controlled by xihdui" ticked. Without them, xirange shows the number on screen itself.
- **The number is in a plain font, not the game's letters:** xirange couldn't read them from your game's files;
  `/xr status` says why.
- **A problem to report:** type `/xr report`, open a [new issue](https://github.com/petreman/xirange/issues/new/choose)
  and paste it (it's on the clipboard, and in `addons\xirange\report.txt`). It holds the versions, your graphics setup
  and xirange's state, and no paths or names (not even your target's).

## Uninstall

`/addon unload xirange`, delete `addons\xirange`, and remove the line from your Ashita script.

## Notes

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

  On Windower, add `lua load xiperf`, `lua load xiwide`, `lua load xirange`, `lua load ximap` and `lua load xikeys`
  to `Windower\scripts\init.txt`. xihdui and imguiscale are Ashita only.
<!-- /xirefined:load -->
- Like every addon that changes the game, it's outside Square Enix's terms of service. Use at your own risk.
- Linux/Wine: untested.

## Contributing

Reports, ideas and fixes are welcome: see CONTRIBUTING.md in the [repository](https://github.com/petreman/xirange/blob/main/CONTRIBUTING.md).

## Credits and licence

MIT ([LICENSE](LICENSE)). The code is written with AI (Claude, by Anthropic) and tested in game. The ranges come from Sammeh's DistancePlus for Windower, under its BSD licence
([LICENSE-DistancePlus.txt](addon/xirange/LICENSE-DistancePlus.txt)); none of its code is used. How it works and
how to build it: [TECHNICAL.md](TECHNICAL.md). Changes: [CHANGELOG.md](CHANGELOG.md).
