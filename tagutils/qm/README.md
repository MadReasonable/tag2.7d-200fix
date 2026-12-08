# QM 1.31

**George Peace's QM 1.31, a FidoNet echomail and netmail processor for DOS, unaltered.**

An echomail processor, or tosser, moves FidoNet mail between the mail packets that a mailer such as BinkleyTerm sends and receives and the message areas of a BBS.
QM was formerly called QuickMail and QMail, and TagMail's manual names it as the echomail processor its author used: "I use currently use Qmail because of it's speed and ease of use."
QM reads its list of echomail areas from `AREAS.BBS`, and stores messages in Fido-style `*.MSG` folders, one folder for each area.

`qm_131.zip` contains the processor, `QM.EXE`, a version for computers with less memory, `QMLITE.EXE`, the duplicate-message utility `QMDUPES.EXE`, the manual `QM.DOC`, sample configuration files, and `WHATSNEW.TXT`.
The installation section of `QM.DOC` also lists a `READ.ME`, which this archive does not have; the manual was not updated for 1.31.

`qm_131.zip` comes from the `mailers` folder of the 640 Meg Shareware Studio CD-ROM, Volume IV, of 1994, through DiscMaster:
`https://discmaster.textfiles.com/file/2022/The%20640%20Meg%20Shareware%20Studio%20CD-ROM%20Volume%20IV%20%28Data%20Express%29%281994%29.ISO/mailers/qm_131.zip`.
It is not known whether this copy is George Peace's own archive, but it has no added zip comment.

Check the archive against `SHA256SUMS` before you use it:

```
sha256sum -c SHA256SUMS
```

## Installing QM

These steps come from the Installation section of `QM.DOC`.

1. Copy `QM.EXE`, `QM.CFG` and `QM_ROUTE.CFG` into the mailer's folder, such as `C:\BINKLEY`.
2. Edit `QM.CFG` and `QM_ROUTE.CFG` for your FidoNet address and folders.
3. Create `AREAS.BBS` in the same folder, with one line for each echomail area: the area's folder, its echo tag, and the nodes it is exchanged with.
   The echo tag must match the echo tag of the area in TAG's message area editor.
4. Add QM to the batch files that run the board.

## Running QM with TAG

TAG appends the echo tag of each echomail area that a caller posts in to `ECHOTOSS.LOG`, "for processing by an echomail scanner".
QM's `-f` option scans only the areas listed in such a file, which QM's manual calls a "short scan".

For example, the board's batch file could run these commands:

- `QM TOSS` after BinkleyTerm exits with the errorlevel for received mail, to move the new mail into TAG's message areas;
- `QM SCAN -fC:\BBS\ECHOTOSS.LOG` after a caller logs off, to pack the caller's new echomail into BinkleyTerm's outbound folder, then `DEL C:\BBS\ECHOTOSS.LOG`, so that the next scan starts with an empty list.

`QM.DOC` describes the other commands, such as `PACK` for netmail routing, and the errorlevels QM exits with.

## License

QM is free for non-commercial use, under the terms in [LICENSE.md](LICENSE.md).
A for-profit organization that runs it on three or more computers or phone lines at the same time needs written permission from George Peace.
