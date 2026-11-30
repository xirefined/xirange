# Changelog

## Unreleased

- The update check costs a frame almost nothing once it is done: whether the release it found is newer than yours
  is worked out once, when it is read or found, not every frame, and whether you are in game is asked only while
  there is something to say (about 2 microseconds less a frame, in each of the suite's addons).
- About half the work each frame: what changes seldom (your job, your size, your pet, the party, the target's kind,
  HP and claim) is read 4 times a second instead of every frame, and the target's distance alone each frame. On
  Windower the target is read once a frame (it was read up to nine times, each a whole table of it). With no target,
  xirange no longer asks xihdui each frame. A new pet, or a target's change of claim or death, shows within a quarter
  second.
- On Ashita, the on-screen number's font and letters are made at the first frame, on the thread that draws, not
  while the addon loads (Ashita loads addons on another thread, and each letter is a texture made from a file).

## 0.4.0 (2026-11-29)

- Links, the update check and the bug report point at the xirefined organisation on GitHub
  (github.com/xirefined/xirange).
- **Windower**: older versions' DLLs (`xirange-<version>-windower.dll`) left in the addon's folder by installing over
  them are deleted as xirange loads; its own is kept.
- `/xr status` (and the Status tab) says "xihdui not showing it" when xihdui is unloaded or its distance setting is
  off (it said "xihdui loaded"), and says the same on Windower as on Ashita; "1 ability", not "1 abilities".
- The height reads +0.00 level with the target, not -0.00.
- For contributors: versions between releases carry a build number (0.3.7.1), raised by `bash tools/release.sh build`
  with each change; `bash tools/release.sh release` makes a release, and the zips are packed only from one
  (CONTRIBUTING.md, "Versions and releases").
- For contributors: AGENTS.md, TECHNICAL.md and CONTRIBUTING.md brought up to today's code (the Windower DLL, the release
  steps, what xirange costs per frame); GitHub's checks build the Windower DLL too.
- For contributors: the suite's release workflow (`.github/workflows/release.yml`: a pushed tag `vX` packs the zips
  on GitHub with `tools/release.sh` and makes the pre-release); the Windower DLL is built the same every time and
  in any folder (no time stamp, a fixed image base), so a zip packed on GitHub holds the same DLL as one packed locally.

## 0.3.7 (2026-11-29)

- **Windower**: with xihdui loaded there, the distance sits in its Target window, as on Ashita, and "Controlled by
  xihdui" (`by_xihdui`) is on Windower too. A small DLL of xirange's own (`xirange-<version>-windower.dll`, in the
  zip) shares the distance with xihdui, as Ashita's ffi does.

## 0.3.6 (2026-11-29)

- **Windower**: the height line had its sign the wrong way round (a target above you read as below, and the colour
  for avoiding a ground area went by that). It now reads as on Ashita: positive when the target is above you.

## 0.3.5 (2026-11-29)

- Asks xihdui through its new names (`xh_targetrow`, `xh_distance_on`): needs the xihdui released with this one.
  Only xihdui's current DLL name is looked for.

## 0.3.4 (2026-11-29)

- ximap measures the distance to the entity it tracks itself now (from 0.30.4), so xirange no longer answers it:
  `//xr track` (Windower, from 0.3.2) is gone, and on Ashita the shared block's tracked-entity fields are left 0
  (the block's layout is unchanged, so xihdui reads it as before). `/xr status` and the Status tab no longer show a
  tracked distance.

## 0.3.3 (2026-11-29)

- **Windower**: only what the game updates is measured (as on Ashita). Windower lists far entities too, with their
  distance frozen where they were last seen, so a far tracked one (from a Wide Scan) showed a distance that no
  longer changed. Now ximap gets no answer for it and shows its own, which follows you.

## 0.3.2 (2026-11-29)

- **Windower**: the distance ximap shows beside the entity it tracks comes from xirange when both are loaded, as on
  Ashita. ximap asks with `//xr track <index>`; xirange answers with `//xm xrdist <index> <text>`. Without xirange,
  ximap measures it itself.

## 0.3.1 (2026-11-28)

- DistancePlus's font settings, for the system font, on Ashita and Windower: `italic`, `outline` (its width on
  Windower; on Ashita on or off, at Ashita's own width) and `outline_color`; and the box behind the number's
  `ov_bg_color` and `ov_bg_pad` (its margin). In the settings window too (Distance tab, Overlay).

## 0.3.0 (2026-11-28)

- **Windower 4**: xirange runs on Windower too, from its own zip (`xirange-<version>-windower.zip`): the same
  distance, colours, pet, height and ability lines, calibration log and `/xr learn`, in the game's own letters or a
  system font. Commands are `//xr`. Windower has no settings window: every setting has a command instead. The
  distance in the Target window (xihdui) and ximap's tracked distance are Ashita's only, as xihdui and ximap are.
- **Every setting by name**, on Ashita too: `/xr list [group]` shows them all, `/xr get <name>` says what one does
  and takes, `/xr set <name> <value>` sets it, `/xr reset <name>` puts it back (`/xr reset all`: every one). Settings that only the window had
  (the overlay's font, size and place, the ranged bands, the calibration log) can now be set by command.
- **A black box behind the number** (on; `ov_bg`, `ov_bg_opacity`), as DistancePlus has, to read it over bright
  ground: behind xirange's own number only, never in the Target window.
- On Windower the number starts where DistancePlus puts its own (top right) and can be dragged with the mouse; the
  pet, height and ability lines sit just under it, and can be dragged too.
- Underneath: the addon is the same code on both loaders (xr_app.lua), reading the game through one small file for
  each (xr_host_ashita.lua, xr_host_windower.lua); its settings are listed once (xr_settings.lua), for the window,
  the commands and both settings files.

## 0.2.18 (2026-11-28)

- "Only for what you can act on" goes further: no colours on a dead monster or one another party has claimed; magic
  colours on pets (yours and other players') and on a dead player (Raise); the Abilities list shows an ability green
  only on a target it can be used on (Provoke on a monster, not on an NPC).
- `/xr status` says what the target is (monster, player, pet, other), whether it is dead or claimed by another party,
  and its claim.

## 0.2.17 (2026-11-28)

- Colours only for what you can act on (a setting in the Distance tab, on): ranged and ninjutsu colours on monsters,
  magic colours on monsters and players (party members and trusts too). NPCs, doors and the like are white. Off, every
  target is coloured, as before and as in DistancePlus.

## 0.2.16 (2026-11-25)

- `/XR` in capitals works.
- `update` says why a check failed (no connection, timed out), not "none published", and switched on it checks the same session.
- `report` lists xikeys.

## 0.2.15 (2026-11-24)

- The distance was also drawn on screen, beside the Target window's, after an older xihdui was put back and loaded while a
  newer copy was still in memory, switched off: every copy is asked now, not only the newest.

## Earlier versions

Earlier changes are in the git history.
