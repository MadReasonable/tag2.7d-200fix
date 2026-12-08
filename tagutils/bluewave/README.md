# Blue Wave 2.12

**Cutting Edge Computing's Blue Wave Offline Mail Reader 2.12, a QWK reader for DOS, unaltered, as unregistered shareware.**

TAG has an internal QWK processor: a caller downloads new messages as a QWK packet, reads and answers them off-line, and uploads the replies.
START27.DOC suggests that a sysop put a QWK off-line reader in a file section, so that callers have one.
Blue Wave reads QWK packets.

`bwave212.zip` contains the reader, `BWAVE.EXE`, its manual `BWAVE.DOC`, the text editor TED3, and registration forms.
It comes from Simtel's `offline` folder on the Coast mirror, at `ftp://sunsite2.icm.edu.pl/pub/coast/msdos/offline/`.

Check the archive against `SHA256SUMS` before you use it:

```
sha256sum -c SHA256SUMS
```

## Offering it to callers

Put `bwave212.zip` in one of the board's file sections, as it is.
A caller unpacks it on their own computer, and `BWAVE.DOC` describes the setup.

## License

Blue Wave is shareware with a 30-day evaluation period.
Continued use requires registration with Cutting Edge Computing.
The terms are in [LICENSE.md](LICENSE.md).
