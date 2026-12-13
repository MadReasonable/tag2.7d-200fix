# TAG200

**A DOS program that fixes Runtime error 200 in TAG BBS 2.6d to 2.7d2 on fast CPUs and emulators.**

`TAG200.COM` is written in 8086 assembly and requires only DOS 2.0 or higher.
Run `TAG200 /tsr` once before TAG starts, and TAG starts on any CPU.
Or run `TAG200 /patch TAG.EXE` once, and the fix is written into TAG.EXE itself.
Either way, the patch actually fixes the broken code, so the fixed TAG.EXE continues working correctly on slow CPUs, and `Delay()` stays accurate.

`TAG200 /tsr` and `TAG200 /patch` will also fix the utilities that TAG came with, listed in the [Supported utilities](#supported-utilities) section.
`TAG200 /tsr` can fix other programs built with Turbo Pascal 7 which have Borland's standard CRT unit as well.

This repository also has [TAG 2.7](tag2.7)'s original archives and [PKZIP 2.04g](pkzip), which TAG's installer needs, so you can install a TAG BBS from scratch.
The [./tagutils](tagutils) folder has third-party software that TAG needs for file transfers and messaging, and user tools that TAG's start-up guide suggests:

- [DSZ](tagutils/dsz), the file transfer program that TAG runs;
- [BinkleyTerm 2.60](tagutils/binkley), a FidoNet mailer;
- [X00 1.50 and 1.53a](tagutils/x00), the FOSSIL serial port driver that BinkleyTerm needs;
- [QM 1.31](tagutils/qm), an echomail processor, which moves FidoNet mail between BinkleyTerm and TAG's message areas;
- [Blue Wave 2.12](tagutils/bluewave), a QWK reader for callers;
- [TheDraw 4.63](tagutils/thedraw), an ANSI screen editor.

## Why

TAG measures the speed of the CPU each time it starts, and on a CPU faster than TAG's authors expected, the measurement overflows and Turbo Pascal stops TAG at startup:

```
Runtime error 200 at 1B89:0DA5.
```

The address differs from one TAG version to another; this one is from TAG 2.7.
TAG's CRT unit counts how many times a busy loop runs in one 55 ms timer tick, and divides that count by 55 using a 16-bit DIV to compute loops/ms.
After 55 * 65,536 loops per tick, the resulting loops/ms overflows the 16bit max, the CPU raises interrupt 0, and Turbo Pascal's run-time library reports it as Runtime error 200.
A fast CPU, or an emulator such as dosemu2, runs the busy loop that often.

TAG200 works by increasing the number of inner loops inside the main busy loop, so that each time through takes longer, fewer loops fit in a tick, and loops/ms stays within 16 bits.
TAG then computes loops/ms the way it always did, and `Delay()` uses it as before.

## Using TAG200

TAG200 has three options.
An option can start with `/` or `-`, in upper or lower case.

| Command | What it does |
|---|---|
| `TAG200 /tsr` | Stays resident, and fixes TAG and its utilities in memory each time one starts |
| `TAG200 /patch TAG.EXE` | Writes the fix into TAG.EXE or one of TAG's utilities |
| `TAG200 /unpatch TAG.EXE` | Writes the original bytes back into TAG.EXE or one of TAG's utilities |

### Supported utilities

`/tsr` fixes all programs that have TAG's calibration code or Borland's.
`/patch` and `/unpatch` support only TAG.EXE itself and the utilities that TAG 2.6d to 2.7d2 come with:

| TAG version | Utilities | Archive |
|---|---|---|
| 2.6d | `CONV26D.EXE` | `TAGC26D.ZIP` |
| 2.6d | `TAGSTR.EXE`, `MCONFIG.EXE` | `TAGM26D.ZIP` |
| 2.6d | `NLINDEX.EXE` | `TAGN26D.ZIP` |
| 2.6f | `TAGSTR.EXE`, `MCONFIG.EXE` | `TAGM26F.ZIP` |
| 2.6f | `CONV26F.EXE` | `TAGC26F.ZIP` |
| 2.7 | `TAGSTR.EXE`, `MCONFIG.EXE`, `FINDRIP.EXE` | `TAGM27.ZIP` |
| 2.7 | `INSTALL.EXE` | `TAGS27.ZIP` |
| 2.7 | `CONV27.EXE` | `TAGC27.ZIP` |
| 2.7b | `REBUILD.EXE` | `TAGU27B.ZIP` |
| 2.7c | `REBUILD.EXE` | `TAGU27C.ZIP` |

### Other Turbo Pascal programs

Most of TAG's programs use TAG's calibration code from its custom CRT unit.
A program built with Borland's standard Turbo Pascal 7 CRT unit has different calibration code, but it breaks in basically the same way.
`CONV26D.EXE`, the conversion program to 2.6d, is one such program.

`/tsr` fixes both kinds of program, so it also fixes Turbo Pascal 7 programs that have nothing to do with TAG, such as a door or a utility.
`/patch` uses offset tables to match TAG's programs only.

### Choosing /tsr or /patch

Both options fix every supported version of TAG.EXE; they differ in what they leave behind.

`/tsr` leaves TAG.EXE exactly as The T.A.G. Team released it.
It measures the CPU each time TAG starts, so the board keeps working if you move it to another machine or emulator.
It fixes each utility as it starts, so launching it in `AUTOEXEC.BAT` will fix any supported program started in that session.
It uses about 690 bytes of memory, and adds about 0.4 seconds to each start of a program it fixes.
To keep those bytes out of conventional memory, load it into upper memory with `LH TAG200 /tsr`, which needs DOS 5 or later and an upper memory manager such as EMM386.
Run it once after each boot: a second `TAG200 /tsr` prints `TAG200 is already installed.` and changes nothing.

`/patch` needs no resident program and no change to `AUTOEXEC.BAT`.
It changes TAG.EXE, so run it again after you replace TAG.EXE, such as with a TAG update.
It keeps TAG.EXE's date and time, because TAG's patch tool, REBUILD, checks them.
TAG's terms allow copies of TAG only in its original form.
Never distribute a patched version of TAG.EXE.
`/unpatch` restores the original bytes.

If TAG.EXE is already patched, `/tsr` finds no original calibration in it and leaves TAG as it is, so the two options do not conflict.

### Examples

To fix TAG in memory, copy `TAG200.COM` into a folder on the path, and add this line to `AUTOEXEC.BAT`, or to the batch file that starts TAG, before the line that starts TAG:

```
TAG200 /tsr
```

TAG200 prints this line and stays resident:

```
TAG200 installed: it fixes TAG 2.6d to 2.7d2 and its utilities in memory each time they start.
```

To load TAG200 into upper memory, with DOS 5 or later and an upper memory manager, use this line instead:

```
LH TAG200 /tsr
```

To fix TAG.EXE on disk instead, run TAG200 once with the path to TAG.EXE:

```
TAG200 /patch C:\BBS\TAG.EXE
```

TAG200 prints the file name, the TAG version it found, and the result:

```
C:\BBS\TAG.EXE (TAG 2.7d2): patched.
```

From then on, TAG starts normally.

### TAG200 messages

`/patch` and `/unpatch` print the file name, the program and version they found, and the result:

```
C:\BBS\TAG.EXE (TAG 2.7d2): patched.
C:\BBS\TAG.EXE (TAG 2.7d2): already patched; nothing to do.
C:\BBS\TAG.EXE (TAG 2.7d2): original bytes restored.
C:\BBS\MCONFIG.EXE (MCONFIG 2.7): patched.
```

TAG200 exits with an errorlevel that a batch file can check:

| Errorlevel | Meaning |
|---|---|
| 0 | Done |
| 1 | The command line is wrong; TAG200 prints its usage |
| 2 | Nothing to do: the file is already in that state, or the TSR is already installed |
| 3 | The file is not one that `/patch` supports |
| 4 | DOS reported an error, such as a missing or read-only file |

## How it works

TAG sets the number of inner loops, the busy count, to 4.
TAG200 raises the busy count in one of two ways.

`/tsr` PATCHES TAG only in memory, and leaves TAG.EXE unmodified on disk.
When TAG, written in Borland Turbo Pascal, starts, Turbo Pascal's System unit overwrites the interrupt table to point to its own code.
TAG200 detects this process by hooking INT 21h, then searches the program's code for TAG's calibration.
It changes the program only if the calibration and the busy loop both match TAG's, byte for byte, or both match Borland's, so it leaves every other program as it is.
It then runs its own copy of the busy loop for six ticks, takes the fastest measurement, and sets TAG's busy count so that TAG computes about 4,096 loops/ms, 1/16 of the 16bit max.
`Delay()` then runs at most 0.25 ms per second short.
TAG200 only raises the busy count, never below TAG's own 4.
Because the slowdown is pre-computed by the TSR, the actual patch in memory is only the 2 byte update to the busy loop count.

Borland's busy loop has no inner loop, so it has no busy count to raise.
For a program with Borland's calibration, `/tsr` replaces the program's busy loop, in memory, with a call to a loop in the TSR that does have an inner loop, and gives that loop a busy count for the same 4,096 loops/ms.
The program then computes loops/ms itself, as a TAG program does, and `Delay()` stays accurate.

The six ticks of measuring are also a wait.
dosemu2's JIT runs a program about 30% slower for the first 3 to 5 ticks after the program starts.
If the program's calibration ran in those ticks, it would compute a loops/ms that is too low, and `Delay()` would end about 30% early.
After six ticks, the program's calibration runs at a consistent speed.

`/patch` modifies TAG.EXE on disk, so TAG is already fixed before it starts.
It replaces TAG's calibration code with new code which computes the slowdown by measuring the busy loop and, if the resulting loops/ms would overflow the 16bit max, raises the busy count by the number of times it looped and measures again.
The new busy count targets 4,800 loops/ms, roughly 1/14 of the 16bit max.
The targets differ because `/tsr` has room for code that computes the busy count for 4,096 loops/ms, while `/patch` is designed to be as small as possible, so it uses a shortcut which lands close to `/tsr`'s target.
The new code replaces 45 bytes of the original code, and needs to allocate an additional 8 bytes, which TAG200 places where TAG.EXE never runs code: in zero padding at the end of TAG's CRT code or, in 2.6d, 2.6f and 2.7, which lack that padding, over unused code that runs only in protected mode.
`/unpatch` writes TAG's original bytes back.

`/patch` supports TAG.EXE versions 2.6d, 2.6e, 2.6f, 2.7, 2.7b, 2.7c, 2.7d, 2.7d1 and 2.7d2, and the utilities under [Supported utilities](#supported-utilities), and finds each file's code at offsets listed in tables in `TAG200.ASM`.
In every utility, the 8 additional bytes go over the code that runs only in protected mode.
`CONV26D.EXE` is the exception: `/patch` replaces the division in Borland's calibration with code that stores 65,535, the 16bit max, as loops/ms.
Only `Delay()` reads that value, and `CONV26D.EXE` never calls `Delay()`.
2.6c and earlier use an older CRT unit whose calibration cannot overflow, so they need no fix.

`TAG200.ASM` has the details, with comments on every part of the patch.

## Building

`TAG200.COM` is assembled from `TAG200.ASM` with NASM:

```
nasm -f bin -o TAG200.COM TAG200.ASM
```

The program uses only 8086 instructions and DOS 2 functions.

## License

TAG200 is under the MIT license, in [LICENSE](LICENSE).
The archives in [./tag2.7](tag2.7), [./pkzip](pkzip) and each folder of [./tagutils](tagutils) belong to their authors, and each folder's LICENSE.md has their terms.
