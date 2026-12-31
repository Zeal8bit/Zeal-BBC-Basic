# Zeal BBC BASIC asset packer

`packer.bbc` copies a tokenized Zeal BBC BASIC program to a new file and
adds one or more binary assets as `DATA` lines. `packer.bas` is the numbered source
listing for the tool.

## Pack an asset

From a writable ZealOS directory containing `bbcbasic.bin` and the packer,
run:

```text
./bbcbasic.bin packer.bbc
```

You can also load `packer.bbc` at the BASIC prompt with `LOAD`, then enter
`RUN`. The packer asks for these values before it copies the player code.

| Prompt | Example | What to enter |
| --- | --- | --- |
| Input BBC program | `show.bbc` | A tokenized program saved with `SAVE` |
| Asset file | `push.zsf` | Any binary file, including a sprite, map, sound, or font |
| New BBC program | `show-packed.bbc` | A fresh output filename |
| First DATA line | `9000` | A line after the last existing line, or 0 to use the next available line |
| Encoding | `0` | 0 for hexadecimal or 1 for compact run-length encoding in Base64 |

The packer prints each asset's starting line and byte count. At **Next
asset**, enter another file and its starting line to append it to the same
program. Press Enter at an empty **Next asset** prompt to close the file
and verify its size. The same encoding applies to each asset in that run.
If a later filename or line number is invalid, enter it again at **Next
asset**.

If packing stops after creating the output, discard the incomplete copy and
retry with a fresh name. The utility checks for an existing output before
opening the inputs. Use a writable directory where you can read existing
files and keep the input files unchanged while packing.

## Read the packed bytes

In hexadecimal mode, the specified line contains a single number, the
asset's byte count. Subsequent lines each have one quoted hexadecimal
string for up to 32 bytes of the asset. An empty asset has just the count line. For example, packing
three bytes at line 9000 would add these lines:

```basic
9000 DATA 3
9001 DATA "007FFF"
```

The game must use those lines in its loader. For example, the following
program can read an asset of up to 1,024 bytes packed at line 9000. Save the
program as a `.bbc`, pack the asset into it, and run the resulting `.bbc`.

```basic
10 DIM asset% 1023
20 RESTORE 9000
30 READ size%
40 IF size%<0 OR size%>1024 THEN PRINT "Asset does not fit":END
50 IF size%=0 THEN PRINT "Empty asset":END
60 hex$="0123456789ABCDEF":offset%=0
70 REPEAT
80 READ chunk$
90 IF LEN(chunk$)<>2*FNmin(32,size%-offset%) THEN PRINT "Bad asset chunk":END
100 FOR i%=1 TO LEN(chunk$) STEP 2
110 high%=INSTR(hex$,MID$(chunk$,i%,1))-1
120 low%=INSTR(hex$,MID$(chunk$,i%+1,1))-1
130 IF high%<0 OR low%<0 THEN PRINT "Bad hex digit":END
140 asset%?offset%=16*high%+low%
150 offset%=offset%+1
160 NEXT
170 UNTIL offset%=size%
180 PRINT "Loaded ";size%;" bytes. First byte ";asset%?0
190 END
200 DEF FNmin(a%,b%)
210 IF a%<b% THEN =a%
220 =b%
```

`RESTORE 9000` positions BASIC's shared `DATA` pointer at the count. The
first `READ` takes the count. Each later `READ` gets one string and advances
the pointer, so you don't need to calculate each payload line number. To
load another asset, use its reported first line with `RESTORE` and read its
count before decoding. If the game also uses `READ` for level or gameplay
data, explicitly `RESTORE` to that data before resuming those reads.

Instead of buffering a whole asset, a game can decode one chunk at a time
and feed the bytes to its sprite, map, sound, or font loader. Existing games
that use `OPENIN` and `BGET#` need an updated loader to use packed assets.

## File layout and size

The packer scans the original program's record lengths, line numbers, and
terminators. It copies the original records byte-for-byte, then writes the
new records and the final `00 FF FF` end marker. It handles the Zeal Z80 BASIC
record format. Each record has a one-byte length, a little-endian line number,
a tokenized statement, and an LF terminator.

For a nonempty compact asset the first line contains two numbers, the
negative original byte count and the compressed byte count. Read the
following strings as Base64 chunks of up to 48 compressed bytes each.
After Base64 decoding, bytes other than 255 are literal. Byte 255
introduces a one-byte repeat count and the byte to repeat. The count is
1–255, so a literal 255 is represented by `FF 01 FF`. The last Base64
chunk uses `=` padding as needed. See [packed Dock Shift](../examples/gfx/dock-shift/dock-pack.md)
for a game that reads compact data. Its editor files are packed individually
on Zeal.

The utility streams the input and builds one asset chunk at a time.
Zeal BASIC reads and writes a byte at a time, so larger copies on TF can take
several minutes.
At runtime the packed `.bbc` still has to fit in BASIC memory, with space left
for variables, decoded bytes, and the stack. Hex takes two program bytes per
asset byte, plus the `DATA` line overhead. Compact mode uses four Base64 characters per three compressed bytes, plus line overhead and final padding. For large assets, leaving them in
separate files can reduce program memory use.

To rebuild the tool after editing its source, start BASIC and enter:

```basic
LOAD$ "packer.bas"
SAVE "packer-new.bbc"
```
