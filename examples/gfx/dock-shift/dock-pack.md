# Dock Shift with embedded assets

Distribute `dock-pack.bbc` by itself to players who already have Zeal BBC
BASIC and a ZVB 1.x. From its directory in ZShell, run:

```text
./bbcbasic.bin dock-pack.bbc
```

`dock-pack.bas` is the full readable listing, including its `DATA` lines.
`dock.bas` and `dock.bbc` are the original disk edition and still use the
separate editor files.

## What changed in the game

Load the original `dock.bbc` and enter `SAVE$ "dock-original.bas"` to export
its listing for comparison. Adding data to that binary alone leaves its disk
loader in place. The packed edition uses the following loader changes.

| Disk edition | Packed edition |
| --- | --- |
| `PROCopen` finds a file and checks `EXT#` | `PROCasset` uses `RESTORE` to select the corresponding file's `DATA` and reads its size |
| `BGET#file%` reads from disk | `PROCasset` uses `READ` to load the compressed file one Base64 chunk at a time |
| File stream or seek to font glyph 32 | `PROCtransfer` copies bytes from consecutive chunks, including the skip over the font prefix |
| `CLOSE#file%` ends a read | `PROCclose` checks that a loader used all the expected bytes |

Compare lines 1400–2190 and 3400–3530 in the two listings. The packed byte
reader is at 4300–4580. The inline Z80 routines at 5000 decode Base64 and
expand runs as the loaders request bytes. The movement rules, controls,
VRAM transfers, and sound sequencer work as in the original. The packed
edition uses byte-sized floor tiles and allocates only the memory each
effect needs.

## Repack the individual editor files on Zeal

Use the [asset packer](../../../tools/packer.md) on ZealOS. Keep
`dock-pack.bas`, `packer.bbc`, and the nine files listed below in a writable
directory on the Zeal. You can edit the assets directly in the suite before
packing. The shipped font uses glyphs through slot 90, so keep at least those
slots and the 1bpp depth. Keep each game's tile IDs and map dimensions intact.

1. Start BBC BASIC. Load the packed source, remove its old data from the
   program in memory, and save a fresh tokenized copy of the player code:

   ```basic
   LOAD$ "dock-pack.bas"
   DELETE 9000,65535
   SAVE "dock-stub.bbc"
   ```

2. Load `packer.bbc` with ordinary `LOAD`, then enter `RUN`. Give it
   `dock-stub.bbc` as the input program, `dock.zts` as the first asset, and
   a fresh name such as `dock-new.bbc` as the output. Use line **9000** and
   encoding **1** for compact data.
3. At **Next asset**, enter each remaining file in order and give it the
   corresponding line number. Press Enter at an empty **Next asset** prompt
   after the last one to close and verify the output.

   | Asset file | First DATA line |
   | --- | ---: |
   | `dock.zts` | 9000 |
   | `dock.ztp` | 9100 |
   | `stencil.zts` | 9200 |
   | `bg1.ztm` | 9300 |
   | `fg1.ztm` | 9400 |
   | `bg2.ztm` | 9500 |
   | `fg2.ztm` | 9600 |
   | `push.zsf` | 9700 |
   | `dock.zsf` | 9800 |

4. Load and run `dock-new.bbc`. To keep a matching readable listing,
   use `SAVE$ "dock-new.bas"` after loading the new binary.

The packer reads each original asset file individually and copies the player
code once. Each asset starts with the negative
original byte count and the compressed byte count, followed by quoted Base64
chunks. The game uses the fixed starting
lines above to find each asset. Packing on a TF card can take several
minutes because BBC BASIC reads and writes files one byte at a time.
