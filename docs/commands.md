# xirange: every command and setting

Back to the [README](../README.md). `/xirange` works in place of `/xr`.

## Commands

| Command | What it does |
|---|---|
| `/xr` | open or close the settings window |
| `/xr status` | what xirange sees right now: mode, job, sizes, where the number shows, targets let go |
| `/xr report` | copy a bug report (versions, your graphics setup, xirange's state and settings; no paths or names, not your target's) to the clipboard and save it to report.txt |
| `/xr mode <auto\|bow\|xbow\|gun\|magic\|ninjutsu\|plain>` | choose the colours |
| `/xr auto`, `/xr bow`, `/xr xbow`, `/xr gun`, `/xr magic`, `/xr ninjutsu`, `/xr plain` | the same, shorter |
| `/xr pet [on\|off\|toggle]` | your pet's distance (alone: says whether it's shown) |
| `/xr height [on\|off\|toggle]` | the height between you and the target |
| `/xr abilities [on\|off\|toggle]` (or `/xr ja`) | your abilities that reach the target |
| `/xr decimals <0..12>` | digits after the point |
| `/xr maxdecimal` | switch between 12 digits and 2 |
| `/xr learn` | where your ranged hits struck true or squarely so far |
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

## The settings window

Every setting has a tooltip. Settings are kept per character in `ashita\config\addons\xirange`.

**Distance**
- Colours: the mode, as above. With Auto, the mode in use now is shown under it.
- Digits: digits after the point (2 is a hundredth of a yalm).
- Only for what you can act on: as under The colours. Off: every target is coloured.
- Controlled by xihdui: on, xihdui decides. With its "Distance in the Target window" on, it shows the number there
  and xirange's own number steps aside. Off: xirange always shows its own.
- Overlay: xirange's own number, in the game's letters (Size 1 is the size of the names in the game's menus) or a
  system font (its name, size and bold). Right end and Top place it; or drag it while the settings window is open
  and you have a target.

**More**
- Pet's distance, Height and Abilities on or off. They show in a small window you can drag. With Abilities on, the
  list of your abilities and their reach.

**Ranged**
- True Shot and Square Shot bands for bow, crossbow and gun, in yalms before both sizes are added (the defaults
  are DistancePlus's). Back to the defaults resets one weapon.
- Log my ranged hits: keeps each ranged hit, what the game said of it and the distance, in `calib.csv`.
- What the hits say: the distances each kind of hit was seen at (the same as `/xr learn`), to set the bands from.

**Status**
- The mode, the target, its distance, both sizes, the height, where the number shows, and the distance ximap is
  tracking.
