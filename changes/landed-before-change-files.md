- The first release published on GitHub: a preview, for testing, and reports are what it is for. What it does is in the
  README ("What you get"); the changes before it are in the sections below (0.4.0 was not published).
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
