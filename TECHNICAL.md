# xirange: technical notes

How xirange works, where its numbers come from, what is still to check, and how to build, test and release it. For
what it does and how to install it, see [README.md](README.md).

## How it works

- Each frame xirange reads your target (Ashita's target manager: the main target, index 1 while choosing a
  sub-target, else index 0), its distance (the entity's distance, squared, centre to centre: its square root is
  shown), both model sizes (the entity's `ModelSize`), the height between you (the entities' Z), your job and pet.
- The colour comes from the mode (see the rules below); the mode from your job, checked again on every job change.
  RNG's mode is from the ranged slot: an archery weapon (skill 25) is a bow; a marksmanship one (26) a crossbow when
  the ammunition's name has "Bolt" in it, else a gun.
- **In the Target window**: xihdui (0.12.38 or later; it was called hdui before 0.13.0) exports
  `hdui_targettext(text, argb, dx, dy, size)`. xirange finds xihdui's DLL among the game's loaded modules
  (`xihdui-<version>.dll` or `hdui-<version>.dll`; a running game keeps older copies loaded, switched off, and never
  frees them) and gives every copy with the call the text each frame. xihdui draws it after the window's title
  "Target", in the names' letters as the game draws them in its menus, right-aligned `dx` right of the title's middle,
  smaller if it would reach the title. The call returns the frames since it was last drawn: when xihdui has not drawn
  it for 0.3 s (its menus off, the window hidden), a font of xirange's own shows the number instead.
- **Side** (`hdui_targetside`, xihdui 0.12.39 or later): right of the title, left of it, or right but left while the
  game draws an icon in that spot (a player's "?"). The game draws the icon after the title, so xihdui notes it one
  frame and keeps the text out of its way from the next (a window stays put).
- **Ability list**: abilities 0x200-0x5FF of Ashita's resources that you have (`HasAbility`, `HasPetCommand`) and
  that act on a target (not on yourself alone), read 2 s after a job change (the game sends the new job's abilities a
  little after the job) and again when your pet comes or goes. Each one's range is `GetAbilityRange` (the game's own
  table); in reach when the distance is under that range plus both sizes.
- **Calibration log**: action packets (0x28) of yours with category 2 (a ranged attack finished): the first target's
  first action's message (352 a hit, 576 "hits squarely", 577 "strikes true") is logged with the weapon kind, its item
  id, the distance and both sizes, in `config\addons\xirange\calib.csv`. `/xr learn` gives, for each kind of hit, the
  smallest and largest distance less both sizes (and the 0.1 of a big target): what the bands are made of.
  The packet's layout: byte 4 the data's size, then the actor (32 bits), target count (10), category (4), param (16),
  unknown (16), recast (32); targets from bit 150: id (32), action count (4), then each action: reaction (5),
  animation (12), effect (4), stagger (3), knockback (3), param (17), message (10).
- **Targets let go**: when your target goes to none while the entity is still there, its last distance is kept (the
  last 20); `/xr status` lists the largest first.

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

## Build, test, release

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
