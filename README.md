# xirange

An Ashita v4 addon for FINAL FANTASY XI that shows how far away your target is, right in the game's own Target
window, and colours the number so you can tell at a glance whether you're in range.

Shooting? The number turns blue where your shots strike true, green where they hit squarely. Casting? It's green
while you're in casting range. It can also list which of your abilities reach the target, how far your pet is, and
whether you're high or low enough to stay out of a ground attack.

If you've used Windower's DistancePlus, xirange does the same for Ashita.

## What it shows

- **Distance to your target**, to a hundredth of a yalm, counting your size and the target's as the game does.
- **Colours for what you're doing**:
  - Bow, crossbow or gun: blue for True Shot, green for Square Shot, yellow in range, white out of range.
  - Magic: green in casting range. Ninjutsu: the same, for its shorter range.
  - Plain: white.
- **The right colours for your job, on their own**: mage jobs get magic, COR gun, NIN ninjutsu; RNG goes by its
  ranged weapon. It switches when you change jobs, or pick one yourself.
- **Your abilities** that act on a target, green when it's in reach (their ranges come from the game).
- **Your pet's distance** (BST, SMN), green within command range.
- **Height** between you and the target: green when you're far enough above or below to avoid a ground attack.

The number sits beside the Target window's title. You can put it on the left or right of the title, or let it move
left by itself when the game shows an icon there. You can also change its size and height.

## Requirements

- [Ashita v4](https://www.ashitaxi.com/).
- For the number inside the Target window: [xihdui](https://github.com/petreman/xihdui) 0.13.0 or later. Without
  it, xirange still works and shows the number on its own on screen, where you can drag it.

## Install

1. Download `xirange-<version>.zip` from the [releases](https://github.com/petreman/xirange/releases).
2. Extract it into your Ashita folder (the one with `addons` and `scripts` in it): it lands in `addons\xirange`.
3. In game, `/addon load xirange`, or put that line in your Ashita script to load it at start-up. `/xr` opens the
   settings.

## Commands

`/xr` and `/xirange` do the same.

| Command | |
|---|---|
| `/xr` | open the settings window |
| `/xr status` | what xirange sees right now |
| `/xr mode <auto\|bow\|xbow\|gun\|magic\|ninjutsu\|plain>` (or `/xr bow`, ...) | choose the colours (auto: from your job) |
| `/xr pet`, `/xr height`, `/xr abilities` `[on\|off]` | show or hide the extra lines |
| `/xr decimals <0..12>` | digits after the point |
| `/xr learn` | where your ranged shots struck true or squarely so far |

## Settings

Everything is in the settings window (`/xr`), saved per character:

- **Distance**: the colour mode, digits, where the number goes in the Target window (side, height, size).
- **More**: pet distance, height and the ability list on or off.
- **Ranged**: the True Shot and Square Shot ranges for each weapon, if you want to fine-tune them from your own
  shots (xirange keeps a log of where your shots landed; `/xr learn` reads it).
- **Status**: what xirange sees right now.

## Good to know

- **Game updates** can change how the game draws its windows. If the number ever stops showing in the Target
  window, xirange shows it on its own on screen until it's updated.
- **Square Enix's terms**: third-party tools such as Ashita and its addons are not allowed by Square Enix's terms of
  service. Use them at your own risk.

## Licence and credits

xirange is under the MIT licence ([LICENSE](LICENSE)). Its ranges come from Sammeh's DistancePlus for Windower,
used under its BSD licence ([LICENSE-DistancePlus.txt](addon/xirange/LICENSE-DistancePlus.txt)); no code of it is
used. xirange's code was written by Claude (Anthropic's Claude Code), directed and checked in game by its author.

How it works, where every number comes from, and how to build it: [TECHNICAL.md](TECHNICAL.md).
