# Dock Shift

![The first cargo bay in Dock Shift](preview.png)

Your loader bot has two cargo bays to clear. Push every amber crate onto a
teal pad. A crate turns teal when it is docked. You can push one crate at a
time. If a crate gets stuck, undo the pushes that trapped it or restart the room.

## Play on Zeal

For a single-file game, use [the packed edition](dock-pack.md) and run
`./bbcbasic.bin dock-pack.bbc`. The instructions below use the disk edition
with separate, editable assets.

Use a ZVB 1.x with ZealOS and the current BBC BASIC port. Copy this folder to
one directory on the Zeal drive, alongside `bbcbasic.bin` from the BASIC
build. In ZShell, change to that directory and start BASIC. For example, if
the folder is at the root of the HostFS drive:

```text
cd H:/dock-shift
./bbcbasic.bin dock.bbc
```

To work from the editable BASIC listing, start `./bbcbasic.bin` without a
filename and enter:

```basic
LOAD$ "dock.bas"
RUN
```

Wait for the BASIC prompt after `LOAD$` before entering `RUN`. Each run reads
the assets in the current ZealOS directory and shows a loading screen.

| Key | Action |
| --- | --- |
| W A S D | Move up, left, down, right |
| U | Undo a move or push. Press repeatedly to go back up to 256 moves |
| R | Restart the room |
| Enter | Advance after clearing a room, or replay after clearing both |
| Q | Return to the BASIC prompt |

The supplied rooms can be cleared in 16 and 62 moves. The HUD keeps your best
score for each room while the game is running.

## Edit the game assets

Open the files in the suite on writable media. After each edit, run the game
again to see or hear the result.

1. **Recolor a crate.** Open `dock.zts` in the Sprite Editor at **8bpp**.
   Load the same-stem palette `dock.ztp`, then paint the crate in slot 6.
2. **Change the push sound.** Open `push.zsf` in the Sound Editor. Edit a
   segment's pitch or duration and press Space to preview. Save as ZSF. The
   game also plays `dock.zsf` when a crate lands on a pad.
3. **Move a wall.** Open either `room1.ztme` or `room2.ztme` in the Tilemap
   Editor with `dock.zts` and `dock.ztp` beside it. Edit the background layer
   and save the editable map. Choose **Edit → Export Raw Pair** and leave the
   foreground empty marker at **255**. Export to new filenames first, then
   copy the pair over `bg1.ztm` and `fg1.ztm` (or `bg2.ztm` and `fg2.ztm`).
4. **Restyle a letter.** Open `stencil.zts` with `stencil.ztp` in the Font
   Editor as a **1bpp game font**. The game reads ASCII slots 32–90 and draws
   them with colors 0 and 7 from `dock.ztp`.

Both rooms are 12×8 cells. Place one robot on the foreground layer and one
crate per pad, up to three crates. Keep tile IDs in order so the maps retain
their meaning. The Sprite Editor numbers slots from one.

| Tilemap ID | Sprite Editor slot | Layer | Use |
| --- | --- | --- | --- |
| 0 | 1 | | Transparent tile |
| 1 | 2 | Background | Deck |
| 2 | 3 | Background | Wall |
| 3 | 4 | Background | Receiving pad |
| 4 | 5 | Foreground | Robot start |
| 5 | 6 | Foreground | Crate start |
| 6 | 7 | | Docked crate, drawn by the game |
| 7 | 8 | Foreground | Floor grate |

## Read the BASIC source

`dock.bas` reads assets with `OPENIN` and `BGET#`. Start at
`PROCtiles` (line 1600), `PROCpalette` (1750), `PROCfont` (1820),
`PROCloadRoom` (1900), or `PROCloadEffect` (3400). MODE 10 uses two hardware
tilemap layers for the board and ZVB sprites for the robot and crates. A small
inline Z80 routine copies staged bytes to video memory. BASIC handles
collisions, undo, the HUD, and ZSF playback. The effects use ZVB voice 3 on a
nominal 60 Hz timeline.
