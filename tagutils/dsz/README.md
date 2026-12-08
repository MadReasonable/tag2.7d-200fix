# DSZ

**Omen Technology's DSZ of 7 June 1995, the X/Y/Zmodem file transfer program that TAG runs, unaltered, as unregistered shareware.**

TAG has no internal file transfer protocols except ASCII.
For Zmodem and TAG's other standard protocols, TAG runs `PROTOCOL.BAT`, which runs DSZ.
Without DSZ, callers cannot upload or download files.

`dsz0607.zip` is Omen Technology's DSZ archive.
It contains `DSZ.COM`, its manual `DSZ.DOC`, the registration form `MAILER`, the BBS registration form `BBS_REG.TXT`, and sample batch files.
It comes from Simtel's `zmodem` folder on the Coast mirror, at `ftp://sunsite2.icm.edu.pl/pub/coast/msdos/zmodem/`.

Check the archive against `SHA256SUMS` before you use it:

```
sha256sum -c SHA256SUMS
```

## Installing DSZ for TAG

These steps come from START27.DOC in TAG's `tags27.zip`, and use TAG's default folders.

1. Unpack `dsz0607.zip`, and copy `DSZ.COM` into the board folder, `C:\BBS`.
2. Add this line to `AUTOEXEC.BAT`, so that DSZ writes its transfer log where TAG reads it:

   ```
   SET DSZLOG=C:\BBS\DFILES\DSZTEMP.LOG
   ```

   Use your Main Data Files folder if it is not `C:\BBS\DFILES`.

## Registration

This copy of DSZ is unregistered shareware.
Continued use of DSZ requires registration directly with Omen Technology.
DSZ.DOC sets two kinds of registration:

- A user registers DSZ after a reasonable evaluation period, for US $20 in 1995.
- A BBS may use DSZ only after its sysop signs and mails the BBS registration form, `BBS_REG.TXT`, together with one paid DSZ registration, which may be one of the board's users' registrations.

The addresses and prices in DSZ.DOC date from 1995.
The terms are in [LICENSE.md](LICENSE.md).
