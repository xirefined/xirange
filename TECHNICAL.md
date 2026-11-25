# xirange: technical notes

How xirange works, where its numbers come from, what is still to check, and how to build, test and release it. For
what it does and how to install it, see [README.md](README.md).

## How it works

- Each frame xirange reads your target (Ashita's target manager: the main target, index 1 while choosing a
  sub-target, else index 0), its distance (the entity's distance, squared, centre to centre: its square root is
  shown), both model sizes (the entity's `ModelHitboxSize`), the height between you (the entities' Z), your job and pet.
- The colour comes from the mode (see the rules below); the mode from your main job, checked again on every job change.
  A main job with no mode of its own takes its support job's (DistancePlus reads only the main job; this is xirange's own).
  RNG's mode is from the ranged slot: an archery weapon (skill 25) is a bow; a marksmanship one (26) a crossbow when
  the ammunition's name has "Bolt" in it, else a gun (the gear looked at twice a second, and only for RNG).
- **xirange measures, others draw** (0.2.0): each frame it writes its numbers to a shared block (below). xihdui can
  draw your target's distance in the game's Target window from it (xihdui's own setting), ximap the distance to the
  entity it tracks (it writes the entity's index to the block, xirange answers in it).
- **Controlled by xihdui** (the default): xirange asks xihdui whether it is drawing the distance in the Target window
  (`unsigned hdui_targetrow(void)`: frames since it last did), finding xihdui's DLL among the game's loaded modules
  (`xihdui-<version>.dll` or `hdui-<version>.dll`; a running game keeps older copies loaded, never freed). Every
  copy that can say is asked whether it shows the distance (`int hdui_distance_on(void)`, xihdui 0.14.14 and later: 0 from
  one switched off), and the one that does is asked when it last drew it: it is not always the newest (an older version put
  back, the newer copy still loaded; only the newest was asked until 0.2.15, and the number came up on screen too). Of those
  that cannot say, the newest (the highest version in its name, number by number): an older one is switched off, its count
  stopped where it was. The modules are looked through every 10 s; while the copy asked says no, they are also
  counted 4 times a second, and looked through at once when there are more (a reload's new copy, asked at once
  rather than up to 10 s on, while the old one says off). While it is, xirange draws nothing; when it has not for 0.3 s (its setting off, its menus
  off, an older xihdui), xirange's overlay shows the number. Off: the overlay always. (Before 0.2.0 xirange had xihdui
  draw the number right of the window's title, through `hdui_targettext` and `hdui_targetside`; it collided with the
  game's icons there and with text on the left. 0.2.0 cleared that text once; 0.2.1 no longer looks for them.)
- **The overlay**: the number's right end and top where the user puts it (drag it while the settings window is
  open). In the game's letters: the sheet "font font" in `ROM\119\51.DAT` (a 256 by 256 DXT3 texture; the names'
  letter cells in its lower half, listed by its records in row order, digits first; the period the small font's,
  4 by 11 at 23,13) is decoded when xirange loads and written as a PNG to `config\addons\xirange\gamefont.png`
  (Ashita's primitives load textures from files; nothing is shipped). Each character is a primitive: a cell drawn at
  half its size times the game's interface scale (as the game draws names in its menus) times the size setting, a
  pixel over the one before; the period at full size; every glyph's ink bottom on the digits'. The game folder is
  found from Ashita's resource manager (`GetFilePath`). If it cannot be read, the system font stands in. In a system
  font: Ashita's fonts, placed by their measured width. Either is written only when the text, colour, place or font
  changes. First placed (when the settings have no place yet, a new character's too) right of the middle, a third of
  the way down.
- **Ability list**: abilities 0x200-0x5FF of Ashita's resources that you have (`HasAbility`, `HasPetCommand`) and
  that act on a target (not on yourself alone), read 2 s after a job change (the game sends the new job's abilities a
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
  colour at 24 (ARGB), text at 28 (24 bytes, NUL-terminated, as the user set the digits); ximap's request:
  track_req at 52 (written by ximap: an entity index, 0 none); the answer: track_index at 56, distance at 60, colour
  at 64 (white), text at 68; flags at 92 (bit 0: "Controlled by xihdui"); size at 96 (0.2.5 and later: the bytes laid out, 100;
  0 from an older xirange, read as 96). This is the layout's one reference (xihdui and ximap read it; the shared
  notes mirror it). Fields are only added at the end, size growing with them and version staying 1; moving,
  resizing or removing one bumps version. A reader checks magic, version 1, and that size covers what it reads.
- **Targets let go**: when your target goes to none while the entity is still there (the same server id, HP above
  0, you in the same zone), its last distance is kept (the last 20); `/xr status` lists the largest first.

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
- **Model size**: Ashita's entity `ModelHitboxSize` is used, the size DistancePlus reads as Windower's `model_size`.
  (Ashita's `ModelSize` was used before 0.2.6: on a test server it read -1.00 for every entity, while the hitbox
  size read 0.40 for a Mithra and 1.10 for a Wild Rabbit.) Not yet compared with retail. `/xr status` shows both sizes.
- **Calibrating on a private server**: LandSandBoat decides True Shot and Square Shot by its own rules (a bow's shot
  "hit squarely" at about 1.3 yalms there, inside DistancePlus's no-bonus range), so only retail hits say what the bands
  are. A shot logs the distance when the game reports it, so moving (or teleporting) while an arrow flies skews it.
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
- `addon/xirange/xr_share.lua`: the shared block.
- `addon/xirange/xr_hdui.lua`: finds xihdui's DLL among the game's modules; whether it is showing the distance.
- `addon/xirange/xr_overlay.lua`, `addon/xirange/xr_gamefont.lua`: the on-screen number; the game's letters read
  from its files.
- `addon/xirange/xiupdate.lua`: the suite's update check (the same file in every suite addon; copied unchanged
  from xihdui, edit it there). Its state is kept in `config\addons\xirange\update.txt`, with `roots.pem` beside it.
- `addon/xirange/xireport.lua`: the suite's bug report, `/xr report` (the same file in every suite addon, with
  `tests/test_xireport.lua`; copied unchanged from xihdui, edit it there). Paths, the Windows user name and your
  character's name are taken out of every line; xirange leaves the target's name and id out itself.
- `tests/test_core.lua`, `tests/test_share.lua`, `tests/test_addon.lua`: the rules (and the game's letters read from
  this PC's game files, when there); xihdui's newest copy and the shared block, Windows stood in for; and the addon
  under a stand-in Ashita.

## How AI was used

- **Code: AI-written.** All of xirange's code was written by Claude (Anthropic's Claude Code), directed, checked in
  game and approved by the project's author.
- **Numbers: not AI-made.** Every range above is from the source named beside it, or from the game itself.
- **No art.** xirange draws text only, in the game's own letters (read from your game's files) or a system font.
