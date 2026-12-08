# X00 1.50 and 1.53a

**Raymond L. Gwinn's X00 1.50 and 1.53a, a FOSSIL serial port driver for DOS, unaltered.**

A FOSSIL driver gives DOS programs one standard interface to the serial ports, so that each program does not have to drive the modem's UART itself.
BinkleyTerm for DOS reaches the modem only through a FOSSIL driver, and its user manual names X00 as one in common use.
TAG does not need one: TAG drives the serial port itself unless its "Use FOSSIL driver" setting is on.

This folder has two versions of X00:

| Archive | Version | Date | Status |
|---|---|---|---|
| `x00v150.zip` | 1.50 | May 1993 | release |
| `x00153a.zip` | 1.53a | December 1993 | beta, the last version of X00 |

Each archive contains the driver, `X00.SYS`, its utility `XU.EXE`, the user manual `X00USER.DOC`, the technical reference `X00REF.DOC`, and the license, `LICENSE.TXT`, which is the same in both.
Use 1.50 unless you need 1.53a's changes.
The README.DOC in 1.53a says that Vince Perriello convinced Raymond L. Gwinn to enable "baud rates above 38400", through X00 function 1Eh, and BETA.TXT calls 1.53a "a Beta test version of X00.SYS".
The same README.DOC says that any X00 numbered above 1.53a, and any 1.30 or 1.51, is a hack.

### Where the archives come from

Raymond L. Gwinn sealed every X00 release with PKZIP's Authenticity Verification, and `PKUNZIP -t` shows the seal.
Under PKUNZIP 2.04g, both archives in this folder show each of Raymond L. Gwinn's files as "OK -AV", followed by "Authentic files Verified! # NEC243 RAYMOND L. GWINN" and X00's sealed banner: "This is an original X00 distribution file if the following line is above."
Copies of X00 on shareware CD-ROMs often have no seal, because the CD-ROMs' publishers repacked them.

- `x00v150.zip` comes from Simtel's `fossil` folder on the Coast mirror, at `ftp://sunsite2.icm.edu.pl/pub/coast/msdos/fossil/`.
- `x00153a.zip` comes from the `frontend` folder of a shareware CD-ROM image named WOC.BIN, through DiscMaster:
  `https://discmaster.textfiles.com/file/18223/WOC.BIN/woc/frontend/x00153a.zip`.
  It has only Raymond L. Gwinn's 16 files and no zip comment.

Copies of 1.53a that a BBS changed by adding a file, such as the one on the archives.thebbs.org mirror, which has the advertisement `PCM.805`, still show "Authentic files Verified!", but PKUNZIP prints the sealed banner as unreadable characters after "if the following".
Copies that a BBS changed only by adding a zip comment print the banner intact.

Check the archives against `SHA256SUMS` before you use them:

```
sha256sum -c SHA256SUMS
```

## Installing X00

These steps come from the Quick Start in `X00USER.DOC`.

1. Unpack one of the archives, and copy `X00.SYS` and `XU.EXE` to the root folder of the boot drive.
2. Add this line to `CONFIG.SYS`, for one board on COM1 or COM2:

   ```
   DEVICE=X00.SYS E
   ```

   `X00USER.DOC` describes the other options, such as `B,1,19200` to lock COM2's speed at 19200.
3. Restart DOS.

## License

X00 is free for non-commercial use, under the terms in [LICENSE.md](LICENSE.md).
A for-profit organization that runs it on four or more computers or phone lines at the same time needs written permission from Raymond L. Gwinn.
