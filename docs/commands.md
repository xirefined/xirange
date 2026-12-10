# xirange: every command and setting

Back to the [README](../README.md). `/xirange` works in place of `/xr`. On Windower, type `//xr` (it has no settings
window, no report on the clipboard and no update check: see below).

## Commands

| Command | What it does |
|---|---|
| `/xr` | open or close the settings window (on Windower: the status, as `//xr status`) |
| `/xr help` | the main commands, in one line |
| `/xr status` | the build running and when it loaded (`0.4.0, loaded at 10:41.`), then a few short lines: your target and its distance, where the number shows (`Shown: in xihdui's Target window.`), and anything that isn't working |
| `/xr status all` | the same, then everything a bug report needs: the mode, your job, both sizes and the height, the target's claim, the indexes the game gives, the last error, how many of your abilities are on the list, the targets let go (largest first); on Windower also what is drawn (`drawn:`) |
| `/xr report` | copy a bug report (versions, your graphics setup, xirange's state and settings; no paths or names, not your target's) to the clipboard and save it to report.txt |
| `/xr mode <auto\|bow\|xbow\|gun\|magic\|ninjutsu\|plain>` | choose the colours |
| `/xr auto`, `/xr bow`, `/xr xbow`, `/xr gun`, `/xr magic`, `/xr ninjutsu`, `/xr plain` | the same, shorter |
| `/xr pet [on\|off\|toggle]` | your pet's distance (alone: says whether it's shown) |
| `/xr height [on\|off\|toggle]` | the height between you and the target |
| `/xr abilities [on\|off\|toggle]` (or `/xr ja`) | your abilities that reach the target |
| `/xr decimals <0..12>` | digits after the point |
| `/xr maxdecimal` | switch between 12 digits and 2 |
| `/xr learn` | where your ranged hits struck true or squarely so far |
| `/xr list [group]` | every setting and its value (groups: distance, overlay, more, ranged) |
| `/xr get <name>` | what a setting does, what it takes and its default |
| `/xr set <name> <value>` | set one (`/xr set ov_size 2`, `/xr set font Segoe UI`, `/xr set gun.sq_hi 7`; a name with spaces needs no quotes, and quotes round it are taken off) |
| `/xr reset <name>` | put one back to its default (`/xr reset all`: every one) |
| `/xr update [on\|off\|now]` | the check for a newer xirange on GitHub (once a day; it only tells you): on, off, or check now |

## The colours

- **Auto**: from your job. Mage jobs (WHM, BLM, RDM, BRD, SCH, GEO): magic. COR: gun. NIN: ninjutsu. RNG: from the
  ranged weapon (bow, crossbow with bolts, or gun). Other jobs go by their support job the same way. Otherwise
  plain.
- **Bow, crossbow, gun**: blue for True Shot, green for Square Shot, yellow in reach, white out of reach.
- **Magic**: green within 20 yalms and both sizes. **Ninjutsu**: green within 16.1 yalms and both sizes.
- **Plain**: white.
- With "Only for what you can act on" (on unless you turn it off): ranged and ninjutsu colours only on monsters you
  can fight (alive, and not claimed by another party). Magic colours on those and on players, party members, trusts
  and pets, and on a dead player (Raise). The Abilities list shows an ability green only on a target it can be used
  on. Other targets, such as NPCs and doors, are white.

## Every setting by name

What `/xr list`, `/xr get` and `/xr set` take. On/off settings also take `toggle`.

<!-- settings: made by tools/gen_commands.lua from xr_settings.lua; edit it there -->

| Name | Takes | Default | What it does |
|---|---|---|---|
| `mode` | auto, bow, xbow, gun, magic, ninjutsu, plain | auto | The colours: auto (from your job), bow, xbow, gun, magic, ninjutsu or plain. |
| `decimals` | a whole number from 0 to 12 | 2 | Digits after the point. 2 is a hundredth of a yalm; 12 is a test mode. |
| `by_kind` | on or off | on | Colours only for what you can act on (a monster you can fight; for magic, players and pets too). Off: every target is coloured. |
| `by_xihdui` | on or off | on | Controlled by xihdui: while xihdui shows the distance in the Target window, no overlay of xirange's own. |
| `ov_font` | game, system | game | The overlay's letters: game (the game's own, read from your game's files) or system (a font installed in Windows). |
| `ov_size` | a number from 0.5 to 4 | 1.5 | The game's letters' size: 1 is the size of the names in the game's menus. |
| `ov_x` | a whole number from 0 to 7680 | 0 | Where the number ends, from the screen's left edge, in screen pixels (0 with ov_y 0: placed for you). |
| `ov_y` | a whole number from 0 to 4320 | 0 | The number's top, from the screen's top edge, in screen pixels. |
| `ov_bg` | on or off | on | A black box behind the on-screen number, to read it over bright ground (as DistancePlus has). Not in the Target window. |
| `ov_bg_opacity` | a number from 0 to 1 | 0.7 | How solid the box behind the number is: 1 solid, 0 none. |
| `ov_bg_color` | a colour as RRGGBB (six hex digits: 000000 black, FFFFFF white) | 000000 | The box's colour, as RRGGBB (000000 black, 202040 a dark blue). |
| `ov_bg_pad` | a whole number from 0 to 12 | 2 | The box's margin round the number, in the game's interface units. |
| `font` | a name | Arial | The system font's name (Arial, Segoe UI...), for ov_font system. |
| `font_size` | a whole number from 8 to 96 | 32 | The system font's height, in screen pixels. |
| `bold` | on or off | on | The system font in bold. |
| `italic` | on or off | off | The system font in italics. |
| `outline` | a whole number from 0 to 6 | 2 | An outline round the system font's letters, this wide (0: none). On Ashita its width is Ashita's own: any number above 0 is on. |
| `outline_color` | a colour as RRGGBB (six hex digits: 000000 black, FFFFFF white) | 000000 | The outline's colour, as RRGGBB. |
| `show_pet` | on or off | on | Your pet's distance. Green within a command's reach (BST, SMN). Not for DRG's wyvern. |
| `show_height` | on or off | off | How far the target is above you. Green when far enough to avoid a ground area; red when not. |
| `show_abilities` | on or off | off | Your abilities that act on a target, green when it is in reach. |
| `panel_x` | a whole number from 0 to 7680 | 0 | Where the pet, height and ability lines start, from the screen's left edge (0 with panel_y 0: placed for you). They can be dragged. |
| `panel_y` | a whole number from 0 to 4320 | 0 | The top of the pet, height and ability lines, from the screen's top edge. |
| `log_hits` | on or off | on | Log your ranged hits (what the game said, how far the target was) to calib.csv, for /xr learn. |
| `bow.true_lo`, `bow.true_hi`, `bow.sq_lo`, `bow.sq_hi`, and the same for `xbow.` and `gun.` | a number from 0 to 25 | DistancePlus's | the True Shot and Square Shot bands, in yalms before both sizes are added; each stops at its other end |

<!-- /settings -->

## The settings window (Ashita)

Every setting has a tooltip. Settings are kept per character in `config\addons\xirange\<character>\` in your Ashita folder.

**Distance**
- Colours: the mode, as above. With Auto, the mode in use now is shown under it.
- Digits: digits after the point (2 is a hundredth of a yalm).
- Only for what you can act on: as under The colours. Off: every target is coloured.
- Controlled by xihdui: on, xihdui decides. With its "Distance in the Target window" on, it shows the number there
  and xirange's own number steps aside. Off: xirange always shows its own.
- Overlay: xirange's own number, in the game's letters (Size 1 is the size of the names in the game's menus) or a
  system font (its name, size, bold, italics and outline). Black box behind it: on by default, with its colour, how
  solid it is and its margin. Right end and Top
  place it; or drag it while the settings window is open and you have a target.

**More**
- Pet's distance, Height and Abilities on or off. They show in a small window you can drag; it stays
  where you leave it, for each character (`panel_x`, `panel_y`). With Abilities on, the
  list of your abilities and their reach.

**Ranged**
- True Shot and Square Shot bands for bow, crossbow and gun, in yalms before both sizes are added (the defaults
  are DistancePlus's). Back to the defaults resets one weapon.
- Log my ranged hits: keeps each ranged hit, what the game said of it and the distance, in `calib.csv`.
- What the hits say: the distances each kind of hit was seen at (the same as `/xr learn`), to set the bands from.

**Status**
- The mode, the target, its distance, both sizes, the height, and where the number shows.

## On Windower

- Commands are `//xr` (`//xirange` too). There is no settings window: every setting above has its name, and
  `//xr set` changes it. Settings are kept per character in `Windower\addons\xirange\data\settings.xml`.
- The number starts where DistancePlus puts its own (top right). Drag it with the mouse, or set `ov_x` and `ov_y`;
  the pet, height and ability lines can be dragged too, and stay where they're left (`panel_x`, `panel_y`).
- `//xr report` saves what a bug report needs to `data\report.txt` (no paths or names in it); there is no clipboard copy and no
  update check.
- With xihdui loaded, the distance sits in its Target window, as on Ashita (`by_xihdui`). xirange's Windower DLL,
  `xirange-<version>-windower.dll`, shares it; it comes in the zip.
