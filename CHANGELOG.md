# Changelog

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
