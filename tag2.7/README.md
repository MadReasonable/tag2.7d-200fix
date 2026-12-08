# TAG 2.7 archives

**The T.A.G. Team's original archives of T.A.G. BBS 2.7, with the 2.7d and 2.7d2 updates, unaltered.**

This folder has what you need to install TAG 2.7d2, the Y2K maintenance release of 1999 and one of the versions that TAG200 fixes.
The archives are under TAG's own terms, in [LICENSE.md](LICENSE.md), not under TAG200's license.
TAG's installer needs PKUNZIP, which is in the [pkzip](../pkzip) folder.

| Archive | Contents | Source |
|---|---|---|
| `tags27.zip` | 2.7 start-up package, with the installer `INSTALL.EXE` | Simtel |
| `tagm27.zip` | 2.7 program | Simtel |
| `tagd27.zip` | 2.7 documentation | Simtel |
| `tagc27.zip` | 2.7 conversion package, to upgrade a 2.6f or 2.6f1 board to 2.7 | Simtel |
| `tagr27.zip` | Pascal and C record structures of TAG's data files, for writing utilities | Simtel |
| `tagn26d.zip` | Nodelist index compiler, for FidoNet-compatible networks, from 2.6d | Simtel |
| `tagw26.zip` | Dictionary for the message editor's spell checker, from 2.6 | Simtel |
| `tagl0695.zip` | List of TAG boards from June 1995 | Simtel |
| `tagu27d.zip` | 2.7d update | BBS Software Directory |
| `tagu27d2.zip` | 2.7d2 update | BBS Software Directory |

Simtel's copies come from its Coast mirror, at `ftp://sunsite2.icm.edu.pl/pub/coast/msdos/tagbbs/`.
The BBS Software Directory is at http://software.bbsdocumentary.com/IBM/DOS/TAG/.

To check the archives, run `sha256sum -c SHA256SUMS` in this folder.

## Installing TAG 2.7d2

The steps below install a new board, in the order that TAG's start-up guide and the two updates' notes give.
The start-up guide is START27.DOC in tags27.zip, and it has more on each step.
To upgrade an existing 2.6f or 2.6f1 board instead, follow CONV27.DOC in tagc27.zip before the 2.7d and 2.7d2 steps.

1. Install PKZIP and put it on the path, as the [pkzip](../pkzip) folder's README describes.
   TAG's installer runs `PKUNZIP.EXE` to unpack TAG's archives.
2. Make sure `CONFIG.SYS` has `FILES=20` and `BUFFERS=30` or more, as START27.DOC asks.
3. Copy `tags27.zip`, `tagm27.zip` and `tagd27.zip` into one folder, such as `C:\TAGINST`.
   In that folder, run `PKUNZIP TAGS27.ZIP`, then `INSTALL`, and follow its screens.
   The steps below use the installer's default board folder, `C:\BBS`.
4. Install the 2.7d strings.
   Unpack `tagu27d.zip` into an empty folder, copy its `MSTRDEF.TXT` and `TSTRDEF.TXT` into `C:\BBS\AFILES`, and run `TAGSTR` in `C:\BBS`.
   `TAGSTR` compiles the strings into `AFILES\TAGSTR.DAT`.
   2.7d2 uses the 2.7d strings, and its own `TAG.EXE` replaces 2.7d's in the next step.
5. Install 2.7d2.
   Unpack `tagu27d2.zip`, and copy its `TAG.EXE` and `TAG.OVR` into `C:\BBS`, over the installed ones.
6. Fix Runtime error 200, which stops TAG at startup on a fast CPU or in an emulator.
   Either add `TAG200 /tsr` to `AUTOEXEC.BAT`, or run `TAG200 /patch C:\BBS\TAG.EXE` once.
   TAG200 is at https://github.com/MadReasonable/tag2.7d-200fix, and its [README](../README.md) describes both.
7. Install DSZ, the program that TAG runs for its standard file transfer protocols, such as Zmodem.
   Copy `DSZ.COM` into `C:\BBS`, and add `SET DSZLOG=C:\BBS\DFILES\DSZTEMP.LOG` to `AUTOEXEC.BAT`, as START27.DOC asks.
   DSZ is in the [tagutils/dsz](../tagutils/dsz) folder, whose README has its terms.

TAG's terms allow copies of TAG only in its original form.
Never distribute a patched version of TAG.EXE.

## Installing the spell-check dictionary

The dictionary lets callers check a message's spelling with `/SPELL` in TAG's message editor.
TAG works without it, and `/SPELL` then has no dictionary to check against.
`TAGW26.DOC` in `tagw26.zip` gives the two steps.

1. Unpack `tagw26.zip`, and copy its `MAIN.DIC` and `MAINIDX.DIC` into a folder for the dictionary, such as `C:\BBS\DICT`.
2. In TAG's system configuration, under System information and directories, set the Dictionary directory to that folder.

## Installing the nodelist compiler

The nodelist compiler, `NLINDEX.EXE` in `tagn26d.zip`, is only for a board that sends netmail on a FidoNet-style network.
TAG reads the network's raw nodelist directly, through an index file, `NLINDEX.DAT`, which NLINDEX builds.
`NLINDEX.DOC` describes NLINDEX's configuration file in full.
The examples below assume the board uses BinkleyTerm as its mailer, with the nodelist in BinkleyTerm's nodelist folder, `C:\BINKLEY\NODELIST`, as in the sample configuration in TAG's main documentation.
BinkleyTerm 2.60 is in the [tagutils/binkley](../tagutils/binkley) folder of this repository.

1. Choose a folder for the nodelist, such as `C:\BINKLEY\NODELIST`, and put the network's raw nodelist there, such as `NODELIST.123`.
2. In TAG's system configuration, under System information and directories, set the Nodelist directory to that folder.
   TAG looks for `NLINDEX.DAT` and the raw nodelist there.
3. Unpack `tagn26d.zip`, and copy `NLINDEX.EXE` into the nodelist folder.
4. In the nodelist folder, write `NLINDEX.CFG`.
   It names the cost file, in ParseList or FrontDoor format, and the nodelist's domain and path without the extension:

   ```
   Costs C:\BINKLEY\NODELIST\COSTS.CFG
   NodeList FidoNet.Org C:\BINKLEY\NODELIST\NODELIST
   ```

   Optional `IncludeZones` and `IncludeNets` lines limit the index to some zones and nets.
5. In the nodelist folder, run `NLINDEX`.
   It finds the newest `NODELIST.###` itself, so run it again each time a new nodelist arrives.

## The list of TAG boards

`tagl0695.zip` is the June 1995 edition of The T.A.G. Team's monthly list of TAG boards, `TAGL0695.LST`.
Each entry gives a board's name, phone number, modem, hours, sysop and FidoNet node, with the alpha and beta test sites first.
`TAGLIST.ECO` in the archive is the form a sysop sent in to be added to the list.
The list is a record of TAG's history; TAG does not use it.
