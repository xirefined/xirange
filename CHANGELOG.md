# Changelog

## 0.2.15 (2026-11-24)

- The distance was also drawn on screen, beside the Target window's, after an older xihdui was put back and loaded while a
  newer copy was still in memory, switched off: every copy is asked now, not only the newest.

## 0.2.14 (2026-11-24)

- `/xr report` lists the addons loaded, and takes out names and folders with spaces whole.

## 0.2.13 (2026-11-23)

- `/xr status` and `/xr report` say the entity numbers as Ashita gives them, and the last error.

## 0.2.12 (2026-11-23)

- A pet's, target's or your own entity index outside the game's table (0x900 entities) counts as none. Ashita read
  past the table for one, and xirange was stopped (access violation in d3d_present, in Ashita's GetDistance).

## 0.2.11 (2026-10-30)

- `/xr report`: what a bug report needs, copied to the clipboard and saved to report.txt: the versions (xirange,
  Ashita, the game's build, Windows or Wine), the CPU, which Direct3D 8 the game runs on, the suite's DLLs loaded,
  `/xr status` (without your target's name or id), the settings, xirange's last warnings and Ashita's last logged
  errors. No paths and no names (xireport.lua, the same in every addon of the suite). GitHub issues open on a form
  asking for it.

- `/xr pet`, `/xr height` and `/xr abilities` alone say whether the line is shown, and change nothing (as `/xh` and
  `/xm` do); `on`, `off` or `toggle` change it. Typing one to see the state had switched it.

## 0.2.10 (2026-10-30)

- Every command says what it did: `/xr pet`, `/xr height` and `/xr abilities` say shown or hidden, `/xr decimals`
  and `/xr maxdecimal` the digits now, a mode its name (From the job, with the mode in use now). A wrong value says
  what the command takes and keeps the setting as it was (`/xr decimals -1` had set 0, `/xr height x` had switched
  it); `/xr mode` alone says the colours in use. Found in the xihdui session's test of every command.

## 0.2.9 (2026-10-30)

- Says in the chat when a newer xirange is out on GitHub (`/xr update [on|off|now]`): checked at most once a
  day, before you are in game or behind a zone's loading screen (the secure connection takes about 0.2 s to set up),
  with GitHub's certificate checked against Windows' trusted roots. It only reads the version number. The same
  check (xiupdate.lua, copied unchanged from xihdui) is in every addon of the suite.

## 0.2.8

- The calibration log keeps every ranged hit's message, not only the three `/xr learn` reads (a critical hit says
  another), so no shot goes missing from it.

## 0.2.7

- `/xr status` says "Controlled by xihdui" is off when it is, instead of "xihdui not loaded" (xihdui was not looked
  for then).

## 0.2.6

- Sizes are read right: the entity's hitbox size (0.40 for a Mithra, 1.10 for a Wild Rabbit), not a field that
  read -1.00 for everyone. Every range had come out 2 yalms short (magic: green only within 18 yalms, not 20 and
  both sizes). Found on the test server.

## 0.2.5

- After xihdui is reloaded, xirange asks its new copy within a quarter of a second. It had kept asking the old,
  switched-off copy for up to 10 s, and drew its own number while the new copy drew the Target window row too.
- The shared block has a size field (at 96; 100 bytes laid out), and its rules are written down in TECHNICAL.md:
  fields only added at the end, the version bumped for any other change. Readers that do not look at it are unaffected.

## 0.2.4

- Unloading or reloading no longer stops with an error (`UnmapViewOfFile`: cannot convert): the shared block is let
  go by the pointer Windows gave, not by the block's own (volatile) one. The error had also kept the settings from
  being saved and the overlay from being taken down; unloading now does each step on its own, so one failing does
  not stop the rest.

## 0.2.3

- "Controlled by xihdui": while xihdui (0.14.14 and later) shows the distance at all, in its Target window row or its
  Network window, xirange draws none of its own number, ever: with a target and no Target window on screen, its
  overlay had stood in. It asks xihdui (`hdui_distance_on`); an xihdui that says it does not show it (its settings
  off) gets the overlay at once. With an older xihdui, as before (by what it drew). Tested.

## 0.2.2

- Auto mode uses your support job when your main job has no mode of its own: a mage support job gives magic, NIN
  ninjutsu, RNG or COR the mode of your ranged weapon (WAR/NIN: ninjutsu; BLM/NIN stays magic).

## 0.2.1

- "Controlled by xihdui" asks only xihdui's newest loaded copy whether it shows the number. An older copy, switched
  off, could answer "just drawn" for good and keep the overlay hidden.
- The overlay is placed on screen for a character's first login too (it stayed at the screen's left edge until
  dragged), and the small panel's first place is kept inside a smaller game window.
- The shared block, found mid-write after a reload, is made whole again, so xihdui and ximap read it.
- An error while drawing no longer stops the frame; the Status tab shows it until a frame goes through.
- Lighter each frame: the gear is read only for RNG (twice a second), the settings saved when a slider or box is let
  go rather than on every change, the on-screen number rewritten only when it changes.
- Targets let go: one that died, despawned (its index taken by another) or was left in another zone is not noted.
- The ability list is read again if reading it failed.
- A ranged band's start can no longer be set past its end.
- With ImGui scaled by another addon (imguiscale), the settings window's widths and first size scale with it, and the
  drag handle over the number keeps the number's size.
- Tidier: the retired title-row call is no longer looked for; comments and TECHNICAL.md brought up to date.

## 0.2.0

- xirange measures; the other addons draw. Each frame it shares your target's distance and colour, and the distance
  to whatever ximap tracks, in a shared block (`Local\xirange_<pid>`; layout in TECHNICAL.md).
- The number is no longer drawn beside the Target window's title (it ran into the game's icons, and, on the left,
  into other text). xihdui will show it inside the Target window under the target's name, as xihdui's own setting;
  xirange's "In the Target window" is now "Controlled by xihdui": while xihdui shows it, xirange draws nothing.
- Otherwise xirange draws the number on screen itself, like other distance addons: drag it where you want it, in the
  game's own letters (read from your game's files when xirange loads) or a system font of your choice. (Before, with
  "In the Target window" off, nothing showed.)
- ximap can show the distance to the entity it tracks: it asks xirange through the shared block.

## 0.1.3

- With the number on the left of the Target window's title, its place can be set: a Gap slider (the room between it
  and the title) takes the place of Right end. (Auto still puts it in xihdui's own place while an icon is there.)

## 0.1.2

- hdui is now xihdui (0.13.0): its DLL, xihdui-<version>.dll, is found as well as the old hdui-<version>.dll, and
  the settings window and /xr status say xihdui.

## 0.1.1

- Side setting (Distance tab): the number right of "Target", left of it, or Auto (right, left while the game draws
  an icon there, such as a player's "?"). Needs hdui 0.12.39.

## 0.1.0

- First version: the distance to your target in the Target window (through hdui 0.12.38's `hdui_targettext`, or a
  font of its own), colour modes (bow, crossbow, gun, magic, ninjutsu, plain) picked from your job, ability list with
  the game's ranges, pet distance, height, a calibration log of your ranged hits (`/xr learn`), the distances targets
  were let go at (`/xr status`), and a settings window (`/xr`).
