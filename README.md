# xirange

The distance to your target for FINAL FANTASY XI on Ashita v4, drawn in the game's own Target window, right of its
title, in HD letters (with [xihdui](../xihdui), formerly hdui, 0.12.38 or later), and coloured for what you can do from where you stand.
It does what Windower's DistancePlus (Sammeh) does, written for Ashita from scratch, with a calibration log on top.

## Features

- **Distance** to your target to 0.01 yalm (a test mode shows 12 decimals).
- **Model sizes**: every range check adds your model size and the target's, as the game measures reach.
- **Colour modes**:
  - Bow, Crossbow, Gun: blue for True Shot, green for Square Shot, yellow in reach, white out of reach.
  - Magic (20 yalms) and Ninjutsu (16.1 yalms): green in casting range, white too far.
  - Plain: white.
- **Mode from your job**: WHM, BLM, RDM, BRD, SCH, GEO magic; COR gun; NIN ninjutsu; RNG from its ranged weapon
  (archery: bow; marksmanship: crossbow with bolts, gun with bullets); others plain. Checked again on every job
  change. Or set one yourself.
- **Ability list**: your job abilities, pet commands, Blood Pacts and Steps that act on a target, green when the
  target is in reach. Their ranges are the game's own (read through Ashita's resource manager).
- **Pet distance** (BST, SMN; not DRG's wyvern): green within a pet command's 4-yalm reach.
- **Height** between you and the target: green far enough above or below to stay out of a ground area, red when not.
- **Calibration log**: each of your ranged hits is logged with what the game said of it ("strikes true", "hits
  squarely", or a plain hit) and how far the target was; `/xr learn` reads it back, and the bands can be set from it.
- **Where the target was let go**: `/xr status` lists the distances at which targets were dropped while still there.
  The largest of them is where the game drops a target by itself (see "Open questions").

In the Target window the number goes right of the title, left of it, or (Auto, the default) right but left while the
game draws an icon there, such as a player's "?" (the side needs xihdui 0.12.39 or later). Its height, size and place are
settings too. Without xihdui (or with its menus off), a font of its own shows the number (drag it to move it).

## Commands

| Command | |
|---|---|
| `/xr` | the settings window |
| `/xr status` | the target, sizes, mode, where the number is drawn, targets let go |
| `/xr mode <auto\|bow\|xbow\|gun\|magic\|ninjutsu\|plain>` (or `/xr bow`, ...) | the colour mode |
| `/xr pet`, `/xr height`, `/xr abilities` (`/xr ja`) `[on\|off]` | the extra lines |
| `/xr decimals <0..12>`, `/xr maxdecimal` | digits after the point |
| `/xr learn` | what your logged ranged hits say |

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
| Abilities' ranges | per ability | the game's own tables, through Ashita's `GetAbilityRange` (DistancePlus scales the game's range index by a table of its own; Ashita reads the true range) |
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
the defaults until checked in game: the plan is to shoot from a range of distances with each weapon, then
`/xr learn` shows where each kind of hit was seen (less both sizes), and the bands can be set from that in the
settings window (Ranged tab).

## Open questions (to check in game)

- **Height's sign**: xirange takes Ashita's Z (the game's vertical) as running down, so a target above you shows a
  positive height. Check with `/xr status` below a target that is clearly higher.
- **Where the game drops a target by itself**: no public source found. Walk away from a target until the game lets
  it go, a few times; `/xr status` lists the distances (the largest first).
- **Model size**: Ashita's entity `ModelSize` is used (DistancePlus uses Windower's `model_size`, which reads the
  same field as far as known). `/xr status` shows both sizes.
- **Short and long bows**: one band for both, as in DistancePlus; the log will show whether they differ.

## Install

Needs [Ashita v4](https://www.ashitaxi.com/); for the number in the Target window, [xihdui](https://github.com/petreman/xihdui)
0.13.0 or later (without it xirange shows the number in a font of its own).

1. Download `xirange-<version>.zip` from the [releases](https://github.com/petreman/xirange/releases).
2. Extract it into your Ashita folder (the one with `addons` and `scripts` in it): it lands in `addons\xirange`.
3. In game, `/addon load xirange`, or put that line in your Ashita script to load it at start-up. `/xr` opens the
   settings.

From source:

```
tools\install.ps1 [-Ashita <ashita folder>]
```

runs the tests (LuaJIT in WSL) and copies the addon to `ashita\addons\xirange`. `bash tools/release.sh` (in WSL)
runs the tests and packs `build/release/xirange-<version>.zip`, the file to attach to a GitHub release tagged
`v<version>`.

## Files

- `addon/xirange/xirange.lua`: events, commands, drawing.
- `addon/xirange/xr_core.lua`: the numbers and rules (no Ashita calls).
- `addon/xirange/xr_ui.lua`: the settings window.
- `addon/xirange/xr_hdui.lua`: finds xihdui's DLL among the game's modules and gives it the text (`hdui_targettext`).
- `tests/test_core.lua`, `tests/test_addon.lua`: the rules, and the addon under a stand-in Ashita.

## How AI was used

- **Code: AI-written.** All of xirange's code, and its xihdui drawing call, was written by Claude (Anthropic's Claude
  Code), directed, checked in game and approved by the project's author.
- **Numbers: not AI-made.** Every range above is from the source named beside it, or from the game itself.
- **No art.** xirange draws text only, in xihdui's letters or a system font.
