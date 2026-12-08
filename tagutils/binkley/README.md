# BinkleyTerm 2.60

**Bit Bucket Software's BinkleyTerm 2.60, a FidoNet mailer, unaltered, for a TAG board that sends netmail.**

BinkleyTerm answers the phone line ahead of TAG, exchanges netmail and files with other FidoNet systems, and passes callers on to TAG.
TAG works without it; a board needs a mailer such as BinkleyTerm only to join a FidoNet-style network.
The tag2.7 README's section on the nodelist compiler assumes BinkleyTerm and its nodelist folder, `C:\BINKLEY\NODELIST`.

BinkleyTerm 2.60, released in April 1996, was the last release by Bit Bucket Software.
It runs on DOS, OS/2 and Windows; this folder has the DOS program.

| Archive | Contents |
|---|---|
| `bdos_260.zip` | The DOS program, `BT.EXE`, its utilities, a sample configuration, and the license, `LICENSE.260` |
| `bdoc_260.zip` | The user manual and the reference manual, as text and as Word files, a glossary, and a sample setup for new users |
| `bsrc_260.zip` | The C source for the DOS, OS/2 and Windows programs, which the license requires alongside the program |

The archives come from these copies:

- `bdos_260.zip` and `bdoc_260.zip` from the Simtel MS-DOS CD-ROM of March 1997, in its `bbs` folder, through DiscMaster:
  `https://discmaster.textfiles.com/file/10845/Simtel-MSDOS-Mar1997-CD1.iso/disc1/bbs/bdos_260.zip` and
  `https://discmaster.textfiles.com/file/10845/Simtel-MSDOS-Mar1997-CD1.iso/disc1/bbs/bdoc_260.zip`.
- `bsrc_260.zip` from the Hobbes OS/2 archive, in `os2/apps/comm/bbs/util`, as mirrored by ftp.sunet.se in November 2014, through DiscMaster:
  `https://discmaster.textfiles.com/file/20213/2014.11.ftp.sunet.se_pub_OS2.tar/ftp.sunet.se/pub/OS2/hobbes/os2/apps/comm/bbs/util/bsrc_260.zip`.

Check the archives against `SHA256SUMS` before you use them:

```
sha256sum -c SHA256SUMS
```

## Installing BinkleyTerm

These steps come from the user manual, `BT-USER.TXT` in `bdoc_260.zip`, which has the full setup.

1. Install a FOSSIL driver, such as X00, which is in the [x00](../x00) folder.
   BinkleyTerm for DOS reaches the modem only through a FOSSIL driver.
   The manual also recommends a video FOSSIL driver, such as VFOS_IBM.
2. Create `C:\BINKLEY`, and unpack `bdos_260.zip` into it.
3. Edit `BINKLEY.CFG`, starting from the sample one in the archive, with your FidoNet address, your modem and your folders.
   To match the tag2.7 README, set its `Nodelist` line to `C:\BINKLEY\NODELIST\`.
4. Run `BT`.

## FidoNet over the internet

FidoNet systems today exchange mail mostly over the internet, with binkp, a protocol for FidoNet mail over TCP/IP that became a FidoNet Technical Standard in 2005.
BinkleyTerm 2.60 speaks only to a modem, so it cannot take part in binkp sessions.

binkd is a binkp mailer.
It runs on Unix-like systems, Windows and OS/2, under the GNU GPL version 2, and its source is at https://github.com/pgul/binkd.
binkd reads and writes the same BinkleyTerm-style outbound folder ("BSO") that BinkleyTerm uses, so on a board in an emulator such as dosemu2, binkd can run on the host and exchange mail through a folder that DOS can see.
An echomail processor on the DOS side, such as QM in the [qm](../qm) folder, then moves the mail between that folder and TAG's message areas.

This folder does not include binkd.

## License

BinkleyTerm is free for non-commercial use, under the terms in [LICENSE.md](LICENSE.md).
A for-profit organization that runs it on four or more computers or phone lines needs written permission from Bit Bucket Software.
